-- TwizAH 2.26.0: P&L for crafted items - bought materials at what you paid, sales after the cut
local L = function(s) SIM.log[#SIM.log + 1] = s end
SIM.items[2589] = { name = "Linen Cloth", vendor = 1, classID = 7 }
SIM.items[2320] = { name = "Coarse Thread", vendor = 3, classID = 7 }
SIM.items[2570] = { name = "Linen Shirt", vendor = 5, classID = 4 }
SIM.items[2996] = { name = "Bolt of Linen Cloth", vendor = 25, classID = 7 }
local ns = SIM.LoadAddon(REPO .. "/TwizAH", "TwizAH")
SIM.Fire("ADDON_LOADED", "TwizAH"); SIM.Fire("PLAYER_LOGIN"); SIM.Advance(1)
ns.S.autoFullScan = false; ns.S.autoScanBags = false
-- vendor: 5 thread at 10c
SIM.merchant = { { id = 2320, price = 10 } }; SIM.money = 100000
SIM.OpenMerchant(); SIM.Advance(1)
BuyMerchantItem(1, 5); SIM.Advance(1)
-- AH: 10 linen for 2s total (20c each)
C_AuctionHouse.StartCommoditiesPurchase(2589, 10)
SIM.Fire("COMMODITY_PRICE_UPDATED", 20, 200)
C_AuctionHouse.ConfirmCommoditiesPurchase(2589, 10)
SIM.Fire("COMMODITY_PURCHASE_SUCCEEDED"); SIM.PutInBags(2589, 10); SIM.Advance(1)
local st = ns.db.ledger.stock
assert(st[2320].q == 5 and st[2320].c == 50 and st[2589].q == 10 and st[2589].c == 200, "purchases remembered")
-- a recipe (from TwizCraft): shirt = 2 linen + 1 thread; and bolt = 2 linen (own linen beyond what you bought)
TwizCraft = { Char = function() return { profs = { [197] = { recipes = {
  [2386] = { out = 2570, made = 1, reagents = { { id = 2589, qty = 2 }, { id = 2320, qty = 1 } } },
  [2963] = { out = 2996, made = 1, reagents = { { id = 2589, qty = 2 } } } } } } } end }
for i = 1, 3 do SIM.Fire("UNIT_SPELLCAST_SUCCEEDED", "player", "g" .. i, 2386) end
local it = ns.db.ledger.items[2570]
assert(it.made == 3 and math.abs(it.inPaid - 150) < 0.01 and it.inOwn == 0, "3 shirts cost 50c each: " .. it.inPaid)
-- sell one at 1s (95c after the cut), one expires (5c deposit)
ns.Rates_RecordPost({ itemID = 2570, isCommodity = false, qty = 1 }, { duration = 2, postUnit = 100, deposit = 5 })
ns.Rates_RecordPost({ itemID = 2570, isCommodity = false, qty = 1 }, { duration = 2, postUnit = 100, deposit = 5 })
ns.RecordOutcome("Linen Shirt", "sold")
ns.RecordOutcome("Linen Shirt", "expired")
local rows = ns.LedgerRows()
local e = rows[1]
L(("shirt: made %d sold %d sales %d cost %d dep %d profit %d margin %d%% %s"):format(e.made, e.sold, e.rev, e.cost, e.dep, e.profit, e.margin * 100, e.verdict))
assert(e.itemID == 2570 and e.sold == 1 and e.rev == 95 and math.abs(e.cost - 50) < 0.01 and e.dep == 5, "numbers")
assert(math.abs(e.profit - 40) < 0.01 and e.verdict:find("Good"), "40c profit, 42% = Good")
assert(e.inQ == 2 and math.abs(e.inCost - 100) < 0.01, "2 unsold, 1s tied up")
-- a loss: bolts from own linen valued at the market (linen market 60c each -> 1s20c a bolt), sold for 1s
ns.db.market[2589] = { med = 60, t = time(), s = 3 }
SIM.PutInBags(2589, 20)
for i = 1, 3 do SIM.Fire("UNIT_SPELLCAST_SUCCEEDED", "player", "b" .. i, 2963) end
for i = 1, 3 do ns.Rates_RecordPost({ itemID = 2996, isCommodity = true, qty = 1 }, { duration = 2, postUnit = 70, deposit = 1 }) end
for i = 1, 3 do ns.RecordOutcome("Bolt of Linen Cloth", "sold") end
for _, r in ipairs(ns.LedgerRows()) do if r.itemID == 2996 then e = r end end
L(("bolt: sales %d cost %d (paid %d, own %d) profit %d %s"):format(e.rev, e.cost, e.paid, e.own, e.profit, e.verdict))
-- 4 bought linen (80c) for the first two, own linen at 60c market for the third (1s20c)
assert(math.abs(e.paid - 80) < 0.01 and math.abs(e.own - 120) < 0.01, "bought first, then own at market")
assert(e.rev == 198 and e.verdict:find("Loss"), "3 x 66c = 1s98c for 2s of materials: a loss")
-- the tab
AuctionHouseFrame.__shown = true; SIM.Fire("AUCTION_HOUSE_SHOW"); SIM.Advance(1)
ns.UI.Show(); ns.UI.SetTab("PNL"); ns.UI.Refresh(); SIM.Advance(1)
local r1 = ns.UI.Rows()[1]
assert(r1.data and r1.data.itemID == 2570, "P&L tab lists the shirt")
L("summary: " .. (TwizAHFrame.summary:GetText() or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|T.-|t", ""))
L("ok")
