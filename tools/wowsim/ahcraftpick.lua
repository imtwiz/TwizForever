-- TwizAH 2.9.0: Buy Supplies buys only for the crafts you picked; there's no buy-everything
local L = function(s) SIM.log[#SIM.log + 1] = s end
local S_ = 100
SIM.items[2589] = { name = "Linen Cloth", vendor = 13, classID = 7 }
SIM.items[2592] = { name = "Wool Cloth", vendor = 33, classID = 7 }
SIM.items[2996] = { name = "Bolt of Linen Cloth", vendor = 25, classID = 7 }
SIM.items[2997] = { name = "Bolt of Woolen Cloth", vendor = 50, classID = 7 }
SIM.ah[2589] = { commodity = true, listings = { { unit = 10 * S_, qty = 100, owner = "A" } } }
SIM.ah[2592] = { commodity = true, listings = { { unit = 20 * S_, qty = 100, owner = "A" } } }
local ns = SIM.LoadAddon(REPO .. "/TwizAH", "TwizAH")
SIM.Fire("ADDON_LOADED", "TwizAH"); SIM.Fire("PLAYER_LOGIN"); SIM.Advance(1)
ns.S.autoFullScan = false
ns.db.market[2589] = { min = 10 * S_, med = 10 * S_, t = time(), s = 3 }
ns.db.market[2592] = { min = 20 * S_, med = 20 * S_, t = time(), s = 3 }
local rows = {
  { kind = "FLIP", verdict = "FLIP", n = 5, diff = 500, r = { out = 2996, name = "Bolt of Linen Cloth", spell = 1, reagents = { { id = 2589, qty = 2 } } } },
  { kind = "FLIP", verdict = "FLIP", n = 4, diff = 400, r = { out = 2997, name = "Bolt of Woolen Cloth", spell = 2, reagents = { { id = 2592, qty = 3 } } } },
}
ns.CraftList = function() return rows end
AuctionHouseFrame.__shown = true
SIM.Fire("AUCTION_HOUSE_SHOW"); SIM.Advance(10)
-- nothing picked: Buy Supplies buys nothing
SIM.calls = {}
ns.BuySupplies(); SIM.Advance(1)
assert(not ns.buy, "no picks: nothing bought")
assert(ns.BuyButtonText():find("pick crafts"), "button asks you to pick")
-- the old buy-everything is gone: /dw buysupplies and BuyAllSupplies only buy picks too
SlashCmdList.DEPOSITWISE("buysupplies"); SIM.Advance(1); assert(not ns.buy, "buysupplies without picks: nothing")
ns.BuyAllSupplies(); SIM.Advance(1); assert(not ns.buy, "BuyAllSupplies without picks: nothing")
-- pick only the woolen bolts
ns.ToggleCraftPick(rows[2])
assert(ns.CraftPickCount() == 1 and ns.IsCraftPicked(rows[2]) and not ns.IsCraftPicked(rows[1]))
L("button: " .. ns.BuyButtonText())
ns.BuySupplies(); SIM.Advance(1)
assert(ns.buy and ns.buy.itemID == 2592 and ns.buy.qty == 12, "quotes 12 wool only")
ns.BuySupplies(); SIM.Advance(1)
local wool, linen = false, false
for _, c in ipairs(SIM.calls) do
  if c[1] == "StartCommoditiesPurchase" or c[1] == "ConfirmCommoditiesPurchase" then
    if c[2] == 2592 then wool = true end
    if c[2] == 2589 then linen = true end
  end
end
assert(wool and not linen, "bought wool, never linen")
-- unpick: picks saved, toggle off
ns.ToggleCraftPick(rows[2]); assert(ns.CraftPickCount() == 0, "unpicked")
-- the UI has no Buy All button
ns.UI.Show(); ns.UI.SetTab("CRAFT"); ns.UI.Refresh()
assert(TwizAHFrame.buyAll == nil and TwizAHFrame.buySel, "only Buy Supplies on the Craft tab")
L("ok")
