-- TwizAH 2.7.0: prices you can trust.
--
-- The AH is full of noise that fools simple "cheapest" and "median" maths:
--   * bait: one or two units listed far under the real price, so undercut bots (and TwizAH) follow
--     them down. They're worth buying, but they are not "the price".
--   * walls: one seller lists a pile at a silly high price to drag the median up, so normal
--     listings look like bargains and get flipped into a price nobody pays.
--   * grays: people post vendor trash at random prices; it almost never sells on the AH.
--   * gear: "of the Monkey" and "of the Whale" share one item ID, so their prices look like gaps.
--
-- So every price TwizAH uses now comes from here:
--   low    - the cheapest real price: bait (a few units at under half the next price) is skipped
--   value  - market value: the average of the cheapest ~30% of real supply, stopping at a price jump.
--            A wall above that can't move it.
--   ref    - seller median: each seller's cheapest price counts once, so one seller can't fake it.
--            Deals compare against the lower of value-based and seller-based prices.
--   sellers - how many different sellers list it
local ADDON, ns = ...

local BAIT_RATIO = 0.5     -- a listing under half the next price...
local BAIT_SHARE = 0.05    -- ...that's at most 5% of everything listed is bait
local BAND_SHARE = 0.30    -- market value looks at the cheapest 30% of real supply
local BAND_JUMP  = 1.5     -- and stops where the price jumps by half

------------------------------------------------------------------------
-- what kind of item
------------------------------------------------------------------------
local qualityCache = {}    -- filled from full scans too, so it works before item info loads
local classCache = {}

function ns.NoteQuality(itemID, q)
    if itemID and type(q) == "number" and q >= 0 then qualityCache[itemID] = q end
end

function ns.ItemQuality(itemID)
    local q = qualityCache[itemID]
    if q then return q end
    if C_Item.GetItemQualityByID then q = C_Item.GetItemQualityByID(itemID) end
    if not q then q = select(3, C_Item.GetItemInfo(itemID)) end
    if q then qualityCache[itemID] = q end
    return q
end

-- vendor trash (gray)
function ns.IsJunk(itemID)
    return ns.ItemQuality(itemID) == 0
end

-- weapons and armor: one item ID covers different suffixes and item levels
function ns.IsVariantGear(itemID)
    local c = classCache[itemID]
    if c == nil then
        local _, _, _, _, _, classID = C_Item.GetItemInfoInstant(itemID)
        c = (classID == 2 or classID == 4) or false
        if classID then classCache[itemID] = c end
    end
    return c
end

-- items whose AH price is a fair guide for flips, dips and movers
function ns.Tradeable(itemID)
    return not ns.IsJunk(itemID) and not ns.IsVariantGear(itemID)
end

------------------------------------------------------------------------
-- bait
------------------------------------------------------------------------
-- rows: { {unit, qty, own}, ... } cheapest first (unit = rows[i][1] or rows[i].unit)
local function U(r) return r[1] or r.unit end
local function Q(r) return r[2] or r.qty or 1 end
local function O(r) return r.own end

-- index of the first real listing, and the bait skipped before it
function ns.SkipBait(rows, total, ref)
    if not rows[1] then return 1, 0, nil end
    if not total then total = 0; for _, r in ipairs(rows) do total = total + Q(r) end end
    local allow = math.max(1, total * BAIT_SHARE)
    local i, skipped, baitUnit = 1, 0, nil
    while rows[i + 1] do
        local r = rows[i]
        local u, nextU = U(r), U(rows[i + 1])
        local cheapVsNext = u < nextU * BAIT_RATIO
        local cheapVsRef = ref and ref > 0 and u < ref * BAIT_RATIO
        if not O(r) and (cheapVsNext or cheapVsRef) and skipped + Q(r) <= allow then
            skipped = skipped + Q(r); baitUnit = baitUnit or u
            i = i + 1
        else
            break
        end
    end
    -- the last listing left can still be bait against a known price (e.g. one unit at 1c, nothing else)
    if not rows[i + 1] and i == 1 and ref and ref > 0 and U(rows[1]) < ref * BAIT_RATIO * 0.5 and Q(rows[1]) <= allow then
        return 2, Q(rows[1]), U(rows[1])
    end
    return i, skipped, baitUnit
end

-- the cheapest real price among search rows (other sellers only); also says what bait was skipped
-- ref: a price we already trust (market value / history), or nil
function ns.RealLow(rows, ref)
    local others = {}
    for _, r in ipairs(rows) do if not O(r) then others[#others + 1] = r end end
    if not others[1] then return nil end
    local i, skipped, baitUnit = ns.SkipBait(others, nil, ref)
    local r = others[i]
    return r and U(r) or nil, skipped, baitUnit
end

------------------------------------------------------------------------
-- market value of one item from a full scan
------------------------------------------------------------------------
-- entries: { {unit, count, owner, band}, ... } sorted cheapest first
-- returns { low, value, ref, sellers, q, n, bait, raw }
function ns.MarketFromEntries(entries, isMe)
    local total = 0
    for _, e in ipairs(entries) do total = total + e[2] end
    local first, baitQty = ns.SkipBait(entries, total, nil)
    if not entries[first] then first = 1; baitQty = 0 end
    local low = entries[first][1]

    -- value: cheapest BAND_SHARE of the real supply, until the price jumps
    local realTotal = total - baitQty
    local want = math.max(1, math.ceil(realTotal * BAND_SHARE))
    local qty, sum, prev = 0, 0, nil
    for i = first, #entries do
        local e = entries[i]
        if qty > 0 and (qty >= want or e[1] > prev * BAND_JUMP) then break end
        local take = math.min(e[2], want - qty)
        if take <= 0 then take = e[2] end
        qty = qty + take; sum = sum + e[1] * take; prev = e[1]
    end
    local value = math.floor(sum / math.max(1, qty) + 0.5)

    -- sellers: each one's cheapest real price, once
    local seen, prices, anyOwner = {}, {}, false
    for i = first, #entries do
        local e = entries[i]
        local who = e[3]
        if who then
            anyOwner = true
            if not seen[who] and not (isMe and isMe(who)) then seen[who] = true; prices[#prices + 1] = e[1] end
        end
    end
    local sellers, ref
    if anyOwner then
        sellers = #prices
        if sellers > 0 then ref = prices[math.max(1, math.floor((sellers + 1) / 2))] end -- lower middle
    else
        -- the AH didn't say who's selling: count listings instead
        sellers = #entries - first + 1
        local mid = first + math.floor((#entries - first) / 2)
        ref = entries[mid][1]
    end
    return { low = low, value = value, ref = ref or value, sellers = sellers, q = total, n = #entries,
        bait = baitQty, raw = entries[1][1] }
end

-- the price deals are measured against - built so no single fake can make something look cheap
function ns.DealReference(itemID, mk)
    -- the seller median, but never more than 2.5x market value (a dump can pull market value down;
    -- several sellers asking more is what makes it a deal) and never far above the usual price
    local r = math.min(mk.ref or math.huge, (mk.value or math.huge) * 2.5)
    local norm = ns.UsualPrice and ns.UsualPrice(itemID)
    if norm then r = math.min(r, norm * 1.1) end
    if r == math.huge then return nil end
    return r, norm
end

------------------------------------------------------------------------
-- the usual price over the last days (median of daily market values)
------------------------------------------------------------------------
function ns.UsualPrice(itemID, minDays)
    local h = ns.db and ns.db.history and ns.db.history[itemID]
    if type(h) ~= "table" then return nil end
    local today = tonumber(date("%Y%m%d"))
    local vals = {}
    for day, v in pairs(h) do
        if day < today and type(v) == "table" and v.med and v.med > 0 then vals[#vals + 1] = v.med end
    end
    if #vals < (minDays or 3) then return nil, #vals end
    table.sort(vals)
    local n = #vals
    local med = (n % 2 == 1) and vals[(n + 1) / 2] or math.floor((vals[n / 2] + vals[n / 2 + 1]) / 2)
    return med, n
end

-- a price we already trust for an item: its usual price over recent days, else today's market value
function ns.TrustedRef(itemID)
    local norm = ns.UsualPrice(itemID, 2)
    if norm then return norm, true end
    local m = ns.db and ns.db.market and ns.db.market[itemID]
    if type(m) == "table" and m.med and m.t and time() - m.t < 86400 and (m.s or 2) >= 2 then return m.med, false end
end

-- From search rows (cheapest first, { unit, qty, own }) pick the price to post against.
-- Returns unit, ownIsLowest, info { bait = {unit, qty}, inflated = unit }
function ns.PostingPrice(itemID, rows)
    if not rows or not rows[1] then return nil end
    local ref, isUsual = ns.TrustedRef(itemID)
    local low, baitQty, baitUnit = ns.RealLow(rows, ref)
    local info = {}
    if baitQty and baitQty > 0 then info.bait = { unit = baitUnit, qty = baitQty } end
    local ownLowest = false
    for _, r in ipairs(rows) do
        if r.own then
            if not low or r.unit <= low then low = r.unit; ownLowest = true end
            break
        end
    end
    if not low and info.bait and ref then low = math.floor(ref) end     -- only bait listed: use the usual price
    -- only silly-high listings (a wall with nothing under it): price at the usual price instead
    if low and not ownLowest and isUsual and ref and low > ref * 2.5 then
        info.inflated = low
        low = math.floor(ref * 1.25)
    end
    return low, ownLowest, info
end
