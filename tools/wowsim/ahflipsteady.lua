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
-- TwizAH 2.33.1: the Flip list stays steady - no full replan on every gold change, refresh or skip
ns.S.autoFullScan = false; ns.S.autoScanBags = false
AuctionHouseFrame.__shown = true
SIM.Fire("AUCTION_HOUSE_SHOW"); SIM.Advance(6)
ns.UI.SetTab("FLIP"); SIM.Advance(1)
SlashCmdList.DEPOSITWISE("fullscan"); SIM.Advance(10)
ns.FlipInvest(2 * G)
local passes = 0
local realVG = ns.IsVariantGear
ns.IsVariantGear = function(...) passes = passes + 1; return realVG(...) end   -- once per scanned item per replan
local plan = ns.FlipPlan(true)
local per = passes
assert(per > 0 and #plan == 2, "plan built: " .. #plan)
local function replans() return passes / per end
-- gold changes and constant redraws while you shop: no replan
passes = 0
for i = 1, 20 do SIM.money = SIM.money - 10; SIM.Fire("PLAYER_MONEY"); ns.FlipRows(); ns.UI.Refresh(); SIM.Advance(0.1) end
L(("replans after 20 gold changes: %.1f"):format(replans()))
assert(replans() == 0, "gold changes don't rebuild the plan")
-- an item that's gone when checked leaves just its own row, in place, with no replan
SIM.ah[TOOTH].listings = {}
passes = 0
ns.StartFlip(); SIM.Advance(0.1)
local p0 = passes        -- the start may build it once
SIM.Advance(3)
local buys = {}
for _, r in ipairs(ns.FlipRows()) do if r.act == "BUY" then buys[#buys + 1] = r.name or tostring(r.itemID) end end
L("buy rows: " .. table.concat(buys, ", "))
assert(#buys == 1 and buys[1] == "Bandit Vest of the Monkey", "the gone item's row is removed, the rest stay")
assert((passes - p0) / per <= 1, "skipping it didn't keep rebuilding: " .. (passes - p0) / per)
assert(ns.flipCur and ns.flipCur.d.name == "Bandit Vest of the Monkey", "next one is checked right away")
-- while a run is busy, the automatic full scan waits
ns.S.autoFullScan = true; ns.db.lastFullScan = 0
local scans = 0; local realFS = ns.StartFullScan; ns.StartFullScan = function(...) scans = scans + 1 end
SIM.Advance(16)
ns.StartFullScan = realFS
assert(scans == 0, "no automatic full scan in the middle of a run")
ns.StopFlip()
-- 2.34.0: materials are posted all at once, not in stacks of 20
ns.S.autoFullScan = false; ns.S.flipMinProfit = 1e9
ns.FlipDB().lots[tostring(LINEN)] = { id = LINEN, name = "Linen Cloth", q = 60, n = 60, c = 60 * 150, target = 250, vend = 13, exp = 0, t = time(), posts = {} }
SIM.PutInBags(LINEN, 60); mats(LINEN, { { unit = 230, qty = 60, owner = "B" } })
ns.FlipScanned(); ns.StartFlip(); SIM.Advance(3)
assert(ns.flipCur and ns.flipCur.kind == "SELL" and ns.flipCur.qty == 60, "posts all 60 in one go: " .. tostring(ns.flipCur and ns.flipCur.qty))
ns.StopFlip()
-- 2.34.2: units you already carried aren't the flip's. 198 bought (in the mail), 9 of your own in bags: nothing to post yet
for k in pairs(SIM.bags) do SIM.bags[k] = nil end
SIM.PutInBags(LINEN, 9)
ns.FlipDB().lots[tostring(LINEN)] = { id = LINEN, name = "Linen Cloth", q = 198, n = 198, c = 198 * 150, target = 250, vend = 13, exp = 0, t = time(), posts = {}, own = 9 }
ns.FlipScanned(); ns.StartFlip(); SIM.Advance(3)
assert(not (ns.flipCur and ns.flipCur.kind == "SELL"), "doesn't post your own 9: " .. tostring(ns.flipCur and ns.flipCur.qty))
local act; for _, r in ipairs(ns.FlipRows()) do if r.itemID == LINEN then act = r.act end end
assert(act == "MAIL", "shows the flip as in the mail: " .. tostring(act))
ns.StopFlip()
SIM.PutInBags(LINEN, 198)      -- mail collected
ns.FlipInvest(20 * G); SIM.money = 30 * G
ns.FlipScanned(); ns.StartFlip(); SIM.Advance(3)
assert(ns.flipCur and ns.flipCur.kind == "SELL" and ns.flipCur.qty == 198, "then posts the 198: " .. tostring(ns.flipCur and ns.flipCur.qty))
ns.StopFlip()
-- 2.35.0: any green drop when two others list the same item well above it; bought to resell 1c under the next
ns.FLIP_RULES.greenLevel, ns.FLIP_RULES.anyGreenNeed = R0.greenLevel, R0.anyGreenNeed
ns.S.flipMinProfit = 300; ns.FlipDB().lots[tostring(LINEN)] = nil; ns.FlipInvest(2 * G); SIM.money = 30 * G
ns.FlipScanned()
local got = {}
for _, d in ipairs(ns.FlipPlan(true)) do if d.kind == "GEAR" then got[d.name] = d end end
local wh = got["Bandit Vest of the Whale"]
assert(wh and wh.cost == 8 * S_ and wh.target == 18 * S_ - 1, "Whale vest: 8s, resell at 17s 99c: " .. tostring(wh and wh.target))
assert(got["Old Vest of the Bear"], "higher-level greens too")
assert(not got["Bandit Vest of the Tiger"], "the only other one is a fishing buyout: still skipped")
-- posting gear: 1c under the next one
local p = ns.FlipSellPrice({ gear = true, target = 1800, c = 800, n = 1 }, { { unit = 1500, qty = 1 }, { unit = 1700, qty = 1 } })
assert(p == 1499, "posts 1c under the cheapest other: " .. p)
assert(ns.FlipSellPrice({ gear = true, target = 1800, c = 800, n = 1 }, { { unit = 1400, qty = 1, own = true }, { unit = 1500, qty = 1 } }) == 1400, "doesn't undercut yourself")
-- 2.36.0: Quick Post - posts at the price set when it was bought, no new check; and Auto Flip
-- doesn't wait for the bag research
for k in pairs(SIM.bags) do SIM.bags[k] = nil end
ns.FlipDB().lots[tostring(LINEN)] = { id = LINEN, name = "Linen Cloth", q = 40, n = 40, c = 40 * 150, target = 260, vend = 13, exp = 0, t = time(), posts = {}, own = 0 }
SIM.PutInBags(LINEN, 40)
ns.FlipInvest(20 * G); SIM.money = 30 * G
local looks = 0; local realQL = ns.QueueLookup
ns.QueueLookup = function(...) looks = looks + 1; return realQL(...) end
assert(ns.FlipQuickCount() == 1, "one thing to quick-post")
local posted; local realPost = ns.Post
ns.Post = function(it) posted = it end
ns.FlipQuickPost()
ns.Post = realPost; ns.QueueLookup = realQL
assert(posted and posted.qty == 40 and posted.result.postUnit == 260 and posted.isCommodity, "posts all 40 at the agreed 2s 60c: " .. tostring(posted and posted.result.postUnit))
assert(looks == 0, "no price check")
-- the bag research no longer holds Auto Flip up
ns.FlipDB().lots[tostring(LINEN)] = nil
ns.FlipDB().lots[tostring(LINEN)] = { id = LINEN, name = "Linen Cloth", q = 40, n = 40, c = 40 * 150, target = 260, vend = 13, exp = 0, t = time(), posts = {}, own = 0 }
ns.scanning = true
ns.FlipScanned(); ns.StartFlip(); SIM.Advance(2)
assert(ns.flipCur and ns.flipCur.kind == "SELL", "checks the sale while the bags are still being researched")
ns.scanning = false
ns.StopFlip()
AuctionHouseFrame.__shown = false; SIM.Fire("AUCTION_HOUSE_CLOSED"); SIM.Advance(1)
print("OK ahflipsteady")
