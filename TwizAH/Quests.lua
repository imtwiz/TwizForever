-- TwizAH 2.8.0: quest items on the AH.
--
-- Reads your quest log, finds every "collect N of X" objective you haven't finished, works out the
-- item (from Questie's quest data when it's there, else by name), and looks each one up on the AH:
-- how many are listed, the cheapest real price, and what buying exactly what you still need costs.
-- Quest-only items (bound when picked up) never show up on the AH, so those are left out.
-- Quests tab: click a row to buy what you need (commodities: click for a price, click again to
-- confirm; single auctions: one click buys the cheapest one - the game needs a click per purchase).
local ADDON, ns = ...

local needs = {}        -- list shown in the tab
local byItem = {}       -- itemID -> need
local lastBuilt = 0
local looking = 0

local function Secret(v) return issecretvalue and issecretvalue(v) end

------------------------------------------------------------------------
-- which item is an objective
------------------------------------------------------------------------
local questieDB
local function QuestieItems(questID)
    if not questieDB then
        if not (QuestieLoader and QuestieLoader.ImportModule) then return nil end
        local ok, DB = pcall(QuestieLoader.ImportModule, QuestieLoader, "QuestieDB")
        if not (ok and DB and DB.QueryQuestSingle) then return nil end
        questieDB = DB
    end
    local ok, obj = pcall(questieDB.QueryQuestSingle, questID, "objectives")
    if not (ok and type(obj) == "table" and type(obj[3]) == "table") then return nil end
    local ids = {}
    for _, c in ipairs(obj[3]) do if type(c) == "table" and type(c[1]) == "number" then ids[#ids + 1] = c[1] end end
    return ids
end

-- "Linen Cloth: 3/10" or "3/10 Linen Cloth" -> "Linen Cloth"
local function ObjectiveName(text)
    if type(text) ~= "string" or Secret(text) then return nil end
    local n = text:match("^(.-):%s*%d+%s*/%s*%d+") or text:match("^%d+%s*/%s*%d+%s+(.+)$") or text
    n = n:gsub("%s+$", "")
    return n ~= "" and n or nil
end

local nameIndex
local function IDByName(name)
    if not name then return nil end
    -- bags first
    for bag = 0, (NUM_BAG_SLOTS or 4) do
        for slot = 1, (C_Container.GetContainerNumSlots(bag) or 0) do
            local info = C_Container.GetContainerItemInfo(bag, slot)
            if info and info.itemID and C_Item.GetItemInfo(info.itemID) == name then return info.itemID end
        end
    end
    -- everything the full scan has seen (names only for items the game has loaded)
    if not nameIndex then
        nameIndex = {}
        for id in pairs(ns.db.market or {}) do
            local n = C_Item.GetItemInfo(id)
            if n then nameIndex[n] = id end
        end
    end
    return nameIndex[name]
end

-- items that can't be on the AH: bound when picked up, or a quest item
local function NotTradeable(itemID)
    local bind = select(14, C_Item.GetItemInfo(itemID))
    return bind == 1 or bind == 4
end

------------------------------------------------------------------------
-- what you still need
------------------------------------------------------------------------
function ns.BuildQuestNeeds()
    local old = byItem
    needs, byItem = {}, {}
    local n = C_QuestLog.GetNumQuestLogEntries and C_QuestLog.GetNumQuestLogEntries() or 0
    for i = 1, n do
        local info = C_QuestLog.GetInfo(i)
        if info and not info.isHeader and info.questID and not (C_QuestLog.IsComplete and C_QuestLog.IsComplete(info.questID)) then
            local objs = C_QuestLog.GetQuestObjectives(info.questID) or {}
            local qItems = QuestieItems(info.questID)
            local itemIdx = 0
            for _, o in ipairs(objs) do
                if o.type == "item" then
                    itemIdx = itemIdx + 1
                    local req, got = tonumber(o.numRequired) or 0, tonumber(o.numFulfilled) or 0
                    local name = ObjectiveName(o.text)
                    if req > got and not o.finished then
                        local id
                        if qItems then
                            -- match by name when the item is loaded, else by position
                            for _, qid in ipairs(qItems) do if name and C_Item.GetItemInfo(qid) == name then id = qid end end
                            id = id or qItems[itemIdx]
                        end
                        id = id or IDByName(name)
                        if id and NotTradeable(id) then
                            -- quest-only drop: skip
                        else
                            local key = id or ("name:" .. (name or "?"))
                            local e = byItem[key]
                            if not e then
                                -- keep the same entry across rebuilds so a lookup in flight lands on it
                                e = old[key] or { itemID = id, name = name }
                                e.need, e.quests = 0, {}
                                byItem[key] = e
                                needs[#needs + 1] = e
                            end
                            e.need = e.need + (req - got)
                            e.quests[#e.quests + 1] = info.title
                            if id and not e.name then e.name = C_Item.GetItemInfo(id) or name end
                        end
                    end
                end
            end
        end
    end
    for _, e in ipairs(needs) do ns.QuestPrice(e) end
    lastBuilt = GetTime()
    return needs
end

------------------------------------------------------------------------
-- prices: from a lookup (AH open) or the last full scan
------------------------------------------------------------------------
-- cost of the cheapest `need` units from other sellers; also how many are listed
function ns.QuestPrice(e)
    e.avail, e.cost, e.unit, e.top = 0, nil, nil, nil
    local rows = e.rows
    if not rows and e.itemID and ns.rawScan and ns.rawScan[e.itemID] then
        rows = {}
        for _, x in ipairs(ns.rawScan[e.itemID]) do
            if not (ns.IsMe and ns.IsMe(x[3])) then rows[#rows + 1] = { unit = x[1], qty = x[2] } end
        end
        e.fromScan = true
    end
    if not rows then return end
    local qty, cost = 0, 0
    for _, r in ipairs(rows) do
        if not r.own then
            e.avail = e.avail + (r.qty or 1)
            if qty < e.need then
                local take = math.min(r.qty or 1, e.need - qty)
                qty = qty + take; cost = cost + r.unit * take; e.top = r.unit
                e.unit = e.unit or r.unit
            end
        end
    end
    if qty > 0 then e.cost, e.got = cost, qty end
    -- a price far above what the item usually goes for (someone fishing for buyers)
    local ref = ns.TrustedRef and ns.TrustedRef(e.itemID)
    e.pricey = ref and e.top and e.top > ref * 2 or false
end

local function Lookup(e, urgent)
    if not (ns.ahOpen and e.itemID) then return end
    if e.status == "looking" then return end
    e.status = "looking"
    looking = looking + 1
    local stack = (C_Item.GetItemMaxStackSizeByID and C_Item.GetItemMaxStackSizeByID(e.itemID)) or select(8, C_Item.GetItemInfo(e.itemID)) or 1
    e.commodity = stack > 1
    ns.QueueLookup(e.itemID, nil, e.commodity, function(rows)
        looking = math.max(0, looking - 1)
        e.rows = rows or {}
        e.status = (rows and rows[1]) and "ok" or "none"
        e.at = GetTime()
        e.fromScan = nil
        ns.QuestPrice(e)
        if ns.UI and ns.UI.Refresh then ns.UI.Refresh() end
    end, urgent)
end

function ns.RefreshQuestPrices(quiet)
    if not ns.ahOpen then if not quiet then ns.Print("Open the Auction House first.") end return end
    ns.BuildQuestNeeds()
    local n = 0
    for _, e in ipairs(needs) do
        if e.itemID then e.status = nil; Lookup(e); n = n + 1 end
    end
    if not quiet then
        ns.Print(n > 0 and ("Looking up %d quest item%s on the AH..."):format(n, n == 1 and "" or "s")
            or "None of your quests need items you can buy on the AH.")
    end
end

function ns.QuestBuyList()
    if GetTime() - lastBuilt > 2 then ns.BuildQuestNeeds() end
    return needs
end

------------------------------------------------------------------------
-- buying
------------------------------------------------------------------------
function ns.BuyQuestItem(e)
    if not ns.ahOpen then ns.Print("Open the Auction House first."); return end
    if not e.itemID then ns.Print("Couldn't tell which item \"" .. (e.name or "?") .. "\" is - search for it by name on the AH."); return end
    if (e.avail or 0) == 0 then ns.Print((e.name or "That item") .. " isn't on the AH right now."); Lookup(e, true); return end
    local b = ns.buy
    if b and b.quest and b.itemID == e.itemID and b.stage == "ready" then
        if b.total > GetMoney() then
            ns.Print("Not enough gold for that."); pcall(C_AuctionHouse.CancelCommoditiesPurchase); ns.buy = nil
        else
            b.stage = "buying"
            C_AuctionHouse.ConfirmCommoditiesPurchase(b.itemID, b.qty)
        end
        ns.UI.Refresh(); return
    end
    if b and (b.stage == "quote" or b.stage == "buying") then return end
    local qty = math.min(e.need, e.avail)
    if e.commodity ~= false and (e.commodity or (e.rows and e.rows[1] and e.rows[1].commodity)) then
        ns.buy = { itemID = e.itemID, qty = qty, stage = "quote", at = GetTime(), quest = true }
        C_AuctionHouse.StartCommoditiesPurchase(e.itemID, qty)
        ns.Print(("Getting a price for %dx %s... click again to buy."):format(qty, e.name or "item"))
    else
        -- single auctions: buy the cheapest one per click
        for _, r in ipairs(e.rows or {}) do
            if not r.own and r.auctionID then
                local price = r.buyout or (r.unit * (r.qty or 1))
                if price > GetMoney() then ns.Print("Not enough gold for that."); return end
                C_AuctionHouse.PlaceBid(r.auctionID, price)
                ns.Print(("Buying %dx %s for %s."):format(r.qty or 1, e.name or "item", ns.Money(price)))
                e.status = nil
                C_Timer.After(1, function() Lookup(e, true) end)
                return
            end
        end
        Lookup(e, true)
    end
    ns.UI.Refresh()
end

------------------------------------------------------------------------
-- the tab
------------------------------------------------------------------------
local function QuestText(e)
    local t = e.quests[1] or "?"
    if #e.quests > 1 then t = t .. (" +%d"):format(#e.quests - 1) end
    return t
end

ns.UI_RegisterLater = ns.UI_RegisterLater or {}
table.insert(ns.UI_RegisterLater, function(UI)
    UI.RegisterTab("QUESTS", {
        cols = {
            { title = "Item",      w = 190, j = "LEFT" },
            { title = "Quest",     w = 170, j = "LEFT" },
            { title = "Need",      w = 45,  j = "RIGHT" },
            { title = "On AH",     w = 55,  j = "RIGHT" },
            { title = "Each",      w = 75,  j = "RIGHT" },
            { title = "Cost",      w = 85,  j = "RIGHT" },
            { title = "",          w = 60,  j = "CENTER" },
        },
        list = function()
            local list = {}
            for _, e in ipairs(ns.QuestBuyList()) do list[#list + 1] = e end
            -- buyable first, cheapest first
            table.sort(list, function(a, b)
                local ca, cb = a.cost and 0 or 1, b.cost and 0 or 1
                if ca ~= cb then return ca < cb end
                return (a.cost or 0) < (b.cost or 0)
            end)
            return list
        end,
        fill = function(row, e, c, ItemLabel)
            c[1]:SetText(e.itemID and ItemLabel(nil, nil, e.itemID) or ("|cffb0b0b0" .. (e.name or "?") .. "|r"))
            c[2]:SetText("|cff9aa1ab" .. QuestText(e) .. "|r")
            c[3]:SetText(e.need)
            if e.status == "looking" then
                c[4]:SetText("|cff808080...|r"); c[5]:SetText(""); c[6]:SetText(""); c[7]:SetText("")
            elseif (e.avail or 0) > 0 then
                c[4]:SetText(e.avail < e.need and ("|cffffb040" .. e.avail .. "|r") or e.avail)
                c[5]:SetText((e.pricey and "|cffff6060" or "") .. ns.Money(e.unit) .. (e.pricey and "|r" or ""))
                c[6]:SetText(ns.Money(e.cost) .. (e.fromScan and " |cff808080*|r" or ""))
                local b = ns.buy
                c[7]:SetText((b and b.quest and b.itemID == e.itemID and b.stage == "ready") and "|cff40ff40Confirm|r" or "|cfff0c45cBuy|r")
            else
                c[4]:SetText(e.status == "none" and "|cff8080800|r" or "|cff808080?|r")
                c[5]:SetText(""); c[6]:SetText(""); c[7]:SetText("")
            end
            local b = ns.buy
            row.sel:SetShown(b and b.quest and b.itemID == e.itemID or false)
        end,
        tooltip = function(e)
            GameTooltip:AddLine(" ")
            for _, q in ipairs(e.quests) do GameTooltip:AddLine("Quest: " .. q, 1, 0.82, 0) end
            GameTooltip:AddDoubleLine("You still need", e.need, 1, 1, 1, 1, 1, 1)
            if (e.avail or 0) > 0 then
                GameTooltip:AddDoubleLine("Listed on the AH", e.avail, 1, 1, 1, 1, 1, 1)
                GameTooltip:AddDoubleLine(("Buying %d costs"):format(e.got or 0), ns.Money(e.cost), 1, 1, 1)
                if e.pricey then GameTooltip:AddLine("Priced well above what it usually sells for - check before buying.", 1, 0.4, 0.4, true) end
                if e.fromScan then GameTooltip:AddLine("* from your last full scan - Refresh for live prices.", 0.6, 0.6, 0.6, true) end
                GameTooltip:AddLine(e.commodity == false and "Click to buy the cheapest one (one click per auction)."
                    or "Click for a price, click again to buy exactly what you need.", 0.6, 0.6, 0.6, true)
            elseif e.status == "none" then
                GameTooltip:AddLine("None listed right now.", 0.6, 0.6, 0.6)
            elseif not e.itemID then
                GameTooltip:AddLine("Couldn't tell which item this is (Questie not loaded?).", 0.6, 0.6, 0.6, true)
            end
        end,
        onClick = function(e) ns.BuyQuestItem(e) end,
        summary = function()
            local list = ns.QuestBuyList()
            if #list == 0 then return "None of your quests need items that can be bought on the AH." end
            local buyable, total, short = 0, 0, 0
            for _, e in ipairs(list) do
                if e.cost then buyable = buyable + 1; total = total + e.cost end
                if (e.avail or 0) > 0 and e.avail < e.need then short = short + 1 end
            end
            local t = ("%d quest item%s you still need. %d on the AH: %s for everything listed."):format(
                #list, #list == 1 and "" or "s", buyable, ns.Money(total))
            if short > 0 then t = t .. (" %d not fully stocked."):format(short) end
            if looking > 0 then t = t .. " Looking up..." end
            if not ns.ahOpen then t = t .. " Open the AH for live prices." end
            return t
        end,
        buttons = {
            { text = "Refresh", width = 80, onClick = function() ns.RefreshQuestPrices() end,
              tooltip = function() GameTooltip:SetText("Look every quest item up on the AH now.") end },
        },
        onShow = function() if ns.ahOpen and GetTime() - lastBuilt > 30 then ns.RefreshQuestPrices(true) end end,
    })
end)

local ev = CreateFrame("Frame")
for _, e in ipairs({ "AUCTION_HOUSE_SHOW", "QUEST_LOG_UPDATE", "AUCTION_HOUSE_PURCHASE_COMPLETED", "COMMODITY_PURCHASE_SUCCEEDED" }) do
    pcall(ev.RegisterEvent, ev, e)
end
local told = false
ev:SetScript("OnEvent", function(_, event)
    if event == "AUCTION_HOUSE_SHOW" then
        -- a moment after opening, so the bag research goes first
        C_Timer.After(2, function()
            if not ns.ahOpen then return end
            ns.RefreshQuestPrices(true)
            C_Timer.After(8, function()
                if told or not ns.ahOpen then return end
                local on, cost = 0, 0
                for _, e in ipairs(needs) do if e.cost then on = on + 1; cost = cost + e.cost end end
                if on > 0 then
                    told = true
                    ns.Print(("%d item%s your quests need %s on the AH (%s for all of it) - see the Quests tab or /dw quests."):format(
                        on, on == 1 and "" or "s", on == 1 and "is" or "are", ns.Money(cost)))
                end
            end)
        end)
    elseif event == "QUEST_LOG_UPDATE" then
        lastBuilt = 0
    elseif event == "AUCTION_HOUSE_PURCHASE_COMPLETED" or event == "COMMODITY_PURCHASE_SUCCEEDED" then
        -- bought something: fresh counts and prices once the bags and quest log catch up
        C_Timer.After(1, function() if ns.ahOpen and needs[1] then ns.RefreshQuestPrices(true) end end)
    end
end)
