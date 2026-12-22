-- TwizAH 2.7.0: prices that bait, walls, grays and gear suffixes can't fool
local L = function(s) SIM.log[#SIM.log + 1] = s end
local G, S_, C = 10000, 100, 1
local function list(t) return t end
-- 1) gray: vendor 10c, listed at random silly prices by several people, one listing under vendor price
SIM.items[700] = { name = "Broken Tooth", quality = 0, vendor = 3 * S_, classID = 15 }
SIM.ah[700] = { commodity = false, listings = {
  { unit = 2, qty = 50, owner = "Junky" }, { unit = 8 * S_, qty = 1, owner = "A" }, { unit = 5 * G, qty = 1, owner = "B" },
  { unit = 9 * G, qty = 1, owner = "C" }, { unit = 12 * G, qty = 1, owner = "D" } } }
-- 2) wall: real price ~1g from 4 sellers, one seller lists 200 at 20g to fake the median
SIM.items[701] = { name = "Silk Cloth", quality = 1, vendor = 15, classID = 7 }
SIM.ah[701] = { commodity = true, listings = {
  { unit = 1 * G, qty = 20, owner = "A" }, { unit = 1 * G + 5 * S_, qty = 20, owner = "B" }, { unit = 1 * G + 10 * S_, qty = 20, owner = "C" },
  { unit = 1 * G + 20 * S_, qty = 20, owner = "D" }, { unit = 20 * G, qty = 200, owner = "Wall" } } }
-- 3) bait: worth ~2g from 5 sellers; one unit at 1c to drag undercutters down
SIM.items[702] = { name = "Mageweave Cloth", quality = 1, vendor = 25, classID = 7 }
SIM.ah[702] = { commodity = true, listings = {
  { unit = 1, qty = 1, owner = "Bait" }, { unit = 2 * G, qty = 15, owner = "A" }, { unit = 2 * G + 5 * S_, qty = 10, owner = "B" },
  { unit = 2 * G + 10 * S_, qty = 10, owner = "C" }, { unit = 2 * G + 15 * S_, qty = 10, owner = "D" }, { unit = 2 * G + 20 * S_, qty = 10, owner = "E" } } }
-- 4) a real deal: 6 sellers around 5g, one dumps 10 at 2g; known usual price from recent days
SIM.items[703] = { name = "Thorium Bar", quality = 1, vendor = 60, classID = 7 }
SIM.ah[703] = { commodity = true, listings = {
  { unit = 2 * G, qty = 10, owner = "Dumper" }, { unit = 5 * G, qty = 10, owner = "A" }, { unit = 5 * G + 10 * S_, qty = 10, owner = "B" },
  { unit = 5 * G + 20 * S_, qty = 10, owner = "C" }, { unit = 5 * G + 30 * S_, qty = 10, owner = "D" }, { unit = 5 * G + 40 * S_, qty = 10, owner = "E" },
  { unit = 5 * G + 50 * S_, qty = 10, owner = "F" } } }
-- 5) gear: suffix variants share an ID - cheap "of the Monkey", pricey "of the Whale"
SIM.items[704] = { name = "Bandit Boots", quality = 2, vendor = 50, classID = 4 }
SIM.ah[704] = { commodity = false, listings = {
  { unit = 1 * G, qty = 1, owner = "A" }, { unit = 30 * G, qty = 1, owner = "B" }, { unit = 31 * G, qty = 1, owner = "C" },
  { unit = 32 * G, qty = 1, owner = "D" }, { unit = 33 * G, qty = 1, owner = "E" } } }
-- 6) one seller only, cheap vs his own high listings
SIM.items[705] = { name = "Rare Dye", quality = 1, vendor = 5, classID = 7 }
SIM.ah[705] = { commodity = true, listings = { { unit = 1 * G, qty = 5, owner = "Solo" }, { unit = 10 * G, qty = 50, owner = "Solo" },
  { unit = 11 * G, qty = 50, owner = "Solo" } } }
-- bags: some mageweave to post, a gray
SIM.PutInBags(702, 20); SIM.PutInBags(700, 3)

local ns = SIM.LoadAddon(REPO .. "/TwizAH", "TwizAH")
SIM.Fire("ADDON_LOADED", "TwizAH"); SIM.Fire("PLAYER_LOGIN"); SIM.Advance(1)
ns.S.keepReagents = false -- 2.29.0: these test posting with cloth and bars as sample items
ns.S.autoFullScan = false
-- thorium: three earlier days around 5g
local today = tonumber(date("%Y%m%d", time()))
local function day(n) return tonumber(date("%Y%m%d", time() - n * 86400)) end
ns.db.history[703] = { [day(1)] = { med = 5 * G, q = 60 }, [day(2)] = { med = 5 * G + 20 * S_, q = 60 }, [day(3)] = { med = 4 * G + 90 * S_, q = 60 } }
AuctionHouseFrame.__shown = true
SIM.Fire("AUCTION_HOUSE_SHOW"); SIM.Advance(30)
SlashCmdList.DEPOSITWISE("fullscan"); SIM.Advance(30)
local deals = {}
for _, d in ipairs(ns.deals) do deals[d.itemID] = deals[d.itemID] or {}; deals[d.itemID][d.kind] = d; L(("deal %s %s profit %s"):format(d.kind, d.name or d.itemID, ns.Money(d.profit))) end
L("status: " .. tostring(ns.fullScanStatus))
local m = ns.db.market
L(("silk value %s low %s sellers %s | mageweave low %s value %s | thorium value %s ref %s"):format(
  ns.Money(m[701].med), ns.Money(m[701].min), m[701].s, ns.Money(m[702].min), ns.Money(m[702].med), ns.Money(m[703].med), ns.Money(ns.scanMarket[703].ref)))
-- gray: only the guaranteed vendor deal
io.stderr:write(table.concat(SIM.log, "\n") .. "\n")
assert(deals[700] and deals[700].VENDOR and not deals[700].FLIP and not deals[700].DIP, "gray: vendor deal only")
-- wall: market value about 1g, no flip
assert(m[701].med < 1.2 * G and not (deals[701] and deals[701].FLIP), "wall can't fake a flip")
-- bait: real low 2g, not 1c
assert(m[702].min == 2 * G and m[702].med >= 2 * G, "bait skipped in market price")
assert(ns.KnownPrice(702) == 2 * G, "known price ignores bait")
-- real deal: thorium dump is found
assert(deals[703] and (deals[703].FLIP or deals[703].DIP), "real deal found")
-- gear: no flip from suffix differences
assert(not (deals[704] and (deals[704].FLIP or deals[704].DIP)), "gear variants not flipped")
-- one seller: no flip
assert(not (deals[705] and deals[705].FLIP), "single seller no flip")
-- bag research: mageweave posts under 2g, not 1c; gray goes to the vendor
SlashCmdList.DEPOSITWISE("scan"); SIM.Advance(30)
local mw, gray
for _, it in ipairs(ns.items) do if it.itemID == 702 then mw = it elseif it.itemID == 700 then gray = it end end
L(("mageweave post at %s (%s), gray verdict %s"):format(ns.Money(mw.result.postUnit or 0), mw.result.verdict, gray.result and gray.result.verdict or "?"))
assert(mw.result.postUnit == 2 * G - 1, "post under the real price, not the bait")
assert(mw.priceInfo and mw.priceInfo.bait and mw.priceInfo.bait.qty == 1, "bait reported")
assert(gray.result.verdict == "VENDOR", "gray: vendor it")
-- bait-only for an item we know: priced at the usual price
local SR = ns.PostingPrice
ns.db.history[706] = { [day(1)] = { med = 3 * G }, [day(2)] = { med = 3 * G } }
local u = SR(706, { { unit = 1, qty = 1, own = false } })
assert(u == 3 * G, "only bait listed: usual price, got " .. tostring(u))
-- a silly-high wall with nothing under it: priced near the usual price
u = SR(706, { { unit = 50 * G, qty = 100, own = false } })
assert(u and u <= 3 * G * 1.25 + 1, "wall only: near usual price, got " .. tostring(u))
-- undercut watch: bait doesn't count
local low = ns.RealLow({ { unit = 1, qty = 1 }, { unit = 2 * G + 90 * S_, qty = 5 }, { unit = 3 * G, qty = 5 } }, 3 * G)
assert(low == 2 * G + 90 * S_, "undercut: real low")
-- tooltip doesn't error
L("ok")
