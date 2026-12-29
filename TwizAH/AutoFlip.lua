-- TwizAH 2.31.0: Auto Flip - finds what to buy and resell, checks it live, prices it and tracks it.
--   * It decides what, how many and at what price. You make every purchase and post yourself: one click,
--     key press or mouse-wheel notch each (the game requires that; nothing here runs unattended).
--   * It buys low-level green armor with good suffixes, each exact suffix priced on its own, and gaps in
--     materials and consumables; from 200g invested also low-level blues.
--   * Anything listed below what a vendor pays is bought at any stage.
--   * It never prices off bait, fishing buyouts (tiny bid, huge buyout) or a single seller's wall, never
--     sells under what you paid plus the AH cut, and spreads your gold over many items.
local ADDON, ns = ...

local GOLD = 10000
local R = {
    stage2 = 100 * GOLD, stage3 = 200 * GOLD,
    itemShare = 0.10, itemShareSmall = 0.20, small = 5 * GOLD,   -- most of the pot in one item
    deposits = 0.05,         -- of your investment, kept back to pay AH deposits
    gearX = 2, blueX = 2,    -- gear must resell for at least twice its price
    gearChance = 0.40, blueChance = 0.60,
    soloX = 2.5, soloChance = 0.30, soloShare = 0.60, soloNeed = 3,   -- the only one of its suffix: priced from its other suffixes
    testQty = 10, testSellers = 5,                                    -- trade goods whose sell speed isn't learned yet
    greenLevel = 60, blueLevel = 29,
    anyGreenX = 1.5, anyGreenChance = 0.5, anyGreenNeed = 2,   -- 2.35.0: any green drop, priced only from listings of that exact item
    undercut = 1,            -- 2.35.0: gear is posted 1c under the next cheapest listing
    belowWall = 0.85, jump = 1.15,
    dailyShare = 0.20, minDaily = 5, crash = 0.70,
    floorMats = 1.15, floorGear = 1.20,
    keep = 5,
    fishing = 0.05,          -- opening bid under 5% of the buyout: the buyout isn't a price
    readyFor = 30, quoteFor = 10,
}
ns.FLIP_RULES = R

-- suffixes that sell, by armor type, with a rough multiple of the item's base price. The multiples only
-- cap an optimistic price; what is bought is decided by live listings of the same exact item.
local CLOTH, LEATHER, MAIL = 1, 2, 3
local GOOD = {
    [CLOTH]   = { ["Shadow Wrath"] = 10.5, ["Magic"] = 5.3, ["Healing"] = 4.1, ["Frozen Wrath"] = 3.8, ["Eagle"] = 2.5 },
    [LEATHER] = { ["Tiger"] = 2.5, ["Monkey"] = 2.2, ["Magic"] = 2.2, ["Healing"] = 2 },
    [MAIL]    = { ["Bear"] = 3.1, ["Tiger"] = 2.1 },
}

------------------------------------------------------------------------
-- names, saved data
------------------------------------------------------------------------
-- "Bandit Cloak of the Monkey" from its link: gear is told apart by its full name, not its item ID
function ns.LinkName(link)
    if type(link) ~= "string" then return nil end
    local n = link:match("|h%[(.-)%]|h")
    if n and n ~= "" then return n end
    return (C_Item.GetItemInfo(link))
end
local LinkName = ns.LinkName

function ns.FlipSuffix(name)
    if not name then return nil end
    return name:match(" of the ([%a ]+)$") or name:match(" of ([%a ]+)$")
end

local function Who() return (UnitName("player") or "?") .. "-" .. (GetRealmName() or "?") end
local function DB()
    ns.db.flip = ns.db.flip or {}
    local w = Who()
    local d = ns.db.flip[w]
    if not d then d = {}; ns.db.flip[w] = d end
    d.lots = d.lots or {}       -- [key] = { id, name, link, gear, q (not posted), n (unsold), c (their cost), target, posts, exp }
    d.stats = d.stats or { spent = 0, earned = 0, profit = 0, buys = 0, sales = 0, expired = 0 }
    return d
end
ns.FlipDB = DB

local function KeyOf(id, name, gear) return gear and (id .. "|" .. (name or "?")) or tostring(id) end
local function LotFor(itemID, link)
    if not ns.db then return nil end
    local lots = DB().lots
    return lots[tostring(itemID)] or lots[KeyOf(itemID, LinkName(link), true)]
end

-- a flip that's waiting to be sold: Post All and auto-vendor leave it to Auto Flip
function ns.FlipHolds(itemID, link)
    local lot = itemID and LotFor(itemID, link)
    return lot and lot.q > 0 and not lot.vendor and lot or nil
end

------------------------------------------------------------------------
-- gold
------------------------------------------------------------------------
ns.flipRun = nil         -- { spent, buys, posts, idle }
local cur                -- the step waiting for you: { kind, stage, d, ... }
local skipped, bad, live, nextCheck = {}, {}, {}, {}
local planCache, planAt
local planDirty, replanQueued = false, false
local listCache, listAt          -- the Flip tab's rows, kept for half a second
local needInfo, infoTries = false, 0
local why = {}           -- what the last plan turned down, and why: /dw flip why
local function No(reason) why[reason] = (why[reason] or 0) + 1 end

-- 2.32.0: you say how much gold Auto Flip may use. It never has more of your own gold out than that:
--   pot  = what you put in + profit made since - losses, lost deposits and items you released
--   used = what the flips you hold cost + deposits out on the AH
local function Used()
    local t, dep = 0, 0
    for _, lot in pairs(DB().lots) do
        t = t + lot.c
        for _, p in ipairs(lot.posts) do dep = dep + (p.d or 0) end
    end
    return t, dep
end
function ns.FlipPot()
    local db = DB()
    local invest = db.invest or 0
    if invest <= 0 then return 0, 0 end
    return math.max(0, math.floor(invest + db.stats.profit - (db.base or 0) - (db.out or 0))), invest
end
-- entering an amount (again) starts the count fresh
function ns.FlipInvest(copper)
    local db = DB()
    db.invest, db.base, db.out = math.max(0, copper or 0), db.stats.profit, 0
    planCache = nil
end
function ns.FlipWorth() return GetMoney() + (Used()) end
function ns.FlipStage(pot)
    pot = pot or ns.FlipPot()
    return pot >= R.stage3 and 3 or pot >= R.stage2 and 2 or 1
end

-- how much the next purchase may cost, and the most to hold in one item
function ns.FlipBudget()
    local money = GetMoney()
    local pot, invest = ns.FlipPot()
    local held, dep = Used()
    local used = held + math.max(dep, pot * R.deposits)
    -- your own gold first; profit goes back in only while your bags keep at least what you invested
    local own = math.max(0, math.min(invest, pot) - used)
    local all = math.max(0, pot - used)
    local free = math.min(money, math.max(own, math.min(all, money - invest)))
    return math.max(0, math.floor(free)), math.floor(pot * (pot < R.small and R.itemShareSmall or R.itemShare))
end
-- may this deposit still be paid out of the pot?
local function DepositFits(dep)
    local held, out = Used()
    return dep <= GetMoney() and held + out + dep <= ns.FlipPot()
end

-- 2.33.1: the list stays put. Something changed: work the plan out again, but at most every few seconds
-- (each time is a pass over the whole scan, which made the window hitch and reshuffle on every buy).
local REPLAN_GAP = 5
local function Invalidate() planDirty = true; listCache = nil end
local function Reset() planCache, planDirty, listCache = nil, false, nil end     -- fresh scan or new settings: right away
-- one item is done (bought, gone, dearer): take just that row out, in place
local function Drop(key)
    if key and planCache then
        for i = #planCache, 1, -1 do if planCache[i].key == key then table.remove(planCache, i) end end
    end
    listCache = nil
end
ns.FlipInvalidate = Invalidate

------------------------------------------------------------------------
-- the maths (no game calls in these two: tested on their own)
------------------------------------------------------------------------
-- Materials and consumables. The AH always sells the cheapest units first, so the only thing worth buying
-- is the whole cheap end of the list, up to a price jump. entries: { {unit, qty, owner}, ... } cheapest first.
-- o: ref (what several sellers ask), norm (usual price), capQty, capGold, cut
function ns.FlipGap(entries, o)
    local levels = {}
    for _, e in ipairs(entries) do
        if not (ns.IsMe and ns.IsMe(e[3])) then
            local l = levels[#levels]
            if l and l[1] == e[1] then l[2] = l[2] + e[2] else levels[#levels + 1] = { e[1], e[2] } end
        end
    end
    local ref = o.ref
    if not ref or #levels < 2 then return nil end
    local wall, most = nil, 0
    for _, l in ipairs(levels) do
        if l[1] <= ref * 2.5 and l[2] > most then wall, most = l[1], l[2] end
    end
    if not wall then return nil end
    local normal = o.norm or ref
    local keep = 1 - (o.cut or 0.05)
    local qty, cost, best = 0, 0, nil
    for k = 1, #levels - 1 do
        local u = levels[k][1]
        if u > wall * R.belowWall or u > normal then break end
        qty, cost = qty + levels[k][2], cost + u * levels[k][2]
        if qty > o.capQty or cost > o.capGold then break end
        local nextUp = levels[k + 1][1]
        if nextUp >= u * R.jump then
            local target = math.floor(math.min(nextUp, wall, ref, normal))
            local avg = cost / qty
            local net = target * keep - avg
            if net > 0 and target >= avg * R.floorMats and (not best or net * qty > best.profit) then
                best = { qty = qty, cost = cost, target = target, wall = wall, top = u, profit = math.floor(net * qty) }
            end
        end
    end
    return best
end

-- Gear. same: every listing of one exact item (suffix included), cheapest first: { unit, own, trap }.
-- est: rough value from the item's other suffixes, or nil. o: x, chance, need, vendor, cut
function ns.FlipPickGear(same, est, o)
    local first, rest = nil, {}
    for _, e in ipairs(same) do
        if not e.own then
            if not first then first = e
            elseif not e.trap then rest[#rest + 1] = e.unit end
        end
    end
    if not first then return nil, "gone" end
    local x, chance, solo = o.x, o.chance, false
    if #rest == 0 and est and o.solo then       -- nobody else sells this suffix: a cautious guess, and a bigger discount
        rest[1], x, chance, solo = est * R.soloShare, R.soloX, R.soloChance, true
    end
    if #rest < (o.need or 1) then return nil, "alone" end
    if #rest == 1 and not est then return nil, "alone" end        -- one asking price and nothing to check it against
    local target = rest[1] - (solo and 0 or R.undercut)      -- 2.35.0: 1c under the next one
    if est and not solo then target = math.min(target, est * (#rest >= 2 and 3 or 1.5)) end     -- two sellers agreeing count for more
    target = math.floor(target)
    if target < first.unit * x then return nil, "price" end
    local net = target * (1 - (o.cut or 0.05)) - first.unit
    local value = chance * net + (1 - chance) * math.min(0, (o.vendor or 0) - first.unit)
    if net <= 0 or value <= 0 then return nil, "price" end
    return { entry = first, cost = first.unit, target = target, profit = math.floor(net), value = value, others = solo and 0 or #rest }
end

-- the lowest you'd sell for: what you paid plus a margin, and never less than a vendor nets you
function ns.FlipFloor(lot)
    local avg = lot.c / math.max(1, lot.n)
    return math.max(math.ceil(avg * (lot.gear and R.floorGear or R.floorMats)),
        math.ceil((lot.vend or 0) / (1 - ns.S.ahCut)) + 1)
end

-- the price to post at: match the lowest real one (at the same price the newest listing sells first).
-- Returns price, bait units ignored
function ns.FlipSellPrice(lot, rows)
    local others, own = {}, nil
    for _, r in ipairs(rows or {}) do
        if r.own then own = own or r.unit
        elseif not bad[r.auctionID or 0] and not r.trap then others[#others + 1] = r end
    end
    local i, ignored = 1, 0
    if not lot.gear then
        -- one or two cheap singles in front of the real supply will be gone in a moment
        while others[i + 1] and ignored + others[i].qty <= 2 and others[i + 1].unit >= others[i].unit * R.jump do
            ignored = ignored + others[i].qty; i = i + 1
        end
    end
    if ignored == 0 then
        local skip, n = ns.SkipBait(others, nil, lot.target)
        i, ignored = skip, n
    end
    local low = others[i] and others[i].unit
    if low and lot.gear then low = math.max(1, low - R.undercut) end     -- 2.35.0: gear goes up 1c under the next one
    if own and (not low or own <= low) then low = own end
    if not low then return lot.target, ignored end
    -- one lone high asking price isn't the market; two sellers near each other are
    local agree = others[i + 1] and others[i + 1].unit <= others[i].unit * 1.5
    if low > lot.target * (agree and 3 or 1.5) then low = math.floor(lot.target * 1.25) end
    return low, ignored
end

------------------------------------------------------------------------
-- what to buy
------------------------------------------------------------------------
local function Held(key)
    local lot = DB().lots[key]
    return lot and lot.n or 0, lot and lot.c or 0
end
local function Allowed(id)
    return not ns.IsExcluded(id) and not (ns.KeepSupply and ns.KeepSupply(id))
end
local function Info(id, link)
    local name, l, _, _, minLevel, _, _, _, equip, icon, vendor = C_Item.GetItemInfo(link or id)
    if not name then C_Item.RequestLoadItemDataByID(id); needInfo = true; return nil end
    return { name = name, link = link or l, level = minLevel or 0, equip = equip, icon = icon, vendor = vendor or 0 }
end

-- what the commodity rules need to know about an item; nil + reason when it isn't one to flip
local function MatLimits(id, free, perItem)
    local perHour = ns.MarketStats(id)
    if not ns.Tradeable(id) or not Allowed(id) then return nil end
    local daily = perHour and perHour * 24
    if daily and daily < R.minDaily then return nil, "slow" end
    -- speed not learned yet: only trade goods, only a handful
    if not daily and select(6, C_Item.GetItemInfoInstant(id)) ~= 7 then return nil, "speed" end
    local m = ns.scanMarket and ns.scanMarket[id]
    if not m or m.sellers < (daily and 3 or R.testSellers) then return nil, "sellers" end
    local ref, norm = ns.DealReference(id, m)
    if not norm and m.sellers < 5 then return nil, "sellers" end
    if norm and m.value < norm * R.crash then return nil, "falling" end
    local merch = ns.db.merchant and ns.db.merchant[id]
    if merch and merch.cost and ref then ref = math.min(ref, merch.cost) end   -- nobody pays more than a vendor charges
    local n, c = Held(tostring(id))
    return { ref = ref, norm = norm, daily = daily, cut = ns.S.ahCut,
        capQty = (daily and math.floor(daily * R.dailyShare) or R.testQty) - n, capGold = math.min(free, perItem - c) }
end

local function BaseValue(list, name)
    local v = {}
    for _, e in ipairs(list) do if e.name ~= name and not e.trap then v[#v + 1] = e.unit end end
    if #v < 2 then return nil end
    table.sort(v)
    return v[math.max(1, math.ceil(#v * 0.25))], #v
end

-- how one exact piece of gear may be flipped right now: options for FlipPickGear, estimate; or nil
local function GearRules(id, e, list, stage)
    local _, _, _, _, _, class, sub = C_Item.GetItemInfoInstant(id)
    if e.q == 3 then
        if stage < 3 then return nil, "blue" end
        local info = Info(id, e.link)
        if not info then return nil, "loading" end
        if info.level > R.blueLevel then return nil, "level" end
        return { x = R.blueX, chance = R.blueChance, need = 3, vendor = info.vendor, cut = ns.S.ahCut }, nil, info
    end
    local suffix = ns.FlipSuffix(e.name)
    local mult = class == 4 and suffix and GOOD[sub] and GOOD[sub][suffix]
    local info = Info(id, e.link)
    if not info then return nil, "loading" end
    if not mult and class == 4 and sub == CLOTH and suffix and info.equip == "INVTYPE_CLOAK" then   -- everyone wears cloaks
        mult = GOOD[LEATHER][suffix] or GOOD[MAIL][suffix]
    end
    if not mult then
        -- 2.35.0: any other green drop (weapons too): bought only when at least two others list the very same
        -- item well above it, and resold 1c under the next one
        if info.level > R.greenLevel then return nil, "level" end
        return { x = R.anyGreenX, chance = R.anyGreenChance, need = R.anyGreenNeed, vendor = info.vendor, cut = ns.S.ahCut }, nil, info
    end
    if info.level > R.greenLevel then return nil, "level" end
    local base, nBase = BaseValue(list, e.name)
    return { x = R.gearX, chance = R.gearChance, need = 1, solo = base and nBase >= R.soloNeed, vendor = info.vendor, cut = ns.S.ahCut }, base and base * mult, info
end

local function Same(list, name)
    local out = {}
    for _, e in ipairs(list) do if e.name == name then out[#out + 1] = e end end
    return out
end

-- { kind = "GEAR"|"MATS"|"VENDOR", key, itemID, name, link, qty, cost, target, profit, why }, best first
function ns.FlipPlan(force)
    if planCache and not force then
        local age = GetTime() - planAt
        if not planDirty and age < 60 then return planCache end
        if age < REPLAN_GAP then
            if not replanQueued then
                replanQueued = true
                C_Timer.After(REPLAN_GAP - age + 0.05, function() replanQueued = false; if ns.UI then ns.UI.Refresh() end end)
            end
            return planCache
        end
    end
    local plan = {}
    planCache, planAt, planDirty, listCache = plan, GetTime(), false, nil
    needInfo = false
    wipe(why)
    if not ns.rawScan then return plan end
    local stage, minProfit = ns.FlipStage(), ns.S.flipMinProfit or 300
    local free, perItem = ns.FlipBudget()
    if free <= 0 then return plan end
    local function Add(d)
        if skipped[d.key] then No("live") elseif d.cost > free then No("dear") elseif d.profit < minProfit then No("small") else
            d.rank = d.rank or d.profit
            plan[#plan + 1] = d
        end
    end
    for id, entries in pairs(ns.rawScan) do
        entries = live[tostring(id)] or entries
        local e1 = entries[1]
        if e1 and Allowed(id) and not ns.IsVariantGear(id) then
            -- below what a vendor pays: no risk
            local _, _, _, _, _, _, _, _, _, icon, vendor = C_Item.GetItemInfo(id)
            if not vendor then needInfo = true end        -- asking for it also makes the game load it
            if vendor and vendor > 0 and e1[1] < vendor then
                local qty, cost = 0, 0
                local room = math.min(free, perItem - select(2, Held(tostring(id))))
                for _, e in ipairs(entries) do
                    if e[1] >= vendor then break end
                    if not ns.IsMe(e[3]) then
                        local take = math.min(e[2], math.floor((room - cost) / e[1]))
                        if take <= 0 then break end
                        qty, cost = qty + take, cost + take * e[1]
                    end
                end
                if qty > 0 then
                    Add({ kind = "VENDOR", key = tostring(id), itemID = id, icon = icon, qty = qty, cost = cost, target = vendor,
                        profit = vendor * qty - cost, why = "Listed below what a vendor pays." })
                end
            else
                No("mats")
                local o, no = MatLimits(id, free, perItem)
                local g = o and ns.FlipGap(entries, o)
                if no then No(no) elseif o and not g then No("gap") end
                if g then
                    local p = ns.SellRates(id, g.qty)[ns.S.flipHours or 1]
                    Add({ kind = "MATS", key = tostring(id), itemID = id, icon = icon, qty = g.qty, cost = g.cost, target = g.target,
                        profit = g.profit, rank = g.profit * p,
                        why = ("Buys everything up to %s; the next price is %s. Most units are listed at %s. %s"):format(
                            ns.Money(g.top), ns.Money(g.target), ns.Money(g.wall), o.daily and ("About %d sell a day."):format(o.daily) or "Its sell speed isn't learned yet, so only a few.") })
                end
            end
        end
    end
    for id, list in pairs(ns.gearScan or {}) do
        if Allowed(id) then
            local seen = {}
            for _, e in ipairs(list) do
                if not seen[e.name] then
                    seen[e.name] = true
                    local key = KeyOf(id, e.name, true)
                    local n, c = Held(key)
                    No("gear")
                    if skipped[key] then No("live")
                    elseif n >= R.keep then No("held")
                    else
                        local o, est, info = GearRules(id, e, list, stage)
                        local pick, no
                        if o then pick, no = ns.FlipPickGear(live[key] or Same(list, e.name), est, o) else no = est end
                        if not pick then No(no or "price")
                        elseif pick.cost > perItem - c then No("dear")
                        else
                            Add({ kind = "GEAR", key = key, itemID = id, name = e.name, link = e.link, icon = info.icon, qty = 1,
                                cost = pick.cost, target = pick.target, profit = pick.profit, rank = pick.value, est = est, o = o,
                                why = pick.others == 0 and ("The only one with this suffix. Its other suffixes suggest about %s."):format(ns.Money(pick.target))
                                    or ("The next one with the same suffix asks %s or more (%d other%s listed)."):format(
                                    ns.Money(pick.target), pick.others, pick.others == 1 and "" or "s") })
                        end
                    end
                end
            end
        end
    end
    table.sort(plan, function(a, b)
        if (a.kind == "VENDOR") ~= (b.kind == "VENDOR") then return a.kind == "VENDOR" end
        if a.rank ~= b.rank then return a.rank > b.rank end
        return a.key < b.key
    end)
    if needInfo and infoTries < 8 then
        infoTries = infoTries + 1
        C_Timer.After(3, function() Invalidate(); if ns.UI then ns.UI.Refresh() end end)
    end
    return plan
end

-- still waiting for the game to send item names? Then "nothing to buy" would be too early to say.
local function Loading() return (needInfo and infoTries < 8) or (ns.flipPending or 0) > 0 end

local REASONS = {
    { "suffix", "suffix or type isn't one that sells" }, { "level", "level too high" }, { "blue", "blue (from 200g invested)" },
    { "alone", "no price to compare with" }, { "price", "not cheap enough to resell" }, { "loading", "item data still loading" },
    { "held", "you hold enough already" }, { "speed", "sell speed not learned yet" }, { "slow", "sells too slowly" },
    { "sellers", "too few listings to trust the price" }, { "falling", "price is falling" }, { "gap", "no cheap end to buy up" },
    { "dear", "costs more than your limit per item" }, { "small", "profit too small" }, { "live", "gone, dearer or tried already" },
}
function ns.FlipWhy()
    local plan = ns.FlipPlan()
    if not ns.rawScan then return { "Auto Flip: no full scan yet since you logged in." } end
    local out = { ("Auto Flip looked at %d kinds of greens and blues and %d materials and consumables: %d worth buying."):format(why.gear or 0, why.mats or 0, #plan) }
    if (ns.flipPending or 0) > 0 then out[#out + 1] = ("  %d listings still loading"):format(ns.flipPending) end
    for _, r in ipairs(REASONS) do
        if why[r[1]] then out[#out + 1] = ("  %d: %s"):format(why[r[1]], r[2]) end
    end
    local free, perItem = ns.FlipBudget()
    out[#out + 1] = ("  Can spend %s now, %s in one item."):format(ns.Money(free), ns.Money(perItem))
    return out
end
function ns.FlipWhyCounts() return why end

-- 2.33.0: the full scan lists items the game hasn't loaded yet with no quality and no link (most of them on
-- the first scan of a session). Those used to be dropped; now they're read again as the game sends them.
function ns.FlipResolve(pending, gear)
    ns.flipPending = #pending
    if #pending == 0 then return end
    local asked, tries, pos, left, touched = {}, 0, 1, {}, {}
    local clock = debugprofilestop
    local ticker
    local wait = 0
    local function Finish()
        ticker:Cancel()
        if ns.gearScan == gear then ns.flipPending = 0; Invalidate(); if ns.UI then ns.UI.Refresh() end end
    end
    ticker = C_Timer.NewTicker(0.05, function()
        if ns.gearScan ~= gear or not ns.ahOpen then return Finish() end
        if GetTime() < wait then return end
        local start = clock and clock()
        while pos <= #pending do
            local p = pending[pos]
            local quality = select(4, C_AuctionHouse.GetReplicateItemInfo(p.i))
            local link = quality and quality >= 0 and C_AuctionHouse.GetReplicateItemLink(p.i)
            local name = link and LinkName(link)
            if name then
                ns.NoteQuality(p.id, quality)
                if quality == 2 or quality == 3 then
                    local g = gear[p.id]
                    if not g then g = {}; gear[p.id] = g end
                    g[#g + 1] = { unit = p.unit, name = name, link = link, q = quality, own = p.own, trap = p.trap }
                    touched[p.id] = true
                end
            else
                if not asked[p.id] then asked[p.id] = true; C_Item.RequestLoadItemDataByID(p.id) end
                left[#left + 1] = p
            end
            pos = pos + 1
            if clock and pos % 50 == 0 and clock() - start > 8 then break end
        end
        if pos <= #pending then return end
        for id in pairs(touched) do table.sort(gear[id], function(a, b) return a.unit < b.unit end) end
        if next(touched) then
            Invalidate()
            if ns.flipRun then ns.flipRun.idle = false end
        end
        tries = tries + 1
        pending, left, touched, pos = left, {}, {}, 1
        ns.flipPending = #pending
        if #pending == 0 or tries >= 30 then return Finish() end
        wait = GetTime() + 1
    end)
end

------------------------------------------------------------------------
-- what you hold
------------------------------------------------------------------------
local function InBags(lot)
    local locs, n = {}, 0
    for bag = 0, (NUM_TOTAL_EQUIPPED_BAG_SLOTS or NUM_BAG_SLOTS or 4) do
        for slot = 1, (C_Container.GetContainerNumSlots(bag) or 0) do
            local i = C_Container.GetContainerItemInfo(bag, slot)
            if i and i.itemID == lot.id and not i.isBound and (not lot.gear or LinkName(i.hyperlink) == lot.name) then
                locs[#locs + 1] = ItemLocation:CreateFromBagAndSlot(bag, slot)
                n = n + (i.stackCount or 1)
                lot.link = lot.gear and i.hyperlink or lot.link
            end
        end
    end
    return n, locs
end

-- 2.34.2: the flip's own units in your bags. Bought items come by mail, so units of the same item you
-- already carried aren't the flip's: lot.own remembers how many you had when you bought, and those are
-- left alone (before, Auto Flip offered to post your own 9 Black Diamonds while the 198 it bought sat in the mail).
local function FlipHave(lot)
    local n, locs = InBags(lot)
    local own = lot.own or 0
    if n < own then own = n; lot.own = n end        -- you used, sold or banked some of your own
    return math.max(0, n - own), locs, n
end

local function AddLot(d, qty, cost, ownBefore)
    local db = DB()
    local lot = db.lots[d.key]
    if not lot then
        lot = { id = d.itemID, gear = d.kind == "GEAR" or nil, q = 0, n = 0, c = 0, exp = 0, posts = {} }
        db.lots[d.key] = lot
    end
    if ownBefore and lot.q <= 0 then lot.own = ownBefore end
    lot.name = d.name or C_Item.GetItemInfo(d.itemID) or lot.name
    lot.link = d.link or lot.link
    lot.vend = select(11, C_Item.GetItemInfo(d.link or d.itemID)) or lot.vend or 0
    lot.q, lot.n, lot.c, lot.t = lot.q + qty, lot.n + qty, lot.c + cost, time()
    lot.target = d.target
    lot.vendor = d.kind == "VENDOR" or nil
    lot.toVendor = lot.vendor        -- bought for the vendor (not just priced that way today)
    local s = db.stats
    s.spent, s.buys = s.spent + cost, s.buys + 1
    if ns.flipRun then ns.flipRun.spent = ns.flipRun.spent + cost; ns.flipRun.buys = ns.flipRun.buys + 1 end
end

-- q units have left your hands for `net` copper
local function Settle(key, lot, q, net)
    local s = DB().stats
    q = math.min(q, lot.n)
    if q <= 0 then return end
    local cost = lot.c * q / lot.n
    lot.n, lot.c = lot.n - q, lot.c - cost
    s.earned, s.profit, s.sales = s.earned + net, s.profit + net - cost, s.sales + 1
    if lot.n <= 0 then DB().lots[key] = nil end
    Invalidate()
end

-- the AH took a post (called from ns.RecordPost)
function ns.FlipPosted(it, r)
    local lot = it.flipKey and DB().lots[it.flipKey] or LotFor(it.itemID, it.link)
    if not lot then return end
    local q = math.min(it.isCommodity and it.qty or 1, lot.q)
    if q <= 0 then return end
    lot.q = lot.q - q
    lot.posts[#lot.posts + 1] = { q = q, u = r.postUnit, d = r.deposit or 0, t = time() }
    if it.flipKey and ns.flipRun then ns.flipRun.posts = ns.flipRun.posts + 1 end
end

-- sold / expired / cancelled (called from ns.RecordOutcome, once per result). count: units, when the game says
function ns.FlipOutcome(name, kind, count)
    if not (ns.db and name) then return end
    for key, lot in pairs(DB().lots) do
        local p = lot.name == name and lot.posts[1]
        if p then
            local q = math.min(count or p.q, p.q)
            if kind == "sold" then
                p.q = p.q - q
                if p.q <= 0 then table.remove(lot.posts, 1) end
                Settle(key, lot, q, math.floor(p.u * q * (1 - ns.S.ahCut)))
            else
                table.remove(lot.posts, 1)
                lot.q = lot.q + p.q
                DB().stats.profit = DB().stats.profit - (p.d or 0)     -- the deposit is gone
                if kind == "expired" then lot.exp = lot.exp + 1; DB().stats.expired = DB().stats.expired + 1 end
                nextCheck[key] = nil
            end
            return
        end
    end
end

function ns.FlipForget(all)
    local lots, n = DB().lots, 0
    for key, lot in pairs(lots) do
        if all or time() - (lot.t or 0) > 31 * 86400 then
            -- that gold is still spent: it doesn't free room to invest more
            local dep = 0
            for _, p in ipairs(lot.posts) do dep = dep + (p.d or 0) end
            DB().out = (DB().out or 0) + lot.c + dep
            lots[key] = nil; n = n + 1
        end
    end
    Invalidate()
    return n
end

------------------------------------------------------------------------
-- the run: one step ready at a time, one press each
------------------------------------------------------------------------
local function Refresh() if ns.UI then ns.UI.Refresh() end; if ns.UpdateWheelPost then ns.UpdateWheelPost() end end
local function SetCur(c)
    cur = c; ns.flipCur = c; Refresh()
    -- 2.34.1: done with one? start checking the next right away instead of on the next half-second tick
    if not c and ns.flipRun then C_Timer.After(0.05, function() if not cur and ns.FlipStep then ns.FlipStep() end end) end
end
local function Skip(key, msg)
    if key then skipped[key] = true; Drop(key) end
    if msg then ns.Print(msg) end
    Invalidate(); SetCur(nil)
end
local function Label(d) return d.link or ns.ItemName(d.itemID, d.name) or "that item" end

function ns.StopFlip(msg)
    if cur and (cur.stage == "quote" or cur.stage == "confirm") then pcall(C_AuctionHouse.CancelCommoditiesPurchase) end
    local run = ns.flipRun
    ns.flipRun = nil
    if not (cur and cur.stage == "buying") then cur = nil; ns.flipCur = nil end   -- a purchase already sent is still counted
    if run then
        ns.Print(("%s %d bought for %s, %d posted."):format(msg or "Auto Flip stopped:", run.buys, ns.Money(run.spent), run.posts))
    end
    Invalidate(); Refresh()
end

local function OtherPurchase()
    return ns.buy or ns.recipeBuy or ns.recipeRun
end

local function Bought(c)
    if c.done then return end
    c.done = true
    AddLot(c.d, c.d.qty, c.price, c.ownBefore)
    ns.Print(("Bought %s x%d for %s. %s"):format(Label(c.d), c.d.qty, ns.Money(c.price),
        c.d.kind == "VENDOR" and "Sell it to a vendor." or ("Resell at about " .. ns.Money(c.d.target) .. ".")))
    local list = live[c.d.key]
    if c.d.kind == "GEAR" and list then
        for i, r in ipairs(list) do if r.auctionID == c.auctionID then table.remove(list, i); break end end
    else
        skipped[c.d.key] = true        -- that gap is closed until the next full scan
    end
    Drop(c.d.key)
    Invalidate()
    if cur == c then SetCur(nil) else Refresh() end
end

-- gear rows of this exact item. A row whose suffix can't be confirmed is never bought or priced from.
local function ExactRows(rows, d)
    local want = ns.ItemKeyFor(d.itemID, d.link)
    local plain = not ns.FlipSuffix(d.name)
    local out = {}
    for _, r in ipairs(rows or {}) do
        local n = r.link and LinkName(r.link)
        local same = n and n == d.name
        if not n then
            local sx = r.key and r.key.itemSuffix or 0
            same = plain or (sx ~= 0 and want and sx == want.itemSuffix)
        end
        if same and not bad[r.auctionID or 0] then
            r.trap = r.minBid and r.minBid > 0 and r.minBid < r.unit * R.fishing or nil
            out[#out + 1] = r
        end
    end
    return out
end

local function Look(c, itemID, itemKey, commodity, fn)
    c.stage, c.at = "looking", GetTime()
    SetCur(c)
    ns.QueueLookup(itemID, itemKey, commodity, function(rows)
        if cur ~= c then return end
        fn(rows)
    end, true, 100)
end

-- ask the AH itself which keys it lists this item under (when the one built from the link finds nothing)
local browse
local function Browse(d, cb)
    local b = { id = d.itemID, cb = cb, d = d }
    browse = b; ns.flipBrowsing = true
    local function Send(n)
        if browse ~= b then return end
        if n < 10 and C_AuctionHouse.IsThrottledMessageSystemReady and not C_AuctionHouse.IsThrottledMessageSystemReady() then
            return C_Timer.After(0.3, function() Send(n + 1) end)
        end
        local suffix = ns.FlipSuffix(d.name)
        local text = suffix and (d.name:match("^(.-) of the ") or d.name:match("^(.-) of ")) or d.name
        pcall(C_AuctionHouse.SendBrowseQuery, { searchString = text, sorts = { { sortOrder = 0, reverseSort = false } }, filters = {} })
    end
    Send(0)
    C_Timer.After(6, function() if browse == b then browse, ns.flipBrowsing = nil, nil; cb({}) end end)
end
local function Browsed()
    local b = browse
    if not b then return end
    browse, ns.flipBrowsing = nil, nil
    local want = ns.ItemKeyFor(b.d.itemID, b.d.link)
    local first, rest = {}, {}
    for _, r in ipairs(C_AuctionHouse.GetBrowseResults() or {}) do
        local k = r.itemKey
        if k and k.itemID == b.id then
            local info = C_AuctionHouse.GetItemKeyInfo and C_AuctionHouse.GetItemKeyInfo(k)
            if (info and info.itemName == b.d.name) or (want and (want.itemSuffix or 0) ~= 0 and k.itemSuffix == want.itemSuffix) then first[#first + 1] = k
            else rest[#rest + 1] = k end
        end
    end
    for _, k in ipairs(rest) do first[#first + 1] = k end
    b.cb(first)
end

local function Ready(c) c.stage, c.at = "ready", GetTime(); SetCur(c) end

local function CheckBuy(d)
    local c = { kind = "BUY", d = d, key = d.key }
    if d.kind == "GEAR" then
        local function Got(rows)
            local exact = ExactRows(rows, d)
            live[d.key] = exact
            local free, perItem = ns.FlipBudget()
            local pick = ns.FlipPickGear(exact, d.est, d.o)
            if not pick or pick.cost > free or pick.cost > perItem or not pick.entry.auctionID then
                return Skip(d.key)         -- gone, or no longer cheap enough
            end
            d.cost, d.target, d.profit = pick.cost, pick.target, pick.profit
            c.price, c.auctionID = pick.entry.buyout or pick.cost, pick.entry.auctionID
            Ready(c)
        end
        Look(c, d.itemID, ns.ItemKeyFor(d.itemID, d.link), false, function(rows)
            if rows and ExactRows(rows, d)[1] then return Got(rows) end
            Browse(d, function(keys)
                if cur ~= c then return end
                local n = 0
                local function Next()
                    n = n + 1
                    local k = n <= 5 and keys[n]
                    -- last try: some clients list every suffix under the plain item
                    if not k then return Look(c, d.itemID, nil, false, Got) end
                    Look(c, d.itemID, k, false, function(more)
                        if more and ExactRows(more, d)[1] then return Got(more) end
                        Next()
                    end)
                end
                Next()
            end)
        end)
        return
    end
    Look(c, d.itemID, nil, true, function(rows)
        local entries = {}
        for _, r in ipairs(rows or {}) do if not r.own then entries[#entries + 1] = { r.unit, r.qty } end end
        live[d.key] = entries
        local free, perItem = ns.FlipBudget()
        if d.kind == "VENDOR" then
            local qty, cost = 0, 0
            local room = math.min(free, perItem - select(2, Held(d.key)))
            for _, e in ipairs(entries) do
                local take = e[1] < d.target and math.min(e[2], math.floor((room - cost) / e[1])) or 0
                if take <= 0 then break end
                qty, cost = qty + take, cost + take * e[1]
            end
            d.qty, d.cost, d.profit = qty, cost, d.target * qty - cost
        else
            local o = MatLimits(d.itemID, free, perItem)
            local g = o and ns.FlipGap(entries, o)
            if not g then return Skip(d.key) end
            d.qty, d.cost, d.target, d.profit = g.qty, g.cost, g.target, g.profit
        end
        if d.qty <= 0 or d.profit < (ns.S.flipMinProfit or 300) then return Skip(d.key) end
        c.price, c.commodity = d.cost, true
        Ready(c)
    end)
end

local WAIT = 180
local function CheckSell(key, lot)
    local have, locs = FlipHave(lot)
    local qty = math.min(have, lot.q)
    if qty <= 0 then return false end
    if ns.KeepSupply and ns.KeepSupply(lot.id) then return false end
    local c = { kind = "SELL", key = key, lot = lot, d = { itemID = lot.id, link = lot.link, name = lot.name } }
    nextCheck[key] = GetTime() + WAIT
    local itemKey
    if lot.gear then
        local ok, k = pcall(C_AuctionHouse.GetItemKeyFromItem, locs[1])
        itemKey = ok and k or nil
    end
    Look(c, lot.id, itemKey, not lot.gear, function(rows)
        if rows == nil then return SetCur(nil) end      -- no answer: try again later, never guess a price
        if lot.gear then rows = ExactRows(rows, c.d) end
        local price, ignored = ns.FlipSellPrice(lot, rows)
        local floor = ns.FlipFloor(lot)
        lot.low, lot.hold = price, nil
        if price < floor then
            if price * (1 - ns.S.ahCut) <= (lot.vend or 0) then lot.vendor = true
            else lot.hold = floor end
            return SetCur(nil)
        end
        -- 2.34.0: materials go up all at once (everything held), not in batches of 20.
        -- If the deposit for all of them is more than you have room for, it posts the most that fits.
        local n = lot.gear and 1 or qty
        local d = ns.S.flipHours or 1
        local ok, dep
        local function Deposit(k)
            if lot.gear then ok, dep = pcall(C_AuctionHouse.CalculateItemDeposit, locs[1], d, 1)
            else ok, dep = pcall(C_AuctionHouse.CalculateCommodityDeposit, lot.id, d, k) end
            dep = ok and dep or ns.S.fallbackDeposit
            return DepositFits(dep)
        end
        local fits = Deposit(n)
        while not fits and not lot.gear and n > 1 do n = math.floor(n / 2); fits = Deposit(n) end
        if not fits then lot.broke = true; return SetCur(nil) end
        lot.broke = nil
        c.it = { itemID = lot.id, link = lot.link, qty = n, locs = locs, isCommodity = not lot.gear, vendor = lot.vend or 0, flipKey = key,
            result = { postUnit = price, duration = d, deposit = dep, vendorTotal = (lot.vend or 0) * n,
                netIfSold = math.floor(price * n * (1 - ns.S.ahCut)) } }
        c.price, c.ignored, c.qty = price, ignored, n
        Ready(c)
    end)
    return true
end

-- the next thing to get ready: sell what you hold first, then buy
local function Step()
    local run = ns.flipRun
    if not run or not ns.ahOpen then return end
    if cur then
        local age = GetTime() - (cur.at or 0)
        if cur.stage == "looking" and age > 20 then Skip(cur.kind == "BUY" and cur.key)
        elseif cur.stage == "ready" and age > R.readyFor then SetCur(nil)          -- prices move: check again
        elseif cur.stage == "quote" and age > 6 then
            pcall(C_AuctionHouse.CancelCommoditiesPurchase); Skip(cur.key, "No price came back for " .. Label(cur.d) .. " - skipped.")
        elseif cur.stage == "confirm" and age > R.quoteFor then
            pcall(C_AuctionHouse.CancelCommoditiesPurchase); SetCur(nil)
        end
        return
    end
    -- 2.36.0: no longer waits for the bag research to finish (30-60 s on opening the AH):
    -- Auto Flip's own price checks go to the front of the line anyway
    if OtherPurchase() then return end
    if ns.PostsInFlight and ns.PostsInFlight() > 0 then return end
    for key, lot in pairs(DB().lots) do
        if lot.q > 0 and not lot.vendor and (nextCheck[key] or 0) <= GetTime() then
            if CheckSell(key, lot) then run.idle = false; return end
            nextCheck[key] = GetTime() + 5
        end
    end
    local d = ns.FlipPlan()[1]
    if d then run.idle = false; return CheckBuy(d) end
    if Loading() then return end
    if not run.idle then
        run.idle = true
        ns.Print(ns.rawScan and "Auto Flip: nothing else worth buying or posting right now. It looks again after the next full scan. /dw flip why shows what it turned down."
            or "Auto Flip needs a full AH scan first.")
        Refresh()
    end
    if not ns.scanBusy() and ns.FullScanCooldownLeft() == 0 then ns.StartFullScan() end
end
ns.FlipStep = Step

-- fresh prices: forget what was checked against the old ones
function ns.FlipScanned()
    wipe(live); wipe(skipped); Reset(); infoTries = 0
    for _, lot in pairs(DB().lots) do lot.vendor = lot.toVendor end
    if ns.flipRun then ns.flipRun.idle = false end
end

function ns.StartFlip()
    if not ns.ahOpen then ns.Print("Open the Auction House first."); return end
    if ns.flipRun then return end
    if select(2, ns.FlipPot()) <= 0 then
        ns.Print("How much may Auto Flip use? Type it in the Invest box on the Flip tab (10 = 10g) and press Enter, or /dw flip invest 10g.")
        ns.UI.Show(); ns.UI.SetTab("FLIP")
        return
    end
    if OtherPurchase() then ns.Print("Finish or cancel the purchase you've started first."); return end
    wipe(skipped); wipe(nextCheck); Reset()
    ns.FlipForget(false)
    ns.flipRun = { spent = 0, buys = 0, posts = 0, idle = false }
    local _, perItem = ns.FlipBudget()
    ns.Print(("Auto Flip is on: it uses at most %s, and %s in one item. Each click%s does the next buy or post; Stop ends it."):format(
        ns.Money((ns.FlipPot())), ns.Money(perItem), ns.S.wheelPost and ", key press or mouse-wheel notch" or " or key press"))
    Step(); Refresh()
end

local lastPress, lastNag = 0, 0
local function Nag(msg) if GetTime() - lastNag > 3 then lastNag = GetTime(); ns.Print(msg) end end

local function Confirmed(c)     -- your gold dropped by the price
    return c.before and GetMoney() <= c.before - math.floor(c.price * 0.9)
end

-- One press = at most one purchase or one post. Only ever called from your click, key or wheel.
-- 2.36.0: Quick Post. Posts what you bought at the price set when you bought it (lot.target), without
-- checking the Auction House again. One click = one post (the game wants a click per post).
local function QuickLot()
    local keys = {}
    for key, lot in pairs(DB().lots) do
        if lot.q > 0 and not lot.vendor and (lot.target or 0) > 0 then keys[#keys + 1] = key end
    end
    table.sort(keys)
    for _, key in ipairs(keys) do
        local lot = DB().lots[key]
        local have, locs = FlipHave(lot)
        if have > 0 and locs[1] and not (ns.KeepSupply and ns.KeepSupply(lot.id)) then return key, lot, math.min(have, lot.q), locs end
    end
end
function ns.FlipQuickCount()
    local n = 0
    for _, lot in pairs(DB().lots) do
        if lot.q > 0 and not lot.vendor and (lot.target or 0) > 0 and FlipHave(lot) > 0 then n = n + 1 end
    end
    return n
end

function ns.FlipQuickPost()
    if not ns.ahOpen then return end
    if GetTime() - lastPress < 0.35 then return end
    lastPress = GetTime()
    if OtherPurchase() then return Nag("Finish or cancel the other purchase first.") end
    if ns.PostsInFlight and ns.PostsInFlight() > 0 then return Nag("Still posting the last one - click again in a moment.") end
    if C_AuctionHouse.IsThrottledMessageSystemReady and not C_AuctionHouse.IsThrottledMessageSystemReady() then
        return Nag("The Auction House is still busy - try again in a moment.")
    end
    local key, lot, qty, locs = QuickLot()
    if not key then return Nag("Nothing you bought with Auto Flip is in your bags to post (check your mail).") end
    local price = lot.target
    local n = lot.gear and 1 or qty
    local d = ns.S.flipHours or 1
    local dep
    local function Deposit(k)
        local ok, v
        if lot.gear then ok, v = pcall(C_AuctionHouse.CalculateItemDeposit, locs[1], d, 1)
        else ok, v = pcall(C_AuctionHouse.CalculateCommodityDeposit, lot.id, d, k) end
        dep = ok and v or ns.S.fallbackDeposit
        return DepositFits(dep)
    end
    local fits = Deposit(n)
    while not fits and not lot.gear and n > 1 do n = math.floor(n / 2); fits = Deposit(n) end
    if not fits then return Nag("The deposit for " .. (lot.name or "that") .. " is more than Auto Flip may still use.") end
    if cur and cur.key == key then SetCur(nil) end          -- it was checking this one: no need now
    nextCheck[key] = GetTime() + 5
    ns.Print(("Quick Post: %dx %s at %s each (the price set when you bought it)."):format(n, lot.link or lot.name or "?", ns.Money(price)))
    ns.Post({ itemID = lot.id, link = lot.link, qty = n, locs = locs, isCommodity = not lot.gear, vendor = lot.vend or 0, flipKey = key,
        result = { postUnit = price, duration = d, deposit = dep, vendorTotal = (lot.vend or 0) * n,
            netIfSold = math.floor(price * n * (1 - ns.S.ahCut)) } })
    Refresh()
end

function ns.FlipNext()
    if not ns.flipRun then return ns.StartFlip() end
    if GetTime() - lastPress < 0.35 then return end
    lastPress = GetTime()
    local c = cur
    if not c then return Step() end
    if c.stage ~= "ready" and c.stage ~= "confirm" then return end
    if OtherPurchase() then return Nag("Finish or cancel the other purchase first.") end
    if C_AuctionHouse.IsThrottledMessageSystemReady and not C_AuctionHouse.IsThrottledMessageSystemReady() then
        return Nag("The Auction House is still busy - try again in a moment.")
    end
    if c.kind == "SELL" then
        nextCheck[c.key] = GetTime() + 5
        SetCur(nil)
        return ns.Post(c.it)
    end
    -- the last word on your limit, with the exact price about to be paid
    if c.price > (ns.FlipBudget()) then
        if c.stage == "confirm" then pcall(C_AuctionHouse.CancelCommoditiesPurchase) end
        return Skip(c.key, Label(c.d) .. " costs more than Auto Flip may still use - skipped.")
    end
    if c.commodity and c.stage == "ready" then
        c.stage, c.at = "quote", GetTime()
        C_AuctionHouse.StartCommoditiesPurchase(c.d.itemID, c.d.qty)
        return Refresh()
    end
    c.stage, c.at, c.before = "buying", GetTime(), GetMoney()
    c.ownBefore = InBags({ id = c.d.itemID, gear = c.d.kind == "GEAR" or nil, name = c.d.name })
    if c.commodity then C_AuctionHouse.ConfirmCommoditiesPurchase(c.d.itemID, c.d.qty)
    else C_AuctionHouse.PlaceBid(c.auctionID, c.price) end
    C_Timer.After(5, function()
        if c.done or c.stage ~= "buying" then return end
        if Confirmed(c) then return Bought(c) end
        -- never tried twice: a listing that can't be bought is ignored from now on, as a buy and as a price
        if c.auctionID then bad[c.auctionID] = true end
        c.unsure = true
        if cur == c then Skip(c.key, Label(c.d) .. " didn't go through. That listing is ignored for this session.") end
    end)
    Refresh()
end

function ns.FlipButtonText()
    local c = cur
    if not ns.flipRun then return "Start Auto Flip" end
    if not c then return ns.flipRun.idle and "Nothing to do yet" or Loading() and "Loading items..." or "Looking..." end
    if c.stage == "looking" then return "Checking price..." end
    if c.stage == "quote" then return "Getting price..." end
    if c.stage == "buying" then return "Buying..." end
    if c.kind == "SELL" then return ("Post %d at %s"):format(c.qty, ns.Money(c.price)) end
    return ("%s %d: %s"):format(c.stage == "confirm" and "Confirm" or "Buy", c.d.qty, ns.Money(c.price))
end

------------------------------------------------------------------------
-- the tab
------------------------------------------------------------------------
local ACT = {
    BUY = "|cff8fe08fBuy|r", SELL = "|cfff0c45cPost|r", LISTED = "|cff8080ffListed|r", MAIL = "|cff40c0ffIn mail|r",
    HOLD = "|cffffd100Hold|r", VENDOR = "|cffff8040Vendor it|r",
}
function ns.FlipRows()
    if listCache and GetTime() - listAt < 0.5 then return listCache end
    local out = {}
    for key, lot in pairs(DB().lots) do
        local listed = lot.n - lot.q
        local base = { key = key, itemID = lot.id, link = lot.link, name = lot.name, lot = lot, target = lot.target, price = lot.c / math.max(1, lot.n) }
        if lot.q > 0 then
            local have = math.min(FlipHave(lot), lot.q)
            local r = CopyTable(base)
            r.qty = lot.q
            r.act = lot.vendor and "VENDOR" or have == 0 and "MAIL" or (lot.hold or lot.broke) and "HOLD" or "SELL"
            r.target = lot.vendor and lot.vend or lot.low or lot.target
            r.why = lot.vendor and "Worth more at a vendor than on the AH." or have == 0 and "Collect it from your mailbox (or it's in your bank)."
                or lot.broke and "Its deposit would go over what you invested. It waits until something sells."
                or lot.hold and ("Others sell it for %s. Posting waits for %s, so you don't sell at a loss."):format(ns.Money(lot.low), ns.Money(lot.hold))
                or "Ready to post."
            r.profit = (r.target * (lot.vendor and 1 or 1 - ns.S.ahCut) - r.price) * r.qty
            out[#out + 1] = r
        end
        if listed > 0 then
            local r = CopyTable(base)
            r.qty, r.act = listed, "LISTED"
            r.target = lot.posts[#lot.posts] and lot.posts[#lot.posts].u or lot.target
            r.why = "On the AH now."
            r.profit = (r.target * (1 - ns.S.ahCut) - r.price) * listed
            out[#out + 1] = r
        end
    end
    local rank = { SELL = 1, VENDOR = 2, MAIL = 3, BUY = 4, HOLD = 5, LISTED = 6 }
    table.sort(out, function(a, b)
        if a.act ~= b.act then return rank[a.act] < rank[b.act] end
        return a.key < b.key
    end)
    local at = #out + 1
    for i, r in ipairs(out) do if rank[r.act] > 4 then at = i; break end end
    for i, d in ipairs(ns.FlipPlan()) do
        if i > 100 then break end
        table.insert(out, at, { key = d.key, itemID = d.itemID, link = d.link, name = d.name, icon = d.icon, qty = d.qty,
            price = d.cost / d.qty, target = d.target, profit = d.profit, why = d.why, act = "BUY" })
        at = at + 1
    end
    listCache, listAt = out, GetTime()
    return out
end

-- US Eastern hour (most buyers are on from 8 PM to 2 AM)
local function PrimeTime()
    local utc = date("!*t", GetServerTime and GetServerTime() or time())
    local h = (utc.hour - ((utc.month > 3 and utc.month < 11) and 4 or 5)) % 24
    return h >= 20 or h < 2
end

ns.UI_RegisterLater = ns.UI_RegisterLater or {}
table.insert(ns.UI_RegisterLater, function(UI)
    UI.RegisterTab("FLIP", {
        cols = {
            { title = "Item",     w = 215, j = "LEFT" },
            { title = "Do",       w = 65,  j = "CENTER" },
            { title = "Qty",      w = 40,  j = "RIGHT" },
            { title = "Price ea", w = 90,  j = "RIGHT" },
            { title = "Sell at",  w = 90,  j = "RIGHT" },
            { title = "Profit",   w = 90,  j = "RIGHT" },
        },
        list = function() return ns.FlipRows() end,
        fill = function(row, r, c, ItemLabel)
            c[1]:SetText(ItemLabel(r.link, r.name, r.itemID))
            c[2]:SetText(ACT[r.act] or "")
            c[3]:SetText(r.qty)
            c[4]:SetText(ns.Money(r.price))
            c[5]:SetText(ns.Money(r.target))
            c[6]:SetText(ns.Money(r.profit))
            row.sel:SetShown(cur ~= nil and cur.key == r.key and (r.act == "BUY" or r.act == "SELL"))
        end,
        tooltip = function(r)
            GameTooltip:AddLine(" ")
            GameTooltip:AddLine(r.why, 1, 0.82, 0, true)
            GameTooltip:AddDoubleLine(r.act == "BUY" and "Costs (each)" or "You paid (each)", ns.Money(r.price), 1, 1, 1)
            GameTooltip:AddDoubleLine("Sell at (each)", ns.Money(r.target), 1, 1, 1)
            GameTooltip:AddDoubleLine("Profit if it sells", ns.Money(r.profit), 1, 1, 1)
            if r.lot and not r.lot.vendor then GameTooltip:AddDoubleLine("Never posted below", ns.Money(ns.FlipFloor(r.lot)), 1, 1, 1) end
            if r.lot and r.lot.exp > 0 then GameTooltip:AddDoubleLine("Expired so far", tostring(r.lot.exp), 1, 1, 1, 1, 1, 1) end
            GameTooltip:AddLine("Click to see its listings.", 0.6, 0.6, 0.6)
        end,
        onClick = function(r) if ns.OpenItemPage then ns.OpenItemPage({ itemID = r.itemID, link = r.link, note = r.why }) end end,
        stats = function()
            local s, worth = DB().stats, ns.FlipWorth()
            local pot, invest = ns.FlipPot()
            local held, dep = Used()
            local function Short(c) return ns.Money(c >= 100 and math.floor(c / 100) * 100 or c) end
            return { { "STAGE", ("%d of 3"):format(ns.FlipStage(pot)), "blue" },
                { "INVESTED", invest > 0 and ns.Money(invest) or "not set", "gold" },
                { "IN USE", ("%s of %s"):format(Short(held + dep), Short(pot)) },
                { "GOAL", ("%d / %dg"):format(math.floor(worth / GOLD), math.floor((ns.S.flipGoal or 0) / GOLD)) },
                { "PROFIT", ns.Money(s.profit), s.profit >= 0 and "green" or nil } }
        end,
        summary = function()
            local text
            if select(2, ns.FlipPot()) <= 0 then return "", "Type how much gold Auto Flip may use in the Invest box (10 = 10g) and press Enter."
            elseif not ns.rawScan then text = "Run a full AH scan to find flips."
            elseif cur and cur.kind == "BUY" then text = cur.d.why
            elseif cur and cur.kind == "SELL" and (cur.ignored or 0) > 0 then text = ("Ignoring %d cheap bait unit%s."):format(cur.ignored, cur.ignored == 1 and "" or "s")
            elseif ns.flipRun and ns.flipRun.idle then text = "All caught up. /dw flip why shows what it turned down."
            elseif Loading() then text = "Waiting for the game to send item names. More flips may appear."
            else text = "Each click buys or posts one thing." end
            if cur then return "", text end      -- one line: what the waiting step is about
            local free, perItem = ns.FlipBudget()
            local left = ns.FullScanCooldownLeft()
            text = ("%s   |   can spend %s now, %s per item   |   %s%s"):format(text, ns.Money(free), ns.Money(perItem),
                left > 0 and ("next scan %d:%02d"):format(left / 60, left % 60) or "scan ready", PrimeTime() and "   |   busiest hours now" or "")
            return "", text
        end,
        onShow = function() Invalidate() end,
        buttons = {
            { text = "Start Auto Flip", width = 190, kind = "primary", onClick = function() ns.FlipNext() end,
              label = function() return ns.FlipButtonText() end,
              enabled = function() return ns.ahOpen and (not ns.flipRun or (cur and (cur.stage == "ready" or cur.stage == "confirm"))) and true or false end,
              tooltip = function()
                  GameTooltip:SetText("Auto Flip")
                  GameTooltip:AddLine("Finds flips, checks each one live, then waits for you. Each click, key press or mouse-wheel notch makes one purchase or one post; materials take a second press to confirm.", 1, 1, 1, true)
                  if cur and cur.d then
                      GameTooltip:AddLine(" ")
                      GameTooltip:AddDoubleLine(Label(cur.d), cur.price and ns.Money(cur.price) or "", 1, 1, 1, 1, 1, 1)
                      if cur.d.why then GameTooltip:AddLine(cur.d.why, 1, 0.82, 0, true) end
                  end
              end },
            { text = "Quick Post", width = 96, onClick = function() ns.FlipQuickPost() end,
              label = function() local n = ns.FlipQuickCount(); return n > 0 and ("Quick Post (" .. n .. ")") or "Quick Post" end,
              enabled = function() return ns.ahOpen and ns.FlipQuickCount() > 0 or false end,
              tooltip = function()
                  GameTooltip:SetText("Quick Post")
                  GameTooltip:AddLine("Posts what you bought at the price set when you bought it - no new price check. One click per post. Works with or without Auto Flip running.", 1, 1, 1, true)
              end },
            { text = "Stop", width = 56, onClick = function() ns.StopFlip() end, enabled = function() return ns.flipRun ~= nil end },
            { text = "Full Scan", width = 84, onClick = function() ns.StartFullScan() end,
              enabled = function() return ns.ahOpen and ns.FullScanCooldownLeft() == 0 or false end },
        },
        build = function(frame, after)
            local label = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
            label:SetText("Invest")
            label:SetTextColor(unpack(ns.Skin.C.muted))
            label:SetPoint("LEFT", after, "RIGHT", 10, 0)
            local box = CreateFrame("EditBox", nil, frame, "BackdropTemplate")
            ns.Skin.Card(box)
            box:SetSize(62, 24)
            box:SetPoint("LEFT", label, "RIGHT", 6, 0)
            box:SetAutoFocus(false)
            box:SetFontObject("GameFontHighlightSmall")
            box:SetTextInsets(6, 6, 0, 0)
            local function Show()
                local c = DB().invest or 0
                local g, s = math.floor(c / GOLD), math.floor(c % GOLD / 100)
                box:SetText(c <= 0 and "" or (g > 0 and g .. "g" or "") .. ((s > 0 or g == 0) and s .. "s" or ""))
            end
            box:SetScript("OnEnterPressed", function(self) ns.FlipCommand("invest " .. (self:GetText() or "")); self:ClearFocus(); Show() end)
            box:SetScript("OnEscapePressed", function(self) self:ClearFocus(); Show() end)
            box:SetScript("OnEditFocusLost", Show)
            box:SetScript("OnShow", Show)
            Show()
            ns.Skin.Tip(box, "How much to invest", "The most of your own gold Auto Flip may use. Type gold (10, 10g, 2g50s) and press Enter. Profits are put back in while your bags hold at least this much; losses are never topped up from your other gold. Typing an amount again starts the count fresh.")
            return { label, box }
        end,
    })
end)

------------------------------------------------------------------------
-- /dw flip ...
------------------------------------------------------------------------
local function Gold(t)
    t = (t or ""):gsub("%s", "")
    return t:match("^%d+$") and tonumber(t) * GOLD or ns.ParseMoney(t)
end
function ns.FlipCommand(rest)
    local cmd, arg = (rest or ""):lower():match("^(%S*)%s*(.-)$")
    local S = ns.S
    if cmd == "" then ns.UI.Show(); ns.UI.SetTab("FLIP")
    elseif cmd == "start" then ns.StartFlip()
    elseif cmd == "why" then for _, l in ipairs(ns.FlipWhy()) do ns.Print(l) end
    elseif cmd == "stop" then ns.StopFlip()
    elseif cmd == "next" then ns.FlipNext()
    elseif cmd == "invest" then
        if arg == "" and ns.FlipPot then
            local pot, invest = ns.FlipPot()
            return ns.Print(invest > 0 and ("Auto Flip: you invested %s; with profits and losses it may use %s."):format(ns.Money(invest), ns.Money(pot))
                or "Auto Flip: no amount set yet. /dw flip invest 10g")
        end
        local v = (arg == "none" or arg == "off") and 0 or Gold(arg)
        if not v then return ns.Print("Type gold like 10, 10g or 2g50s.") end
        ns.FlipInvest(v)
        if v <= 0 and ns.flipRun then ns.StopFlip() end
        ns.Print(v > 0 and ("Auto Flip may use %s of your gold, never more. Profits are put back in while your bags hold at least that much."):format(ns.Money(v))
            or "Auto Flip: no gold to invest. It won't start until you set an amount.")
    elseif cmd == "hours" then
        local d = ({ ["2"] = 1, ["8"] = 2 })[arg]
        if not d then return ns.Print("Auto Flip posts for 2 or 8 hours: /dw flip hours 2, or 8 for overnight.") end
        S.flipHours = d
        ns.Print("Auto Flip posts for " .. ns.DURATION_LABEL[d])
    elseif cmd == "minprofit" and ns.ParseMoney(arg) then
        S.flipMinProfit = ns.ParseMoney(arg); ns.Print("Auto Flip: smallest profit worth a click " .. ns.Money(S.flipMinProfit))
    elseif cmd == "goal" and Gold(arg) then
        S.flipGoal = Gold(arg); ns.Print("Auto Flip goal: " .. ns.Money(S.flipGoal))
    elseif cmd == "forget" then
        local n = ns.FlipForget(true)
        ns.Print(("Auto Flip forgot %d item%s. Post All and auto-vendor treat them as usual again."):format(n, n == 1 and "" or "s"))
    else
        ns.Print("/dw flip start | stop | next | why | invest 10g | hours 2 or 8 | minprofit 3s | goal 1000g | forget")
    end
    Reset(); ns.UI.Refresh()
end

------------------------------------------------------------------------
-- events
------------------------------------------------------------------------
local ticker, merchantHad
local ev = CreateFrame("Frame")
for _, e in ipairs({ "AUCTION_HOUSE_SHOW", "AUCTION_HOUSE_CLOSED", "COMMODITY_PRICE_UPDATED", "COMMODITY_PRICE_UNAVAILABLE",
    "COMMODITY_PURCHASE_SUCCEEDED", "COMMODITY_PURCHASE_FAILED", "AUCTION_HOUSE_BROWSE_RESULTS_UPDATED", "AUCTION_HOUSE_PURCHASE_COMPLETED", "AUCTION_HOUSE_SHOW_ERROR",
    "PLAYER_MONEY", "MERCHANT_SHOW", "MERCHANT_CLOSED", "BAG_UPDATE_DELAYED" }) do
    pcall(ev.RegisterEvent, ev, e)
end
local lastGear    -- the last gear purchase, in case the AH confirms it late
ev:SetScript("OnEvent", function(_, event, a1, a2)
    local c = cur
    if event == "AUCTION_HOUSE_SHOW" then
        if ticker then ticker:Cancel() end
        ticker = C_Timer.NewTicker(0.5, Step)
    elseif event == "AUCTION_HOUSE_BROWSE_RESULTS_UPDATED" then Browsed()
    elseif event == "AUCTION_HOUSE_CLOSED" then
        browse, ns.flipBrowsing = nil, nil
        if ticker then ticker:Cancel(); ticker = nil end
        if ns.flipRun then ns.StopFlip("Auto Flip stopped (the Auction House closed):") end
        wipe(live)
    elseif event == "COMMODITY_PRICE_UPDATED" then
        if c and c.commodity and c.stage == "quote" then
            local total = a2 or a1
            if total > c.d.cost * 1.02 then
                pcall(C_AuctionHouse.CancelCommoditiesPurchase)
                return Skip(c.key, ("%s went up to %s before you could buy it - skipped."):format(Label(c.d), ns.Money(total)))
            end
            c.price, c.stage, c.at = total, "confirm", GetTime()
            Refresh()
        end
    elseif event == "COMMODITY_PRICE_UNAVAILABLE" or event == "COMMODITY_PURCHASE_FAILED" then
        if c and c.commodity and (c.stage == "quote" or c.stage == "buying") then
            c.done = true
            Skip(c.key, Label(c.d) .. " was bought by someone else first - skipped.")
        end
    elseif event == "COMMODITY_PURCHASE_SUCCEEDED" then
        if c and c.commodity and c.stage == "buying" then Bought(c) end
    elseif event == "AUCTION_HOUSE_PURCHASE_COMPLETED" then
        if c and c.auctionID and c.stage == "buying" and (not a1 or a1 == c.auctionID) then Bought(c)
        elseif lastGear and lastGear.unsure and a1 == lastGear.auctionID then Bought(lastGear) end
    elseif event == "PLAYER_MONEY" then
        if c and c.stage == "buying" and not c.commodity and Confirmed(c) then Bought(c) end
        listCache = nil       -- 2.33.1: no replan here; the price and your limit are checked again before every buy
    elseif event == "AUCTION_HOUSE_SHOW_ERROR" then
        if c and c.auctionID and c.stage == "buying" then
            c.done = true
            bad[c.auctionID] = true
            for i, r in ipairs(live[c.key] or {}) do if r.auctionID == c.auctionID then table.remove(live[c.key], i); break end end
            Skip(nil, Label(c.d) .. " couldn't be bought. That listing is ignored for this session.")
        end
    elseif event == "MERCHANT_SHOW" then
        if not ns.db then return end
        merchantHad = {}
        local list = {}
        for key, lot in pairs(DB().lots) do
            local n = FlipHave(lot)
            merchantHad[key] = n
            if lot.vendor and n > 0 then list[#list + 1] = lot.link or lot.name or "item" end
        end
        if #list > 0 then ns.Print("Auto Flip - sell these here: " .. table.concat(list, ", ")) end
    elseif event == "MERCHANT_CLOSED" then
        if not merchantHad then return end
        local had = merchantHad; merchantHad = nil
        for key, n in pairs(had) do
            local lot = DB().lots[key]
            -- only what's now missing from the flips: your own extra units of the same item go first
            local gone = lot and math.min(lot.q, n) - math.min(lot.q, (FlipHave(lot))) or 0
            if gone > 0 then lot.q = lot.q - gone; Settle(key, lot, gone, (lot.vend or 0) * gone) end
        end
    elseif event == "BAG_UPDATE_DELAYED" then
        if ns.flipRun then for key, t in pairs(nextCheck) do if t - GetTime() <= 5 then nextCheck[key] = nil end end end
    end
    if cur and cur.auctionID then lastGear = cur end
end)
