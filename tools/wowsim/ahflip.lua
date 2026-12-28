-- TwizAH 2.31.0: Auto Flip - what it buys, what it refuses, one press per purchase or post, and the books
local L = function(s) SIM.log[#SIM.log + 1] = s end
local G, S_ = 10000, 100
local CLOAK, VEST, LINEN, BAIT, WALL, SLOW, TOOTH, SHIELD = 6000, 6001, 2589, 2592, 4306, 4338, 5100, 6002
SIM.money = 2 * G
SIM.items[CLOAK] = { name = "Bandit Cloak", vendor = 80, classID = 4, subID = 1, quality = 2, gear = true, equip = "INVTYPE_CLOAK" }
SIM.items[VEST]  = { name = "Bandit Vest", vendor = 90, classID = 4, subID = 2, quality = 2, gear = true, equip = "INVTYPE_CHEST" }
SIM.items[SHIELD] = { name = "Old Vest", vendor = 90, classID = 4, subID = 3, quality = 2, gear = true, equip = "INVTYPE_CHEST", level = 35 }
SIM.items[LINEN] = { name = "Linen Cloth", vendor = 13, classID = 7, quality = 1 }
SIM.items[BAIT]  = { name = "Wool Cloth", vendor = 33, classID = 7, quality = 1 }
SIM.items[WALL]  = { name = "Silk Cloth", vendor = 150, classID = 7, quality = 1 }
SIM.items[SLOW]  = { name = "Mageweave Cloth", vendor = 250, classID = 7, quality = 1 }
SIM.items[TOOTH] = { name = "Shiny Tooth", vendor = 500, classID = 15, quality = 1 }
local function gear(sfx, id, unit, auction, extra)
    local l = { unit = unit, qty = 1, owner = "S" .. auction, auctionID = auction, sfx = sfx, minBid = unit }
    for k, v in pairs(extra or {}) do l[k] = v end
    local a = SIM.ah[id] or { commodity = false, listings = {} }; SIM.ah[id] = a
    a.listings[#a.listings + 1] = l
end
-- the good one: 5s, next same suffix 40s. The Whale next to it is cheap but unwanted.
gear("of the Monkey", VEST, 5 * S_, 11); gear("of the Monkey", VEST, 40 * S_, 12); gear("of the Monkey", VEST, 45 * S_, 13)
gear("of the Whale", VEST, 8 * S_, 14); gear("of the Whale", VEST, 60 * S_, 15); gear("of the Whale", VEST, 18 * S_, 16)
-- looks great, but the only other price is a fishing buyout (tiny opening bid)
gear("of the Tiger", VEST, 9 * S_, 17); gear("of the Tiger", VEST, 90 * S_, 18, { minBid = 1 })
-- too high level
gear("of the Bear", SHIELD, 5 * S_, 21); gear("of the Bear", SHIELD, 60 * S_, 22); gear("of the Bear", SHIELD, 70 * S_, 23)
-- below vendor price
SIM.ah[TOOTH] = { commodity = true, listings = { { unit = 100, qty = 3, owner = "A" }, { unit = 900, qty = 5, owner = "B" } } }
local function mats(id, t) SIM.ah[id] = { commodity = true, listings = t } end
mats(LINEN, { { unit = 100, qty = 20, owner = "A" }, { unit = 200, qty = 60, owner = "B" }, { unit = 210, qty = 200, owner = "C" }, { unit = 220, qty = 50, owner = "D" }, { unit = 230, qty = 50, owner = "E" }, { unit = 240, qty = 50, owner = "F" } })

-- links with suffixes, the way the game writes them
local SFX = { ["of the Monkey"] = 611, ["of the Whale"] = 612, ["of the Tiger"] = 613, ["of the Bear"] = 614 }
local function link(id, sfx) return ("|cff1eff00|Hitem:%d::::::%d:::|h[%s %s]|h|r"):format(id, SFX[sfx], SIM.items[id].name, sfx) end
local realInfo = C_Item.GetItemInfo
C_Item.GetItemInfo = function(x)
    local id = type(x) == "string" and tonumber(x:match("item:(%d+)")) or x
    local r = { realInfo(id) }
    if not r[1] then return nil end
    local it = SIM.items[id]
    if type(x) == "string" and x:match("|h%[(.-)%]") then r[1], r[2] = x:match("|h%[(.-)%]"), x end
    r[5], r[9] = it.level or 12, it.equip or ""
    return unpack(r, 1, 14)
end
C_AuctionHouse.GetReplicateItemLink = function(i) local r = SIM.rep[i + 1]; return r and (r.l.sfx and link(r.id, r.l.sfx) or select(2, C_Item.GetItemInfo(r.id))) end
local realRow = C_AuctionHouse.GetItemSearchResultInfo
local bySuffix = true
local function rowsOf(key)
    local out = {}
    for _, l in ipairs(SIM.ah[key.itemID].listings) do
        if (key.itemSuffix or 0) == 0 or (bySuffix and SFX[l.sfx] == key.itemSuffix) then out[#out + 1] = l end
    end
    table.sort(out, function(a, b) return a.unit < b.unit end)
    return out
end
C_AuctionHouse.GetNumItemSearchResults = function(key) return #rowsOf(key) end
C_AuctionHouse.GetItemSearchResultInfo = function(key, i)
    local l = rowsOf(key)[i]
    return l and { itemKey = key, itemLink = not l.nolink and link(key.itemID, l.sfx) or nil, buyoutAmount = l.unit, quantity = 1,
        containsOwnerItem = l.mine or false, auctionID = l.auctionID, minBid = l.minBid }
end
C_AuctionHouse.GetItemKeyFromItem = function(loc) local s = SIM.bags[loc.bag .. ":" .. loc.slot]; return C_AuctionHouse.MakeItemKey(s.id, 0, SFX[s.sfx] or 0) end
local realBag = C_Container.GetContainerItemInfo
C_Container.GetContainerItemInfo = function(b, s)
    local r = realBag(b, s); local x = SIM.bags[b .. ":" .. s]
    if r and x.sfx then r.hyperlink = link(x.id, x.sfx) end
    return r
end

local ns = SIM.LoadAddon(REPO .. "/TwizAH", "TwizAH")
SIM.Fire("ADDON_LOADED", "TwizAH"); SIM.Fire("PLAYER_LOGIN"); SIM.Advance(1)
local R0 = { greenLevel = ns.FLIP_RULES.greenLevel, anyGreenNeed = ns.FLIP_RULES.anyGreenNeed }
ns.FLIP_RULES.greenLevel, ns.FLIP_RULES.anyGreenNeed = 20, 99   -- the original rules: listed suffixes, low level only (2.35.0 widened them)
ns.S.autoFullScan = false; ns.S.autoScanBags = false; ns.S.wheelPost = true

------------------------------------------------------------------ the maths
local function E(...) local t = {}; for _, p in ipairs({ ... }) do t[#t + 1] = { p[1], p[2], p[3] } end; return t end
local o = { ref = 200, capQty = 100, capGold = 1e9, cut = 0.05 }
local g = ns.FlipGap(E({ 100, 20 }, { 200, 60 }, { 210, 200 }), o)
assert(g and g.qty == 20 and g.cost == 2000 and g.target == 200, "buys the cheap end, resells at the next price")
assert(not ns.FlipGap(E({ 100, 500 }, { 200, 60 }), { ref = 200, capQty = 1000, capGold = 1e9 }), "most units are at the bottom: that is the price")
assert(not ns.FlipGap(E({ 100, 20 }, { 200, 60 }), { ref = 200, capQty = 10, capGold = 1e9 }), "never part of the cheap end")
assert(not ns.FlipGap(E({ 185, 20 }, { 200, 60 }), o), "under 15% is no gap")
assert(not ns.FlipGap(E({ 100, 20 }, { 500, 60 }), { ref = 500, norm = 100, capQty = 100, capGold = 1e9 }), "a faked wall doesn't beat the usual price")
g = ns.FlipGap(E({ 1, 1 }, { 200, 60 }, { 210, 200 }), o)
assert(g and g.qty == 1 and g.target == 200, "bait: buy it, don't price off it")
local p = { x = 2, chance = 0.4, need = 1, vendor = 90, cut = 0.05 }
assert(ns.FlipPickGear({ { unit = 500 }, { unit = 4000 }, { unit = 4500 } }, nil, p).target == 3999, "gear: 1c under the next one")
assert(not ns.FlipPickGear({ { unit = 500 }, { unit = 4000 } }, nil, p), "one asking price proves nothing")
assert(ns.FlipPickGear({ { unit = 500 }, { unit = 9000 } }, 2000, p).target == 3000, "capped by the item's other suffixes")
assert(not ns.FlipPickGear({ { unit = 500 }, { unit = 4000, trap = true }, { unit = 4000, trap = true } }, 2000, p), "fishing buyouts ignored")
assert(not ns.FlipPickGear({ { unit = 500 }, { unit = 900 }, { unit = 950 } }, nil, p), "under 2x")
assert(ns.FlipSuffix("Bandit Vest of the Monkey") == "Monkey" and ns.FlipSuffix("Robe of Shadow Wrath") == "Shadow Wrath" and not ns.FlipSuffix("Linen Cloth"), "suffix")
local lot = { n = 20, c = 2000, target = 200, vend = 13 }
assert(ns.FlipFloor(lot) == 115 and ns.FlipFloor({ n = 1, c = 10, vend = 1000, target = 1 }) == 1054, "floor: cost and margin, or the vendor")
local r, ign = ns.FlipSellPrice(lot, { { unit = 60, qty = 1 }, { unit = 200, qty = 60 }, { unit = 210, qty = 200 } })
assert(r == 200 and ign == 1, "skips a cheap single and matches the real lowest")
assert(ns.FlipSellPrice(lot, {}) == 200, "nobody listing: the planned price")
assert(ns.FlipSellPrice(lot, { { unit = 190, qty = 5, own = true }, { unit = 200, qty = 60 } }) == 190, "doesn't undercut yourself")

------------------------------------------------------------------ a run
AuctionHouseFrame.__shown = true
SIM.Fire("AUCTION_HOUSE_SHOW"); SIM.Advance(6)
ns.UI.SetTab("FLIP"); SIM.Advance(1)
SlashCmdList.DEPOSITWISE("fullscan"); SIM.Advance(10)
assert(#ns.FlipPlan(true) == 0, "no amount set: buys nothing"); ns.FlipInvest(2 * G)
local plan = ns.FlipPlan(true); ns.FlipInvest(0)
for _, d in ipairs(plan) do L(("plan %s %s x%d %d -> %d"):format(d.kind, d.name or d.itemID, d.qty, d.cost, d.target)) end
assert(#plan == 2 and plan[1].kind == "VENDOR" and plan[1].qty == 3 and plan[2].name == "Bandit Vest of the Monkey", "plan: below-vendor first, then the Monkey vest; nothing else")
local function count(n) local c = 0; for _, x in ipairs(SIM.calls) do if x[1] == n then c = c + 1 end end; return c end
SIM.calls = {}
ns.FlipNext(); assert(not ns.flipRun, "won't start until you say how much")
ns.FlipInvest(2 * G)
SIM.Advance(30)
assert(count("PlaceBid") + count("StartCommoditiesPurchase") == 0, "does nothing before you start it")
ns.FlipNext(); SIM.Advance(20)
assert(ns.flipCur and ns.flipCur.stage == "ready", "first buy checked and waiting")
assert(count("PlaceBid") + count("StartCommoditiesPurchase") + count("ConfirmCommoditiesPurchase") == 0, "nothing bought without a press")
-- below vendor: price, then confirm
ns.FlipNext(); SIM.Advance(1)
assert(ns.flipCur.stage == "confirm" and count("ConfirmCommoditiesPurchase") == 0, "quote first")
ns.FlipNext(); ns.FlipNext(); SIM.money = SIM.money - 300; SIM.Advance(2)
assert(count("ConfirmCommoditiesPurchase") == 1, "one press, one purchase")
assert(ns.FlipDB().lots[tostring(TOOTH)].q == 3, "tracked")
assert(ns.FlipDB().lots[tostring(TOOTH)].own == 0, "remembers you had none in your bags when it bought")
-- the vest
SIM.onPlaceBid = function(id, amount)
    SIM.money = SIM.money - amount
    for i, l in ipairs(SIM.ah[VEST].listings) do if l.auctionID == id then table.remove(SIM.ah[VEST].listings, i) break end end
    C_Timer.After(0.3, function() SIM.Fire("AUCTION_HOUSE_PURCHASE_COMPLETED", id); SIM.Fire("PLAYER_MONEY") end)
end
SIM.Advance(3)
assert(ns.flipCur and ns.flipCur.stage == "ready" and ns.flipCur.auctionID == 11, "the 5s Monkey vest is next")
ns.FlipNext(); SIM.Advance(3)
assert(SIM.bids[1].id == 11 and SIM.bids[1].amount == 5 * S_ and #SIM.bids == 1, "bought exactly that listing")
local key = VEST .. "|Bandit Vest of the Monkey"
local v = ns.FlipDB().lots[key]
assert(v and v.q == 1 and v.c == 5 * S_ and v.target == 40 * S_ - 1, "tracked at what it cost (counted once)")
assert(ns.flipRun.idle and not ns.flipCur, "nothing else worth buying: idle")

------------------------------------------------------------------ mail, posting
SIM.PutInBags(VEST, 1); for _, s in pairs(SIM.bags) do if s.id == VEST then s.sfx = "of the Monkey" end end
SIM.PutInBags(TOOTH, 3)
ns.StartBagScan(); SIM.Advance(6)
for _, it in ipairs(ns.PostAllQueue()) do assert(it.itemID ~= VEST, "Post All leaves flips alone") end
assert(ns.FlipHolds(VEST, link(VEST, "of the Monkey")) and not ns.FlipHolds(VEST, link(VEST, "of the Whale")), "only that suffix")
-- a cheap bait vest shows up: ignored
gear("of the Monkey", VEST, 1 * S_, 31)
ns.FlipScanned(); SIM.calls = {}
SIM.Advance(4)
assert(ns.flipCur and ns.flipCur.kind == "SELL" and ns.flipCur.price == 40 * S_ - 1, "matches the real lowest, not the bait")
assert(count("PostItem") == 0, "doesn't post by itself")
ns.FlipNext(); SIM.Advance(2)
assert(count("PostItem") == 1, "posted with one press")
for _, c in ipairs(SIM.calls) do if c[1] == "PostItem" then assert(c[3] == 1 and c[5] == 40 * S_ - 1, "2 hours, 1c under 40s") end end
assert(v.q == 0 and #v.posts == 1 and v.n == 1, "listed")

------------------------------------------------------------------ expired, then sold (chat, then its mail: counted once)
SIM.Fire("CHAT_MSG_SYSTEM", "Your auction of Bandit Vest of the Monkey has expired."); SIM.Advance(0.1)
assert(v.q == 1 and v.exp == 1, "expired: back to sell")
SIM.Fire("CHAT_MSG_SYSTEM", "Your auction of Bandit Vest of the Whale has expired.")
assert(v.exp == 1, "another suffix isn't this one")
v.q = 0; v.posts[1] = { q = 1, u = 40 * S_, d = 1, t = time() }
local earned = ns.FlipDB().stats.earned
SIM.Fire("CHAT_MSG_SYSTEM", "A buyer has been found for your auction of Bandit Vest of the Monkey.")
SIM.mail = { { sender = "AH", subject = "Auction successful: Bandit Vest of the Monkey", money = 3800, invoice = { type = "seller", itemName = "Bandit Vest", bid = 4000, buyout = 4000 } } }
ns.ScanInbox()
assert(ns.FlipDB().stats.earned - earned == 3800 and not ns.FlipDB().lots[key], "sold once, 5% cut taken")

------------------------------------------------------------------ never at a loss
ns.StopFlip()
ns.FlipDB().lots[tostring(LINEN)] = { id = LINEN, name = "Linen Cloth", q = 20, n = 20, c = 20 * 190, target = 250, vend = 13, exp = 0, t = time(), posts = {} }
SIM.PutInBags(LINEN, 60); mats(LINEN, { { unit = 200, qty = 60, owner = "B" }, { unit = 210, qty = 200, owner = "C" } })
SIM.calls = {}; SIM.gt = SIM.gt + 1
ns.S.flipMinProfit = 1e9     -- selling only
ns.StartFlip(); SIM.Advance(5)
local ll = ns.FlipDB().lots[tostring(LINEN)]
assert(ll.hold and not ns.flipCur, "market under cost: held, not posted")
mats(LINEN, { { unit = 230, qty = 60, owner = "B" } })
ns.FlipScanned(); ns.StopFlip(); ns.StartFlip(); SIM.Advance(3)
assert(ns.flipCur and ns.flipCur.price == 230 and ns.flipCur.qty == 20, "posts only the flip's 20, not your other 40")
ns.FlipNext(); SIM.Advance(3)
assert(ll.q == 0, "posted")

------------------------------------------------------------------ gone or dearer by the time you press; unbuyable
ns.StopFlip(); ns.S.flipMinProfit = 300
SIM.ah[VEST].listings = {}; SIM.ah[TOOTH] = nil
gear("of the Monkey", VEST, 5 * S_, 41); gear("of the Monkey", VEST, 40 * S_, 42); gear("of the Monkey", VEST, 45 * S_, 43)
ns.db.lastFullScan = 0; SlashCmdList.DEPOSITWISE("fullscan"); SIM.Advance(10)
SIM.ah[VEST].listings[1].unit = 39 * S_
SIM.bids = {}
ns.StartFlip(); SIM.Advance(4)
assert(not ns.flipCur and #SIM.bids == 0, "price went up: dropped")
SIM.ah[VEST].listings[1].unit = 5 * S_
SIM.onPlaceBid = function() end          -- the AH silently does nothing
ns.FlipScanned(); SIM.Advance(4)
assert(ns.flipCur and ns.flipCur.auctionID == 41, "back at 5s")
ns.FlipNext(); SIM.Advance(8)
assert(#SIM.bids == 1 and not ns.flipCur and not ns.FlipDB().lots[key], "didn't go through: not counted")
ns.FlipScanned(); SIM.Advance(5)
assert(not (ns.flipCur and ns.flipCur.auctionID == 41), "and never tried again")
-- a row that doesn't say which suffix it is, on a client that lists them all together
bySuffix = false
SIM.ah[VEST].listings = {}; SIM.ah[TOOTH] = nil
for i, u in ipairs({ 5, 40, 45 }) do gear("of the Monkey", VEST, u * S_, 50 + i, { nolink = true }) end
ns.FlipScanned(); SIM.Advance(14)
assert(not ns.flipCur, "can't confirm the suffix: not bought")
bySuffix = true

------------------------------------------------------------------ stage 2: materials, once sell speed is known
ns.StopFlip()
SIM.money = 150 * G
ns.FlipForget(true); ns.FlipInvest(150 * G)
mats(LINEN, { { unit = 100, qty = 20, owner = "A" }, { unit = 200, qty = 60, owner = "B" }, { unit = 210, qty = 200, owner = "C" }, { unit = 220, qty = 50, owner = "D" }, { unit = 230, qty = 50, owner = "E" }, { unit = 240, qty = 50, owner = "F" } })
SIM.ah[TOOTH] = nil; SIM.ah[VEST].listings = {}
ns.db.lastFullScan = 0; SlashCmdList.DEPOSITWISE("fullscan"); SIM.Advance(10)
ns.db.rates = {}; assert(#ns.FlipPlan(true) == 0 and ns.FlipWhyCounts().gap == 1, "unknown sell speed: 20 is more than a test")
ns.db.rates[LINEN] = { u = 2, h = 24, x = 0, n = 3, t = time() }; assert(#ns.FlipPlan(true) == 0, "2 a day: too slow")
ns.db.rates[LINEN] = { u = 400, h = 24, x = 0, n = 3, t = time() }
plan = ns.FlipPlan(true)
assert(#plan == 1 and plan[1].kind == "MATS" and plan[1].qty == 20 and plan[1].target == 200, "the linen gap")
ns.db.rates[LINEN].u = 60; assert(#ns.FlipPlan(true) == 0, "20 is over a fifth of a day's sales")
ns.db.rates[LINEN].u = 400
SIM.calls = {}
ns.StartFlip(); SIM.Advance(3); ns.FlipNext()
mats(LINEN, { { unit = 200, qty = 60, owner = "B" } })       -- sniped before the price came back
SIM.Advance(0.1); SIM.Fire("COMMODITY_PRICE_UPDATED", 200, 4000); SIM.Advance(1)
assert(count("ConfirmCommoditiesPurchase") == 0 and not ns.flipCur, "price jumped: cancelled")
------------------------------------------------------------------ 2.33.0: "nothing worth buying" after two scans
ns.StopFlip(); ns.FlipForget(true); ns.db.rates = {}
SIM.money = 10 * G; ns.FlipInvest(10 * G)
SIM.ah[SHIELD] = nil
SIM.ah[VEST].listings = {}
gear("of the Monkey", VEST, 5 * S_, 61); gear("of the Monkey", VEST, 40 * S_, 62); gear("of the Monkey", VEST, 45 * S_, 63)
-- the only cloak of its suffix, next to three others
gear("of the Tiger", CLOAK, 4 * S_, 71)
for i, u in ipairs({ 20, 22, 25 }) do gear("of the Whale", CLOAK, u * S_, 71 + i) end
mats(LINEN, { { unit = 100, qty = 8, owner = "A" }, { unit = 200, qty = 60, owner = "B" }, { unit = 210, qty = 200, owner = "C" }, { unit = 220, qty = 50, owner = "D" }, { unit = 230, qty = 50, owner = "E" }, { unit = 240, qty = 50, owner = "F" } })
-- the game hasn't loaded any of the gear: quality -1, no link, until it's asked for and has had a moment
local loaded = {}
local realRep, realLink, realReq = C_AuctionHouse.GetReplicateItemInfo, C_AuctionHouse.GetReplicateItemLink, C_Item.RequestLoadItemDataByID
C_AuctionHouse.GetReplicateItemInfo = function(i)
    local r = { realRep(i) }
    if SIM.items[r[17]] and SIM.items[r[17]].gear and not loaded[r[17]] then r[1], r[4], r[18] = "", -1, false end
    return unpack(r, 1, 18)
end
C_AuctionHouse.GetReplicateItemLink = function(i) local r = SIM.rep[i + 1]; if SIM.items[r.id].gear and not loaded[r.id] then return nil end return realLink(i) end
C_Item.RequestLoadItemDataByID = function(id) C_Timer.After(2, function() loaded[id] = true end); if realReq then return realReq(id) end end
ns.db.lastFullScan = 0; SlashCmdList.DEPOSITWISE("fullscan"); SIM.Advance(2)
assert(ns.flipPending == 7, "seven listings waiting for their names")
SIM.Advance(8)
assert(ns.flipPending == 0, "all read")
plan = ns.FlipPlan(true)
local got = {}
for _, d in ipairs(plan) do got[d.name or d.kind] = d end
assert(got["Bandit Vest of the Monkey"] and got["Bandit Vest of the Monkey"].target == 40 * S_ - 1, "found once loaded")
assert(got["Bandit Cloak of the Tiger"] and got["Bandit Cloak of the Tiger"].target < 40 * S_, "alone: a cautious price from its other suffixes")
assert(got.MATS and got.MATS.qty == 8, "10g invested: small lots of trade goods too")
for _, l in ipairs(ns.FlipWhy()) do L(l) end
-- the key built from the link finds nothing: the AH is asked how it lists the item
local realNum = C_AuctionHouse.GetNumItemSearchResults
C_AuctionHouse.GetNumItemSearchResults = function(k) return k.itemLevel == 17 and realNum(k) or 0 end
local browsed = 0
C_AuctionHouse.SendBrowseQuery = function(q) browsed = browsed + 1; SIM.q = q; C_Timer.After(0.3, function() SIM.Fire("AUCTION_HOUSE_BROWSE_RESULTS_UPDATED") end) end
C_AuctionHouse.GetBrowseResults = function() return { { itemKey = { itemID = VEST, itemLevel = 17, itemSuffix = 612 } }, { itemKey = { itemID = VEST, itemLevel = 17, itemSuffix = 611 } }, { itemKey = { itemID = 1, itemLevel = 17, itemSuffix = 611 } } } end
SIM.bids = {}
ns.db.settings.flipMinProfit = 3000          -- only the vest
ns.StartFlip(); SIM.Advance(12)
assert(browsed == 1 and SIM.q.searchString == "Bandit Vest", "asked for the plain name")
assert(ns.flipCur and ns.flipCur.stage == "ready" and ns.flipCur.auctionID == 61, "found under the AH's own key")
C_AuctionHouse.GetNumItemSearchResults = realNum
ns.StopFlip(); ns.S.flipMinProfit = 300
------------------------------------------------------------------ limits, wheel, vendor
ns.StopFlip(); ns.FlipForget(true)
local D = ns.FlipDB()
local function free() return (ns.FlipBudget()) end
local function lotOf(c, d) return { id = SLOW, name = "Mageweave Cloth", q = 1, n = 1, c = c, target = c * 2, vend = 1, exp = 0, t = time(), posts = d and { { q = 1, u = 1, d = d, t = 0 } } or {} } end
SIM.money = 100 * G
SlashCmdList.DEPOSITWISE("flip invest 10g")
assert(D.invest == 10 * G and free() == 9.5 * G, "10g of 100g, 5% of it kept for deposits")
D.lots.x = lotOf(8 * G); assert(free() == 1.5 * G, "what's out counts")
D.lots.x = lotOf(8 * G, 1 * G); assert(free() == 1 * G, "deposits count too")
D.lots.x = lotOf(12 * G); assert(free() == 0, "over: nothing")
ns.FlipForget(true); assert(free() == 0, "releasing flips doesn't free more of your gold")
SlashCmdList.DEPOSITWISE("flip invest 10")
D.stats.profit = D.stats.profit + 10 * G
assert(free() == 19 * G, "profit goes back in: bags stay over 10g")
SIM.money = 14 * G; assert(free() == 9 * G, "with 14g in your bags only your own 10g is used (less the deposit share)")
D.lots.x = lotOf(9 * G); SIM.money = 14 * G; assert(free() == 4 * G, "bags never go under the 10g for profit's sake")
SIM.money = 9 * G; assert(free() == 0, "bags already under: no profit reinvested")
D.lots.x = nil; SIM.money = 100 * G
D.stats.profit = D.stats.profit - 13 * G; assert(free() == math.floor(7 * G * 0.95), "a 3g loss leaves 7g: never topped up")
SlashCmdList.DEPOSITWISE("flip invest 10g"); assert(free() == 9.5 * G, "typed again: fresh")
SlashCmdList.DEPOSITWISE("flip invest abc"); assert(D.invest == 10 * G, "nonsense changes nothing")
SIM.money = 300; assert(free() <= 300); SIM.money = 150 * G
SlashCmdList.DEPOSITWISE("flip hours 8"); assert(ns.S.flipHours == 2)
ns.StopFlip()
ns.FlipDB().lots[tostring(TOOTH)] = { id = TOOTH, name = "Shiny Tooth", q = 3, n = 3, c = 300, target = 500, vend = 500, vendor = true, toVendor = true, exp = 0, t = time(), posts = {} }
ns.S.autoVendor = false
SIM.OpenMerchant(); SIM.Advance(1)
for k, s in pairs(SIM.bags) do if s.id == TOOTH then SIM.bags[k] = nil end end
earned = ns.FlipDB().stats.earned
SIM.CloseMerchant()
assert(ns.FlipDB().stats.earned - earned == 1500 and not ns.FlipDB().lots[tostring(TOOTH)], "vendored: counted")
ns.UI.SetTab("FLIP"); ns.UI.Refresh(); SIM.Advance(1)
L("summary: " .. ns.UI.Stats(ns.extraTabs.FLIP.stats()) .. " / " .. select(2, ns.extraTabs.FLIP.summary()))
AuctionHouseFrame.__shown = false; SIM.Fire("AUCTION_HOUSE_CLOSED"); SIM.Advance(1)
SIM.Fire("PLAYER_LOGOUT")
