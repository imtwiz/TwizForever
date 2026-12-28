-- TwizAH: Scanner - bag research (targeted searches) and full AH scan (deals)
local ADDON, ns = ...

local PRICE_SORT = { { sortOrder = Enum.AuctionHouseSortOrder.Price, reverseSort = false } }
-- gear and other non-stacking items sort by buyout (price sorting there can be by bid)
local BUYOUT_SORT = { { sortOrder = Enum.AuctionHouseSortOrder.Buyout or 4, reverseSort = false } }
local FULL_SCAN_COOLDOWN = 15 * 60

ns.items = {}         -- bag items being evaluated (array)
ns.deals = {}         -- results of the last full scan
ns.bidDeals = {}      -- extremely low bids
ns.dealView = "BUYOUT"
local queue = {}
local current, currentTimer
ns.ahOpen = false

------------------------------------------------------------------------
-- Bags
------------------------------------------------------------------------
local function LastBagIndex()
    return NUM_TOTAL_EQUIPPED_BAG_SLOTS or NUM_BAG_SLOTS or 4
end

local function SafeCall(fn, ...)
    if not fn then return nil end
    local ok, a, b, c = pcall(fn, ...)
    if ok then return a, b, c end
end

local function CollectBags()
    local groups, list = {}, {}
    local keepTools = ns.ToolReserve()
    for bag = 0, LastBagIndex() do
        local slots = C_Container.GetContainerNumSlots(bag) or 0
        for slot = 1, slots do
            local info = C_Container.GetContainerItemInfo(bag, slot)
            if info and info.itemID and not info.isBound and not ns.IsUserExcluded(info.itemID)
                and not keepTools[bag .. ":" .. slot] and not ns.QuestNeeds(info.itemID)
                and not (ns.KeepSupply and ns.KeepSupply(info.itemID)) then -- 2.5.0: ammo / class reagents stay
                local loc = ItemLocation:CreateFromBagAndSlot(bag, slot)
                if loc and loc:IsValid() and SafeCall(C_AuctionHouse.IsSellItemValid, loc, false) then
                    local status = SafeCall(C_AuctionHouse.GetItemCommodityStatus, loc)
                    local isCommodity = status == Enum.ItemCommodityStatus.Commodity
                    -- Commodities stack across bags into one post; gear is posted one piece at a time
                    local key = isCommodity and ("c" .. info.itemID) or ("i" .. bag .. ":" .. slot)
                    local g = groups[key]
                    if g then
                        g.qty = g.qty + (info.stackCount or 1)
                        table.insert(g.locs, loc)
                    else
                        local vendor = select(11, C_Item.GetItemInfo(info.itemID))
                        g = {
                            key = key,
                            itemID = info.itemID,
                            link = info.hyperlink,
                            icon = info.iconFileID,
                            quality = info.quality,
                            qty = info.stackCount or 1,
                            locs = { loc },
                            isCommodity = isCommodity,
                            vendor = vendor or 0,
                        }
                        g.itemKey = isCommodity and C_AuctionHouse.MakeItemKey(info.itemID)
                            or SafeCall(C_AuctionHouse.GetItemKeyFromItem, loc)
                            or C_AuctionHouse.MakeItemKey(info.itemID)
                        groups[key] = g
                        table.insert(list, g)
                    end
                end
            end
        end
    end
    return list
end

local function FirstValidLoc(it)
    for _, loc in ipairs(it.locs) do
        if loc:IsValid() and C_Item.GetItemID(loc) == it.itemID then return loc end
    end
end

local function ComputeDeposits(it)
    it.rates, it.rateInfo = ns.SellRates(it.itemID, it.qty)
    it.deposit = {}
    local loc = FirstValidLoc(it)
    for d = 1, 3 do
        local dep
        if it.isCommodity then
            dep = SafeCall(C_AuctionHouse.CalculateCommodityDeposit, it.itemID, d, it.qty)
        elseif loc then
            dep = SafeCall(C_AuctionHouse.CalculateItemDeposit, loc, d, it.qty)
        end
        it.deposit[d] = dep
    end
end

function ns.ReEvaluateAll()
    for _, it in ipairs(ns.items) do
        if not it.posted then
            it.rates, it.rateInfo = ns.SellRates(it.itemID, it.qty)
            it.result = ns.Evaluate(it)
        end
    end
    table.sort(ns.items, function(a, b)
        local va = a.posted and "POSTED" or (a.result and a.result.verdict) or "NOPRICE"
        local vb = b.posted and "POSTED" or (b.result and b.result.verdict) or "NOPRICE"
        if va ~= vb then return ns.VERDICT_RANK[va] < ns.VERDICT_RANK[vb] end
        local ga = (a.result and a.result.gain) or (a.result and a.result.vendorTotal) or 0
        local gb = (b.result and b.result.gain) or (b.result and b.result.vendorTotal) or 0
        return ga > gb
    end)
end

------------------------------------------------------------------------
-- Search queue (one throttled query at a time)
------------------------------------------------------------------------
local function FinishCurrent()
    if currentTimer then currentTimer:Cancel(); currentTimer = nil end
    current = nil
end

local Pump
local pumpRetry = false

local function Done()
    ns.scanning = false
    ns.lastBagResearch = time()
    ns.ReEvaluateAll()
    ns.UI.Refresh()
    local post, ev, vend = 0, 0, 0
    for _, it in ipairs(ns.items) do
        local r = it.result
        if r and r.verdict == "POST" then post = post + 1; ev = ev + r.bestEV; vend = vend + r.vendorTotal end
    end
    ns.Print(("Researched %d items. %d worth posting: expected %s vs %s from a vendor."):format(
        #ns.items, post, ns.Money(ev), ns.Money(vend)))
    local baits, walls = {}, {}
    for _, it in ipairs(ns.items) do
        local pi = it.priceInfo
        if pi and pi.bait then baits[#baits + 1] = ("%s (%d at %s)"):format(it.link or "?", pi.bait.qty, ns.Money(pi.bait.unit)) end
        if pi and pi.inflated then walls[#walls + 1] = ("%s (cheapest %s)"):format(it.link or "?", ns.Money(pi.inflated)) end
    end
    if #baits > 0 then
        ns.Print("Ignored bait listings (a few units far under the real price - buy them if you like, but they're not the price): " .. table.concat(baits, ", "))
    end
    if #walls > 0 then
        ns.Print("Only silly-high listings, so these are priced near their usual price instead: " .. table.concat(walls, ", "))
    end
end

Pump = function()
    if not ns.ahOpen then return end
    if current then return end
    if #queue == 0 then
        if ns.scanning then Done() end
        return
    end
    if C_AuctionHouse.IsThrottledMessageSystemReady and not C_AuctionHouse.IsThrottledMessageSystemReady() then
        -- AUCTION_HOUSE_THROTTLED_SYSTEM_READY should call us again; check back anyway in case it never comes
        if not pumpRetry then
            pumpRetry = true
            C_Timer.After(1, function() pumpRetry = false; Pump() end)
        end
        return
    end
    local it = table.remove(queue, 1)
    -- 2.32.1: the game's own sell panel reads an item's details when search results for it arrive,
    -- and errors ("attempt to index local 'itemKeyInfo'") if they aren't loaded yet. Asking for the
    -- details loads them; search for that item once they're in (up to 3 short waits, then search anyway).
    if (it.keyWaits or 0) < 3 and C_AuctionHouse.GetItemKeyInfo then
        local ok, info = pcall(C_AuctionHouse.GetItemKeyInfo, it.itemKey)
        if ok and not info then
            it.keyWaits = (it.keyWaits or 0) + 1
            -- 2.34.1: wait near the front, not at the back of the line. A price check Auto Flip is waiting on
            -- went behind every bag lookup and timed out ("Checking price..." for a minute, then dropped).
            if it.urgent then
                table.insert(queue, 1, it)            -- a purchase waits on it: hold the line for a moment
                C_Timer.After(0.25, Pump)
            else
                table.insert(queue, math.min(#queue + 1, 2), it)   -- let one other item go meanwhile
                if #queue == 1 then C_Timer.After(0.25, Pump) else Pump() end
            end
            return
        end
    end
    current = it
    C_AuctionHouse.SendSearchQuery(it.itemKey, it.isCommodity and PRICE_SORT or BUYOUT_SORT, true)
    currentTimer = C_Timer.NewTimer(4, function()
        if current == it and it.priceOnly then
            FinishCurrent()
            if it.lookup then pcall(it.lookup, nil) end
            Pump()
        elseif current == it then
            -- no answer: fall back to whatever we know
            it.market = ns.KnownPrice(it.itemID)
            ComputeDeposits(it)
            it.result = ns.Evaluate(it)
            FinishCurrent()
            ns.scanProgress = (ns.scanProgress or 0) + 1
            ns.UI.Refresh()
            Pump()
        end
    end)
end

local function Resolve(it, unit, ownLowest, listed, info)
    if it.priceOnly then
        if unit then ns.RecordPrice(it.itemID, unit) end
        FinishCurrent()
        ns.UI.Refresh()
        Pump()
        return
    end
    it.priceInfo = info
    if unit then
        it.market = unit
        it.ownLowest = ownLowest
        it.noListings = false
        ns.RecordPrice(it.itemID, unit)
    else
        it.market = nil
        it.noListings = true
    end
    it.listedQty = listed
    ComputeDeposits(it)
    it.result = ns.Evaluate(it)
    FinishCurrent()
    ns.scanProgress = (ns.scanProgress or 0) + 1
    ns.UI.Refresh()
    Pump()
end

local function IsOwnRow(r)
    if r.owners and r.owners[1] == "player" then return true end
    return r.containsOwnerItem and (r.numOwnerItems or r.quantity or 0) >= (r.quantity or 0)
end

-- Generic lookup: hand the first rows of a search to a callback
local function FinishLookup(rows)
    local cb = current.lookup
    local id = current.itemID
    if rows and rows[1] then
        local real = ns.RealLow(rows, ns.TrustedRef(id))
        if real then ns.RecordPrice(id, real) end
    end
    FinishCurrent()
    pcall(cb, rows)
    Pump()
end

local function OnCommodityResults(itemID)
    if not (current and current.itemID == itemID and (current.isCommodity or current.lookup)) then return end
    local n = C_AuctionHouse.GetNumCommoditySearchResults(itemID) or 0
    if current.lookup then
        -- a lookup can come back as a commodity even when we guessed "item" (the game decides)
        local rows = {}
        for i = 1, math.min(n, current.max or 25) do
            local r = C_AuctionHouse.GetCommoditySearchResultInfo(itemID, i)
            if r then rows[#rows + 1] = { unit = r.unitPrice, qty = r.quantity, own = IsOwnRow(r), auctionID = r.auctionID, commodity = true } end
        end
        return FinishLookup(rows)
    end
    if n == 0 then return Resolve(current, nil) end
    local listed = SafeCall(C_AuctionHouse.GetCommoditySearchResultsQuantity, itemID)
    local rows = {}
    for i = 1, math.min(n, 25) do
        local r = C_AuctionHouse.GetCommoditySearchResultInfo(itemID, i)
        if r then rows[#rows + 1] = { unit = r.unitPrice, qty = r.quantity, own = IsOwnRow(r) } end
    end
    -- the cheapest real listing (bait skipped); if it's already yours, match it rather than undercutting yourself
    local unit, own, info = ns.PostingPrice(itemID, rows)
    Resolve(current, unit, own, listed, info)
end

local function OnItemResults(itemKey)
    if not (current and itemKey and itemKey.itemID == current.itemID and (not current.isCommodity or current.lookup)) then return end
    local n = C_AuctionHouse.GetNumItemSearchResults(itemKey) or 0
    if current.lookup then
        local rows = {}
        for i = 1, math.min(n, current.max or 25) do
            local r = C_AuctionHouse.GetItemSearchResultInfo(itemKey, i)
            if r and r.buyoutAmount and r.buyoutAmount > 0 then
                rows[#rows + 1] = { unit = math.floor(r.buyoutAmount / math.max(1, r.quantity or 1)), qty = r.quantity or 1,
                    own = IsOwnRow(r), auctionID = r.auctionID, buyout = r.buyoutAmount,
                    link = r.itemLink, key = r.itemKey, minBid = r.bidAmount or r.minBid }
            end
        end
        return FinishLookup(rows)
    end
    local rows = {}
    for i = 1, math.min(n, 25) do
        local r = C_AuctionHouse.GetItemSearchResultInfo(itemKey, i)
        if r and r.buyoutAmount and r.buyoutAmount > 0 then
            rows[#rows + 1] = { unit = math.floor(r.buyoutAmount / math.max(1, r.quantity or 1)), qty = r.quantity or 1,
                own = r.containsOwnerItem and true or false }
        end
    end
    if not rows[1] then return Resolve(current, nil, nil, 0) end
    local unit, own, info = ns.PostingPrice(current.itemID, rows)
    Resolve(current, unit, own, n, info)
end

-- Ask the AH about one item; cb(rows) gets { {unit, qty, own, auctionID}, ... } cheapest first, or nil
-- urgent = jump ahead of bag research (a purchase is waiting on it)
-- max = how many listings to read (25 unless said otherwise)
function ns.QueueLookup(itemID, itemKey, isCommodity, cb, urgent, max)
    local e = { itemID = itemID, itemKey = itemKey or C_AuctionHouse.MakeItemKey(itemID),
        isCommodity = isCommodity, priceOnly = true, lookup = cb, max = max, qty = 0, locs = {}, urgent = urgent }
    if urgent then table.insert(queue, 1, e) else table.insert(queue, e) end
    Pump()
end

-- forget a lookup nobody is waiting for any more
function ns.DropLookup(cb)
    for i = #queue, 1, -1 do if queue[i].lookup == cb then table.remove(queue, i) end end
    if current and current.lookup == cb then current.lookup = function() end end
end

function ns.StartBagScan()
    if not ns.ahOpen then ns.Print("Open the Auction House first."); return end
    -- keep pending lookups (e.g. the undercut check); drop the old bag research
    for i = #queue, 1, -1 do if not queue[i].lookup then table.remove(queue, i) end end
    if current and not current.lookup then FinishCurrent() end
    pcall(ns.RefreshQuestItems)
    ns.items = CollectBags()
    ns.scanProgress = 0
    ns.scanning = #ns.items > 0
    for _, it in ipairs(ns.items) do
        it.market = ns.KnownPrice(it.itemID) -- show last known price while we research
        table.insert(queue, it)
    end
    -- price-only lookups: the bars your ore would smelt into (for the Smelt tab)
    local okT, bars = pcall(ns.SmeltPriceTargets, ns.items)
    bars = okT and bars or {}
    local okC, products = pcall(ns.CraftPriceTargets, ns.items)
    local dup = {}
    for _, id in ipairs(bars) do dup[id] = true end
    for _, id in ipairs(okC and products or {}) do
        if not dup[id] then bars[#bars + 1] = id; dup[id] = true end
    end
    for _, barID in ipairs(bars) do
        table.insert(queue, { itemID = barID, itemKey = C_AuctionHouse.MakeItemKey(barID),
            isCommodity = true, priceOnly = true, qty = 0, locs = {} })
    end
    ns.UI.Refresh()
    if #ns.items == 0 then ns.Print("Nothing in your bags can be auctioned.") end
    Pump()
end

------------------------------------------------------------------------
-- Posting (must be called from a click - the game requires a hardware event)
------------------------------------------------------------------------
local pendingConfirm

------------------------------------------------------------------------
-- 2.23.0: a post only counts once the AH says so. The game drops a post without a word when
-- it comes too fast or is refused, so each post waits for AUCTION_HOUSE_AUCTION_CREATED (or the
-- items leaving your bags); an error or 4 s of silence puts it back on your list.
------------------------------------------------------------------------
local inflight = {}   -- posts sent, oldest first: { it, r, before, t }
local lastError

local function Done(p, ok, why)
    for i, q in ipairs(inflight) do if q == p then table.remove(inflight, i) break end end
    local it, r = p.it, p.r
    local qty = it.isCommodity and it.qty or 1
    if ok then
        ns.RecordPost(it, r)
        ns.Print(("Posted %s x%d at %s each for %s (deposit %s)."):format(
            it.link or "item", qty, ns.Money(r.postUnit), ns.DURATION_LABEL[r.duration], ns.Money(r.deposit)))
    else
        it.posted = false
        ns.Print(("|cffff7070Didn't post|r %s x%d%s - it's back on your list, click again."):format(
            it.link or "item", qty, why and (": " .. why) or ""))
    end
    ns.UI.Refresh()
end

local function Check(p)
    if p.settled then return end
    local now = C_Item.GetItemCount(p.it.itemID)
    if now <= p.before - (p.it.isCommodity and p.it.qty or 1) then p.settled = true; return Done(p, true) end
    if GetTime() - p.t >= 4 then
        p.settled = true
        Done(p, false, lastError or "the Auction House didn't take it (too fast?)")
    else
        C_Timer.After(0.5, function() Check(p) end)
    end
end

local function Sent(it, r)
    it.posted = true          -- off the list while we wait, so the next click posts the next item
    lastError = nil
    local p = { it = it, r = r, before = C_Item.GetItemCount(it.itemID), t = GetTime() }
    inflight[#inflight + 1] = p
    C_Timer.After(0.5, function() Check(p) end)
end
ns.PostsInFlight = function() return #inflight end

local postWatch = CreateFrame("Frame")
postWatch:RegisterEvent("AUCTION_HOUSE_AUCTION_CREATED")
postWatch:RegisterEvent("UI_ERROR_MESSAGE")
pcall(postWatch.RegisterEvent, postWatch, "AUCTION_HOUSE_POST_ERROR")
postWatch:SetScript("OnEvent", function(_, event, a1, a2)
    if event == "AUCTION_HOUSE_AUCTION_CREATED" then
        local p = inflight[1]
        if p and not p.settled then p.settled = true; Done(p, true) end
    elseif #inflight > 0 then
        local msg = (event == "UI_ERROR_MESSAGE") and (type(a2) == "string" and a2 or a1) or "the Auction House refused it"
        if type(msg) ~= "string" then msg = nil end
        -- only the AH's own errors (not "Not enough energy" and the like)
        local l = msg and msg:lower() or ""
        if event == "UI_ERROR_MESSAGE" and not (l:find("auction") or l:find("deposit") or l:find("post")
            or l:find("money") or l:find("gold") or l:find("item") or l:find("busy") or l:find("throttl")) then return end
        lastError = msg
        local p = inflight[1]
        if p and not p.settled and GetTime() - p.t < 4 then p.settled = true; Done(p, false, msg) end
    end
end)

StaticPopupDialogs["DEPOSITWISE_CONFIRM_POST"] = {
    text = "The game flagged this price as unusual:\n%s\nPost anyway?",
    button1 = YES, button2 = NO,
    OnAccept = function()
        local p = pendingConfirm; pendingConfirm = nil
        if not p then return end
        if p.isCommodity and C_AuctionHouse.ConfirmPostCommodity then
            C_AuctionHouse.ConfirmPostCommodity(p.loc, p.duration, p.qty, p.unit)
        elseif C_AuctionHouse.ConfirmPostItem then
            C_AuctionHouse.ConfirmPostItem(p.loc, p.duration, p.qty, nil, p.unit)
        end
        Sent(p.it, p.it.result)
        ns.UI.Refresh()
    end,
    OnCancel = function() pendingConfirm = nil end,
    timeout = 0, whileDead = true, hideOnEscape = true,
}

function ns.Post(it)
    if not ns.ahOpen then ns.Print("Open the Auction House first."); return end
    -- 2.29.0: the last word - a kept supply or crafting reagent is never posted, whatever asked
    local keep = it and it.itemID and ns.KeepSupply and ns.KeepSupply(it.itemID)
    if keep then ns.Print(("Not posting %s - it's a %s (/dw reagents off to allow)."):format(it.link or ns.ItemName(it.itemID), keep)); return end
    local r = it and it.result
    if not (r and r.postUnit and r.duration) then ns.Print("No price yet for that item."); return end
    local loc = FirstValidLoc(it)
    if not loc then ns.Print("That item moved - rescan your bags."); return end
    -- 2.23.0: the AH ignores a post sent while it's still busy - don't send one it will drop
    if C_AuctionHouse.IsThrottledMessageSystemReady and not C_AuctionHouse.IsThrottledMessageSystemReady() then
        ns.Print("The Auction House is still busy - click again in a moment.")
        return
    end
    local needsConfirm
    if it.isCommodity then
        needsConfirm = C_AuctionHouse.PostCommodity(loc, r.duration, it.qty, r.postUnit)
    else
        needsConfirm = C_AuctionHouse.PostItem(loc, r.duration, 1, nil, r.postUnit)
    end
    if needsConfirm then
        pendingConfirm = { it = it, loc = loc, duration = r.duration, qty = it.isCommodity and it.qty or 1,
            unit = r.postUnit, isCommodity = it.isCommodity }
        StaticPopup_Show("DEPOSITWISE_CONFIRM_POST", (it.link or "") .. " at " .. ns.Money(r.postUnit))
        return
    end
    Sent(it, r)
    ns.UI.Refresh()
end

-- Marginal = beats the vendor, but by less than your minimum gain. Post it anyway as long as it's a profit.
function ns.MarginalQueue()
    local q = {}
    for _, it in ipairs(ns.items) do
        local r = it.result
        if not it.posted and not ns.FlipHolds(it.itemID, it.link) and r and r.verdict == "MARGINAL" and (r.gain or 0) > 0 and (r.bestEV or 0) > 0 then
            q[#q + 1] = it
        end
    end
    return q
end

local lastPost = 0
local function Debounced()
    local now = GetTime()
    if now - lastPost < 0.35 then return true end -- give the AH a moment between posts
    lastPost = now
    return false
end

function ns.PostNextMarginal()
    if Debounced() then return end
    local it = ns.MarginalQueue()[1]
    if not it then ns.Print("No profitable marginal items left."); return end
    ns.Post(it)
    local left = #ns.MarginalQueue()
    if left > 0 then ns.Print(("%d marginal item%s left - click again or press your hotkey."):format(left, left == 1 and "" or "s")) end
end

function ns.PostNextBest()
    if Debounced() then return end
    for _, it in ipairs(ns.items) do
        if not it.posted and it.result and it.result.verdict == "POST" and not ns.FlipHolds(it.itemID, it.link) then
            return ns.Post(it)
        end
    end
    ns.Print("Nothing left that beats vendoring. Rescan if prices changed.")
end

-- Everything in your bags worth posting: the best items first, then the
-- marginal ones that still turn a profit. Never items better vendored,
-- unpriced items, quest items or tools (those never get a POST verdict).
function ns.PostAllQueue()
    local q = {}
    for _, it in ipairs(ns.items) do
        if not it.posted and it.result and it.result.verdict == "POST" and not ns.FlipHolds(it.itemID, it.link) then q[#q + 1] = it end
    end
    for _, it in ipairs(ns.MarginalQueue()) do q[#q + 1] = it end
    return q
end

-- One post per click, key press or mouse-wheel notch (the game requires a
-- real input for every post), working down the whole list.
local lastNag = 0
local function Nag(msg)
    if GetTime() - lastNag > 3 then lastNag = GetTime(); ns.Print(msg) end
end

function ns.PostAll()
    if not ns.ahOpen then Nag("Open the Auction House first."); return end
    if pendingConfirm then Nag("Confirm or cancel the open post first."); return end
    if Debounced() then return end
    local q = ns.PostAllQueue()
    local it = q[1]
    if not it then Nag("Everything worth posting is posted. Rescan if prices changed."); ns.UpdateWheelPost(); return end
    ns.Post(it)
    local left = #q - 1
    if left == 0 then
        ns.Print("All done - everything worth posting is up.")
        ns.UpdateWheelPost()
    elseif left % 5 == 0 then
        ns.Print(("%d left to post."):format(left))
    end
end

-- Scroll-to-post: while the AH is open and something is waiting, the mouse
-- wheel (outside the TwizAH list) is bound to Post All. Released when done.
local wheelOwner = CreateFrame("Frame")
local wheelBound = false
function ns.UpdateWheelPost()
    local cmd
    if ns.ahOpen and ns.S and ns.S.wheelPost then
        if ns.recipeRun then cmd = "DEPOSITWISE_BUYRECIPES" -- a Buy All Recipes run takes the wheel while it lasts
        elseif ns.flipRun and not ns.flipRun.idle then cmd = "DEPOSITWISE_FLIP" -- and so does an Auto Flip run
        elseif ns.learnWheel then cmd = nil                 -- the Learn button has it (recipes in your bags)
        elseif #ns.PostAllQueue() > 0 then cmd = "DEPOSITWISE_POSTALL" end
    end
    local want = cmd or false
    if want == wheelBound then return end
    if InCombatLockdown and InCombatLockdown() then return end
    if wheelBound then ClearOverrideBindings(wheelOwner) end
    if want then
        SetOverrideBinding(wheelOwner, true, "MOUSEWHEELUP", cmd)
        SetOverrideBinding(wheelOwner, true, "MOUSEWHEELDOWN", cmd)
        if cmd == "DEPOSITWISE_POSTALL" and not ns.wheelHinted then
            ns.wheelHinted = true
            ns.Print(("%d item%s ready - spin your mouse wheel (or click Post All) to post them all. /dw wheel off to disable."):format(
                #ns.PostAllQueue(), #ns.PostAllQueue() == 1 and "" or "s"))
        end
    else
        ClearOverrideBindings(wheelOwner)
    end
    wheelBound = want
end

------------------------------------------------------------------------
-- Full scan: builds a market picture of the whole AH and finds deals
------------------------------------------------------------------------
local fullScanPending = false

function ns.FullScanCooldownLeft()
    return math.max(0, FULL_SCAN_COOLDOWN - (time() - (ns.db.lastFullScan or 0)))
end

function ns.scanBusy() return (ns.scanning or ns.processingTicker or fullScanPending) and true or false end
function ns.StartFullScan()
    if not ns.ahOpen then ns.Print("Open the Auction House first."); return end
    local left = ns.FullScanCooldownLeft()
    if left > 0 then
        ns.Print(("Full scan is on cooldown for %d:%02d (the game allows one every 15 minutes)."):format(left / 60, left % 60))
        return
    end
    fullScanPending = true
    local previous = ns.db.lastFullScan
    ns.db.lastFullScan = time()
    ns.fullScanStatus = "Requesting full scan..."
    ns.fullScanFailed = nil
    ns.UI.Refresh()
    C_AuctionHouse.ReplicateItems()
    -- if the AH never answers, say so and let you try again instead of waiting out a cooldown
    local token = {}
    ns.fullScanToken = token
    C_Timer.After(60, function()
        if fullScanPending and ns.fullScanToken == token then
            fullScanPending = false
            ns.db.lastFullScan = previous
            ns.fullScanFailed = true
            ns.fullScanStatus = "The AH didn't send the full scan. Try again."
            ns.Print("The Auction House didn't send the full scan (it can be busy right after a reload). You can try again now.")
            ns.UI.Refresh()
        end
    end)
    ns.fullScanPrevious = previous
end

-- AH closed mid-scan: the data is gone, so throw the partial scan away
function ns.AbortFullScan(reason)
    ns.fullScanProcessing = false
    if fullScanPending then
        fullScanPending = false
        ns.db.lastFullScan = ns.fullScanPrevious or ns.db.lastFullScan
        ns.fullScanFailed = true
        ns.fullScanStatus = "Full scan cancelled: " .. reason
        ns.Print("Full scan cancelled: " .. reason .. " You can start another one right away.")
    end
    if ns.processingTicker then
        ns.processingTicker:Cancel()
        ns.processingTicker = nil
        ns.fullScanFailed = true
        ns.fullScanStatus = "Full scan cancelled: " .. reason
        ns.Print("Full scan cancelled: " .. reason .. " Nothing was saved from it.")
    end
end

local function IsMe(owner)
    if not owner then return false end
    local me = UnitName("player")
    return owner == me or owner:sub(1, #me + 1) == me .. "-"
end
ns.IsMe = IsMe

local function ItemBasics(itemID)
    local name, link, _, _, _, _, _, _, _, icon, vendor = C_Item.GetItemInfo(itemID)
    if not name then C_Item.RequestLoadItemDataByID(itemID); ns.dealsMissingInfo = true end
    return name, link, icon, vendor or 0
end

-- Fill a buy plan: take the cheapest listings under `limit`, up to `cap` units, skipping your own
local function BuyBand(entries, limit, cap)
    local qty, cost, top = 0, 0, 0
    for _, e in ipairs(entries) do
        if e[1] >= limit or (cap and qty >= cap) then break end
        if not IsMe(e[3]) then
            local take = e[2]
            if cap then take = math.min(take, cap - qty) end
            qty = qty + take; cost = cost + e[1] * take; top = e[1]
        end
    end
    return qty, cost, top
end

local function SpeedCap(itemID)
    local sellable = ns.SellableUnits(itemID, 48)
    if sellable then return math.max(1, math.floor(sellable)), true end
    return 20, false -- unknown speed: stay small until rates are learned
end

local function AddDeal(deals, d)
    local S = ns.S
    d.cat = ns.ItemCategory(d.itemID)
    if d.qty <= 0 or d.profit < S.dealMinProfit then return end
    d.roi = d.cost > 0 and d.profit / d.cost or 0
    if d.roi < S.dealMinROI then return end
    table.insert(deals, d)
end

-- 2.7.0: market values from a full scan, worked out once per scan (bait skipped, walls ignored)
function ns.ComputeMarket(raw)
    local now = time()
    local mk = {}
    for itemID, entries in pairs(raw) do
        if entries[1] then
            local m = ns.MarketFromEntries(entries, IsMe)
            mk[itemID] = m
            ns.db.market[itemID] = { min = m.low, med = m.value, n = m.n, q = m.q, t = now, s = m.sellers, r = m.ref }
        end
    end
    ns.scanMarket = mk
    return mk
end

function ns.BuildDeals(fromScan)
    local S = ns.S
    local deals = {}
    local raw = ns.rawScan
    local mk = ns.scanMarket or (raw and ns.ComputeMarket(raw)) or {}
    ns.dealsMissingInfo = false
    ns.dealsSkipped = { junk = 0, gear = 0, thin = 0, bait = 0 }
    local skipped = ns.dealsSkipped

    if raw then
        for itemID, entries in pairs(raw) do
          local m = mk[itemID]
          if m and not ns.IsExcluded(itemID) then
            local name, link, icon, vendor = ItemBasics(itemID)
            local base = { itemID = itemID, name = name, link = link, icon = icon,
                speed = ns.MarketStats(itemID), sellers = m.sellers }

            -- 1) AH -> vendor: listed below what a vendor pays. Guaranteed, no deposit, no waiting.
            --    The one deal that's safe for grays and gear too: the vendor price is fixed.
            if vendor > 0 and entries[1][1] < vendor then
                local qty, cost = BuyBand(entries, vendor, nil)
                local d = CopyTable(base)
                d.kind, d.qty, d.cost, d.buyBelow, d.target = "VENDOR", qty, cost, vendor - 1, vendor
                d.profit = vendor * qty - cost
                d.plan = "Buy every unit under " .. ns.Money(vendor) .. " and sell it to any vendor. No risk."
                AddDeal(deals, d)
            end

            -- flips and dips only where the AH price means something
            local tradeable = true
            if ns.IsJunk(itemID) then tradeable = false; skipped.junk = skipped.junk + 1
            elseif ns.IsVariantGear(itemID) then tradeable = false; skipped.gear = skipped.gear + 1 end
            local ref, norm = ns.DealReference(itemID, m)
            local cap, known = SpeedCap(itemID)
            -- an item that's known to sell, or has a usual price from earlier days
            local proven = known or norm ~= nil

            -- 2) Snipe & relist: cheap listings well under what several sellers ask
            if tradeable and ref and ref > 0 and entries[1][1] < ref * S.dealThreshold then
                if m.sellers < S.dealMinListings or not proven then
                    skipped.thin = skipped.thin + 1
                else
                    local limit = ref * S.dealThreshold
                    local qty, cost = BuyBand(entries, limit, cap)
                    -- resell 1c under the first other seller at or above the gap, never above the reference
                    local wall = ref
                    for _, e in ipairs(entries) do
                        if e[1] >= limit and not IsMe(e[3]) then wall = e[1]; break end
                    end
                    local resale = math.max(1, math.floor(math.min(wall, ref)) - 1)
                    if qty > 0 and resale * (1 - S.ahCut) > cost / qty then
                        local L = ns.BestListing(itemID, qty, resale)
                        local d = CopyTable(base)
                        d.kind, d.qty, d.cost, d.buyBelow, d.target = "FLIP", qty, cost, math.floor(limit), resale
                        d.profit = L.ev - cost
                        d.duration, d.deposit, d.p, d.known = L.d, L.dep, L.p, known
                        d.plan = ("Buy %d under %s, relist at %s for %s (%.0f%% sell chance). %d sellers ask %s or more."):format(
                            qty, ns.Money(limit), ns.Money(resale), ns.DURATION_LABEL[L.d], L.p * 100, m.sellers, ns.Money(wall))
                        if m.bait > 0 then d.plan = d.plan .. " Includes a tiny bait listing - grab it, but don't price off it." end
                        AddDeal(deals, d)
                    end
                end
            end

            -- 3) Dip: well below its usual price over recent days - buy and relist when it recovers
            local flipped = deals[#deals] and deals[#deals].itemID == itemID and deals[#deals].kind == "FLIP"
            if tradeable and not flipped and norm and m.sellers >= 2 and m.low < norm * 0.75 then
                local qty, cost = BuyBand(entries, norm * 0.85, cap)
                local resale = math.floor(math.min(norm * 0.95, m.ref * 1.2))
                if qty > 0 and resale * (1 - S.ahCut) > cost / qty then
                    local L = ns.BestListing(itemID, qty, resale)
                    local d = CopyTable(base)
                    d.kind, d.qty, d.cost, d.buyBelow, d.target = "DIP", qty, cost, math.floor(norm * 0.85), resale
                    d.profit = L.ev - cost
                    d.duration, d.deposit, d.p, d.known = L.d, L.dep, L.p, known
                    d.plan = ("Usually about %s (median of recent days), now %s. Buy %d and relist near %s once it recovers. Speculative: prices can keep falling."):format(
                        ns.Money(norm), ns.Money(m.low), qty, ns.Money(resale))
                    AddDeal(deals, d)
                end
            end
          end -- has market, not excluded
        end
    end

    -- 4) Vendor -> AH: things a merchant sells for less than the AH pays (learned when you visit merchants)
    for itemID, mm in pairs(ns.db.merchant or {}) do
        local ahLow = ns.KnownPrice(itemID)
        local mkt = ns.db.market[itemID]
        if ahLow and mkt and mkt.med then ahLow = math.min(ahLow, mkt.med) end   -- never above market value
        if ahLow and mm.cost and mm.cost > 0 and not ns.IsExcluded(itemID) and ns.Tradeable(itemID)
            and (not mkt or (mkt.s or 99) >= 2) then
            local resale = ahLow - 1
            if resale * (1 - S.ahCut) > mm.cost then
                local cap, known = SpeedCap(itemID)
                local qty = cap
                if mm.avail and mm.avail > 0 then qty = math.min(qty, mm.avail) end
                local L = ns.BestListing(itemID, qty, resale)
                local name, link, icon = ItemBasics(itemID)
                AddDeal(deals, { kind = "MERCHANT", itemID = itemID, name = name, link = link, icon = icon,
                    speed = ns.MarketStats(itemID), qty = qty, cost = mm.cost * qty, buyBelow = mm.cost, target = resale,
                    profit = L.ev - mm.cost * qty, duration = L.d, deposit = L.dep, p = L.p, known = known,
                    plan = ("Buy %d from %s%s for %s each, list at %s."):format(qty, mm.npc or "a vendor",
                        mm.zone and (" (" .. mm.zone .. ")") or "", ns.Money(mm.cost), ns.Money(resale))
                        .. ((mm.avail and mm.avail > 0) and " Limited stock." or "") })
            end
        end
    end

    table.sort(deals, function(a, b) return a.profit > b.profit end)
    for i = #deals, 201, -1 do deals[i] = nil end
    ns.deals = deals
    if raw and fromScan then
        ns.RecordHistory()
        ns.BuildMovers()
    end
    ns.BuildBidDeals()
end

-- Extremely low bids with a high chance of paying off if you win
function ns.BuildBidDeals()
    local S = ns.S
    local out = {}
    for _, c in ipairs(ns.bidRaw or {}) do
        if not IsMe(c.owner) and not ns.IsExcluded(c.itemID) then
            local m = ns.db.market[c.itemID]
            local name, link, icon, vendor = ItemBasics(c.itemID)
            local floorValue = vendor * c.count                     -- a vendor always pays this
            local relist
            -- grays and gear: the AH price is noise, so only the vendor price counts
            if m and m.min and ns.Tradeable(c.itemID) and (m.s or 99) >= 2 then
                local unit = math.min(m.min, m.med or m.min) - 1    -- conservative: the lower of cheapest real price and market value
                if unit > 0 then relist = ns.BestListing(c.itemID, c.count, unit); relist.unit = unit end
            end
            local ahValue = relist and relist.ev or 0
            local worth = math.max(floorValue, ahValue)
            local profit = worth - c.bid
            if worth > 0 and profit >= S.dealMinProfit and c.bid <= worth * S.bidMaxPct then
                local conf
                if floorValue >= c.bid * 1.1 then
                    conf = "SAFE"        -- even vendoring it beats the bid
                elseif relist and relist.info.demand and relist.p >= 0.6 then
                    conf = "HIGH"        -- learned: it sells, and fast enough
                elseif relist and S.bidIncludeUnknown then
                    conf = "UNKNOWN"
                end
                if conf then
                    out[#out + 1] = { kind = "BID", conf = conf, itemID = c.itemID, name = name, link = link, icon = icon,
                        qty = c.count, cost = c.bid, bid = c.bid, hasBids = c.hasBids, buyout = c.buyout,
                        worth = worth, vendorValue = floorValue, relist = relist, profit = profit,
                        roi = profit / c.bid, speed = ns.MarketStats(c.itemID),
                        sellVia = (floorValue >= ahValue) and "vendor" or "AH", cat = ns.ItemCategory(c.itemID),
                        timeLeft = c.timeLeft }
                end
            end
        end
    end
    table.sort(out, function(a, b)
        if a.conf ~= b.conf then return a.conf == "SAFE" or (a.conf == "HIGH" and b.conf == "UNKNOWN") end
        -- ending soonest first: less time for anyone to outbid you
        local ta, tb = a.timeLeft or 9, b.timeLeft or 9
        if ta ~= tb then return ta < tb end
        return a.roi > b.roi
    end)
    while #out > 200 do table.remove(out) end
    ns.bidDeals = out
end

------------------------------------------------------------------------
-- Auto-vendor: sell what a vendor pays more for - only with fresh AH data
------------------------------------------------------------------------
local BUYBACK_LIMIT = 12 -- the merchant's buyback tab holds 12 items, so never sell more per visit

local function FreshResult(itemID, fresh)
    if not (ns.lastBagResearch and ns.lastBagResearch >= fresh) then return nil end
    for _, it in ipairs(ns.items) do
        if it.itemID == itemID and it.result and not it.posted then return it.result end
    end
end

function ns.AutoVendor()
    local S = ns.S
    if not S.autoVendor or IsShiftKeyDown() then return end
    local now = time()
    local fresh = now - S.freshMinutes * 60
    local keepTools = ns.ToolReserve()
    local toSell, stale, staleValue = {}, 0, 0
    local kept, keptSeen = {}, {}
    pcall(ns.RefreshQuestItems)
    local okP, protected = pcall(ns.ProtectedSet)
    protected = okP and protected or {}
    for bag = 0, LastBagIndex() do
        for slot = 1, (C_Container.GetContainerNumSlots(bag) or 0) do
            local info = C_Container.GetContainerItemInfo(bag, slot)
            -- bound items can't go on the AH, so there is nothing to compare: leave them alone
            if info and info.itemID and not info.isBound and not info.isLocked and not info.hasNoValue
                and not ns.IsUserExcluded(info.itemID) and not keepTools[bag .. ":" .. slot] then
                local qty = info.stackCount or 1
                local vendor = (select(11, C_Item.GetItemInfo(info.itemID)) or 0) * qty
                if vendor > 0 then
                    local sell, ahValue = false, nil
                    local r = FreshResult(info.itemID, fresh)
                    if r and r.verdict == "VENDOR" then
                        -- full model: AH price, cut and deposit risk all lose to the vendor
                        sell = true; ahValue = r.bestEV and (r.bestEV / math.max(1, r.vendorTotal / vendor)) or 0
                    elseif not r then
                        local price, t = ns.KnownPrice(info.itemID)
                        if price and t >= fresh then
                            -- AH net after the cut (deposit ignored, which favors the AH: errs toward keeping)
                            ahValue = math.floor(price * qty * (1 - S.ahCut))
                            sell = vendor > ahValue
                        elseif price then
                            if vendor > math.floor(price * qty * (1 - S.ahCut)) then
                                stale = stale + 1; staleValue = staleValue + vendor
                            end
                        end
                    end
                    if sell then
                        -- would sell it - unless something you're doing needs it
                        local why = ns.QuestNeeds(info.itemID) or protected[info.itemID]
                            or (ns.FlipHolds(info.itemID, info.hyperlink) and "Auto Flip is reselling it")
                            or (ns.KeepSupply and ns.KeepSupply(info.itemID))
                        if why then
                            if not keptSeen[info.itemID] then
                                keptSeen[info.itemID] = true
                                kept[#kept + 1] = (info.hyperlink or "item") .. " (" .. why .. ")"
                            end
                        else
                            table.insert(toSell, { bag = bag, slot = slot, itemID = info.itemID, link = info.hyperlink,
                                qty = qty, vendor = vendor, ah = ahValue })
                        end
                    end
                end
            end
        end
    end

    table.sort(toSell, function(a, b) return (a.vendor - (a.ah or 0)) > (b.vendor - (b.ah or 0)) end)
    local count = math.min(#toSell, BUYBACK_LIMIT)
    if count > 0 then
        local total, ahTotal = 0, 0
        for i = 1, count do
            local s = toSell[i]
            total = total + s.vendor; ahTotal = ahTotal + (s.ah or 0)
            C_Timer.After(0.25 * i, function()
                if not (MerchantFrame and MerchantFrame:IsShown()) then return end
                -- make sure the slot still holds the same item before selling
                local info = C_Container.GetContainerItemInfo(s.bag, s.slot)
                if info and info.itemID == s.itemID and not info.isLocked then
                    C_Container.UseContainerItem(s.bag, s.slot)
                    ns.Print(("Sold %s x%d for %s (AH would net %s)."):format(s.link or "item", s.qty,
                        ns.Money(s.vendor), ns.Money(s.ah)))
                end
            end)
        end
        ns.session.vendored = ns.session.vendored + count
        ns.session.vendoredGold = ns.session.vendoredGold + total
        ns.Print(("Auto-vendoring %d item%s for %s, %s more than the AH would net. Changed your mind? They're in the merchant's Buyback tab."):format(
            count, count == 1 and "" or "s", ns.Money(total), ns.Money(total - ahTotal)))
        if #toSell > count then
            ns.Print(("%d more to sell - reopen the merchant to sell the rest (buyback only holds 12)."):format(#toSell - count))
        end
    end
    if #kept > 0 then
        ns.Print("Not vendored, you need them: " .. table.concat(kept, ", "))
    end
    if stale > 0 then
        ns.Print(("Skipped %d item%s that look worth vendoring (%s): AH prices are older than %d minutes. Scan the AH, then come back."):format(
            stale, stale == 1 and "" or "s", ns.Money(staleValue), S.freshMinutes))
    end
end

------------------------------------------------------------------------
-- Merchant prices (for vendor -> AH opportunities)
------------------------------------------------------------------------
local function ScanMerchant()
    ns.db.merchant = ns.db.merchant or {}
    local npc, zone = UnitName("npc"), GetZoneText()
    for i = 1, (GetMerchantNumItems() or 0) do
        local itemID = GetMerchantItemID(i)
        local price, stack, avail, extended
        if C_MerchantFrame and C_MerchantFrame.GetItemInfo then
            local info = C_MerchantFrame.GetItemInfo(i)
            if info then price, stack, avail, extended = info.price, info.stackCount, info.numAvailable, info.hasExtendedCost end
        else
            local _, _, p, q, n, _, _, ext = GetMerchantItemInfo(i)
            price, stack, avail, extended = p, q, n, ext
        end
        if itemID and price and price > 0 and not extended then
            ns.db.merchant[itemID] = { cost = price / math.max(1, stack or 1), avail = avail, npc = npc, zone = zone, t = time() }
        end
    end
end

------------------------------------------------------------------------
-- Daily price history -> market movers
------------------------------------------------------------------------
local function DayKey(t) return tonumber(date("%Y%m%d", t or time())) end

function ns.RecordHistory()
    local today = DayKey()
    local hist = ns.db.history
    for itemID, m in pairs(ns.db.market) do
        if m.t and DayKey(m.t) == today and m.med and ns.Tradeable(itemID) and (m.s or 99) >= 2 then
            local h = hist[itemID]
            if not h then h = {}; hist[itemID] = h end
            h[today] = { med = m.med, q = m.q }
        end
    end
    -- keep 14 days
    local cutoff = DayKey(time() - 14 * 86400)
    for _, h in pairs(hist) do
        for day in pairs(h) do if day < cutoff then h[day] = nil end end
    end
end

function ns.BuildMovers()
    local today = DayKey()
    local movers = {}
    ns.hasTrendData = false
    for itemID, h in pairs(ns.db.history) do
        local now = h[today]
        if now then
            local prevDay
            for day in pairs(h) do
                if day < today and (not prevDay or day > prevDay) then prevDay = day end
            end
            if prevDay then
                ns.hasTrendData = true
                local before = h[prevDay]
                local m = ns.db.market[itemID]
                if before.med > 0 and m and (m.s or m.n or 0) >= ns.S.dealMinListings and ns.Tradeable(itemID) then
                    local change = (now.med - before.med) / before.med
                    if math.abs(change) >= 0.10 then
                        local name, link, _, _, _, _, _, _, _, icon = C_Item.GetItemInfo(itemID)
                        table.insert(movers, { itemID = itemID, name = name, link = link, icon = icon,
                            before = before.med, now = now.med, change = change, q = now.q })
                    end
                end
            end
        end
    end
    table.sort(movers, function(a, b) return math.abs(a.change) > math.abs(b.change) end)
    while #movers > 200 do table.remove(movers) end
    ns.movers = movers
end

local function ProcessReplicate()
    local total = C_AuctionHouse.GetNumReplicateItems() or 0
    local raw = {}
    local bids = {}
    local gear = {}             -- 2.31.0: greens and blues by exact name, for Auto Flip: one item ID covers every suffix
    local late = {}
    local linkOf = C_AuctionHouse.GetReplicateItemLink
    local i = 0
    local ticker
    ns.fullScanStatus = ("Processing 0 / %d auctions..."):format(total)
    ns.UI.Refresh()
    ns.processingTicker = nil
    local ticks = 0
    local hasExist = C_Item.DoesItemExistByID ~= nil
    local exists = {}           -- itemID -> true/false, asked once per item instead of once per auction
    local timeLeft = C_AuctionHouse.GetReplicateItemTimeLeft
    local getInfo = C_AuctionHouse.GetReplicateItemInfo
    local clock = debugprofilestop
    local BUDGET = 10           -- ms of work per frame, so the game never stutters while it chews through the scan
    ns.fullScanProcessing = true
    ticker = C_Timer.NewTicker(0.01, function()
        if not ns.ahOpen then ns.fullScanProcessing = false; return ns.AbortFullScan("the Auction House was closed.") end
        ticks = ticks + 1
        local start = clock and clock()
        local stop = clock and total or math.min(total, i + 2000)
        while i < stop do
            if clock and (i % 200 == 0) and clock() - start > BUDGET then break end
            -- returns: name, texture, count, quality, usable, level, levelType, minBid, minIncrement,
            --          buyoutPrice, bidAmount, highBidder, bidderFullName, owner, ownerFullName,
            --          saleStatus, itemID, hasAllInfo
            local _, _, count, quality, _, _, _, minBid, minInc, buyout, bidAmount, highBidder, _, owner, ownerFull, _, itemID = getInfo(i)
            -- the game sometimes returns entries for items that don't exist; skip those
            local ok = itemID and exists[itemID]
            if itemID and ok == nil then
                ok = (not hasExist) or C_Item.DoesItemExistByID(itemID) or false
                exists[itemID] = ok
                if ok then ns.NoteQuality(itemID, quality) end
            end
            if ok then
                local band = timeLeft and timeLeft(i) -- 0 <30m, 1 30m-2h, 2 2h-12h, 3 >12h
                if minBid and minBid > 0 and not highBidder then
                    local nextBid = (bidAmount and bidAmount > 0) and (bidAmount + (minInc or 0)) or minBid
                    bids[#bids + 1] = { itemID = itemID, count = math.max(1, count or 1), bid = nextBid,
                        hasBids = (bidAmount or 0) > 0, buyout = buyout, owner = ownerFull or owner, timeLeft = band }
                end
                if buyout and buyout > 0 then
                    count = math.max(1, count or 1)
                    local list = raw[itemID]
                    if not list then list = {}; raw[itemID] = list end
                    list[#list + 1] = { math.floor(buyout / count), count, ownerFull or owner, band }
                    local unloaded = not quality or quality < 0
                    if (quality == 2 or quality == 3 or unloaded) and count == 1 and ns.IsVariantGear(itemID) then
                        local link = not unloaded and linkOf(i) or nil
                        local full = ns.LinkName(link)
                        if full then
                            local g = gear[itemID]
                            if not g then g = {}; gear[itemID] = g end
                            g[#g + 1] = { unit = buyout, name = full, link = link, q = quality, own = IsMe(ownerFull or owner),
                                trap = minBid and minBid > 0 and minBid < buyout * ns.FLIP_RULES.fishing or nil }
                        else      -- 2.33.0: not loaded yet, read again in a moment
                            late[#late + 1] = { i = i, id = itemID, unit = buyout, own = IsMe(ownerFull or owner),
                                trap = minBid and minBid > 0 and minBid < buyout * ns.FLIP_RULES.fishing or nil }
                        end
                    end
                end
            end
            i = i + 1
        end
        ns.fullScanStatus = ("Processing %d / %d auctions..."):format(i, total)
        -- 2.11.0: only the progress line changes while processing - don't redraw the whole list (it flickered)
        if ticks % 10 == 0 then ns.UI.RefreshStatus() end
        if i >= total then
            ticker:Cancel()
            ns.fullScanProcessing = false
            ns.processingTicker = nil
            ns.fullScanFailed = nil
            if total == 0 then
                ns.fullScanStatus = "The AH sent an empty full scan - try again in 15 minutes."
                ns.Print(ns.fullScanStatus)
                return
            end
            local byPrice = function(a, b) return a[1] < b[1] end
            for _, entries in pairs(raw) do table.sort(entries, byPrice) end
            for _, list in pairs(gear) do table.sort(list, function(a, b) return a.unit < b.unit end) end
            ns.gearScan = gear
            ns.rawScan = raw
            ns.FlipScanned()
            ns.FlipResolve(late, gear)
            ns.bidRaw = bids
            ns.ComputeMarket(raw)
            pcall(ns.Rates_OnFullScan, raw)
            ns.BuildDeals(true)
            ns.fullScanStatus = ("Scanned %d auctions. %d deals found."):format(total, #ns.deals)
            local sk = ns.dealsSkipped
            if sk and (sk.junk + sk.gear + sk.thin) > 0 then
                ns.fullScanStatus = ns.fullScanStatus .. (" Ignored %d gray, %d gear and %d one-seller or unproven price gaps."):format(sk.junk, sk.gear, sk.thin)
            end
            -- item names/vendor prices load async; rebuild once they arrive (only if some were missing)
            if ns.dealsMissingInfo then C_Timer.After(3, function() ns.BuildDeals(); ns.UI.Refresh() end) end
            ns.ReEvaluateAll()
            ns.UI.Refresh()
            ns.lastFullScanDone = time()
            ns.Print(ns.fullScanStatus)
            if ns.lastRateNote then ns.Print(ns.lastRateNote) end
        end
    end)
    ns.processingTicker = ticker
end

------------------------------------------------------------------------
-- Events
------------------------------------------------------------------------
local ev = CreateFrame("Frame")
function ns.Scanner_OnLoad()
    ev:RegisterEvent("AUCTION_HOUSE_SHOW")
    ev:RegisterEvent("AUCTION_HOUSE_CLOSED")
    ev:RegisterEvent("COMMODITY_SEARCH_RESULTS_UPDATED")
    ev:RegisterEvent("ITEM_SEARCH_RESULTS_UPDATED")
    ev:RegisterEvent("AUCTION_HOUSE_THROTTLED_SYSTEM_READY")
    ev:RegisterEvent("REPLICATE_ITEM_LIST_UPDATE")
    ev:RegisterEvent("MERCHANT_SHOW")
end

ev:SetScript("OnEvent", function(_, event, arg1)
    if event == "AUCTION_HOUSE_SHOW" then
        ns.ahOpen = true
        ns.UI.Show()
        if ns.UI.SetTab then ns.UI.SetTab("SEARCH") end   -- 2.16.0: the AH opens on Search
        if ns.S.autoScanBags then C_Timer.After(0.5, ns.StartBagScan) end
        -- keep market data and sell rates learning without having to remember to scan
        if ns.autoScanTicker then ns.autoScanTicker:Cancel() end
        ns.autoScanTicker = C_Timer.NewTicker(15, function()
            if not ns.ahOpen or not ns.S.autoFullScan then return end
            if ns.scanning or ns.processingTicker or fullScanPending then return end
            if ns.recipeRun or ns.recipeBuy or ns.buy or ns.flipCur or (ns.flipRun and not ns.flipRun.idle) then return end -- don't start a full scan in the middle of buying
            if ns.FullScanCooldownLeft() == 0 then
                ns.Print("Starting an automatic full scan (/dw autofull off to stop).")
                ns.StartFullScan()
            end
        end)
    elseif event == "AUCTION_HOUSE_CLOSED" then
        ns.ahOpen = false
        ns.AbortFullScan("the Auction House was closed.")
        if ns.autoScanTicker then ns.autoScanTicker:Cancel(); ns.autoScanTicker = nil end
        wipe(queue); FinishCurrent(); ns.scanning = false
        ns.wheelHinted = nil
        ns.UpdateWheelPost()
        ns.UI.Hide()
    elseif event == "COMMODITY_SEARCH_RESULTS_UPDATED" then
        OnCommodityResults(arg1)
    elseif event == "ITEM_SEARCH_RESULTS_UPDATED" then
        OnItemResults(arg1)
    elseif event == "AUCTION_HOUSE_THROTTLED_SYSTEM_READY" then
        Pump()
    elseif event == "MERCHANT_SHOW" then
        pcall(ScanMerchant)
        ns.BuildDeals()
        C_Timer.After(0.3, function()
            local ok, err = pcall(ns.AutoVendor)
            if not ok then ns.Print("auto-vendor error: " .. tostring(err)) end
        end)
    elseif event == "REPLICATE_ITEM_LIST_UPDATE" then
        if fullScanPending then
            fullScanPending = false
            ProcessReplicate()
        end
    end
end)
