-- TwizCraft 1.18.0: double-click a step: buy just that step's materials
local L = function(s) SIM.log[#SIM.log + 1] = s end
for id, n in pairs({ [2589] = "Linen Cloth", [2320] = "Coarse Thread", [2570] = "Linen Shirt", [2592] = "Wool Cloth", [2575] = "Wool Thing" }) do
  SIM.items[id] = { name = n, vendor = 1, classID = 7 }
end
local NS = SIM.LoadAddon(REPO .. "/TwizCraft", "TwizCraft")
SIM.Fire("ADDON_LOADED", "TwizCraft"); SIM.Fire("PLAYER_LOGIN"); SIM.Advance(2)
SIM.ah[2589] = { commodity = true, listings = { { unit = 20, qty = 50 } } }
NS.AHPrice = function(id) return ({ [2589] = 20, [2592] = 50 })[id] end
local st = { r = { name = "Linen Shirt", out = 2570, reagents = { { id = 2589, qty = 2 }, { id = 2320, qty = 1 } } }, n = 5, crafts = 4.6 }
local other = { r = { name = "Wool Thing", out = 2575, reagents = { { id = 2592, qty = 3 } } }, n = 4 }
local plan = { steps = { st, other }, shop = {
  { id = 2589, need = 10, buy = 10, unit = 20, src = "AH" }, { id = 2320, need = 5, buy = 5, unit = 10, src = "vendor" },
  { id = 2592, need = 12, buy = 12, unit = 50, src = "AH" } } }
SIM.PutInBags(2589, 4)          -- have 4 linen: need 10 -> buy 6
local mini = NS.StepShop(st, plan)
local want = {}
for _, e in ipairs(mini.shop) do want[e.id] = e.buy end
assert(want[2589] == 6 and want[2320] == 5 and not want[2592], "just this step: 6 linen + 5 thread, no wool")
-- at a vendor that sells thread
SIM.merchant = { { id = 2320, price = 10 }, { id = 2592, price = 99 } }; SIM.money = 100000
SIM.OpenMerchant(); SIM.Advance(1)
NS.BuyForStep(st, plan); SIM.Advance(5)
assert(NS.BagCount(2320) == 5 and NS.BagCount(2592) == 0, "bought thread only, not the other step's wool")
-- the rest (linen) is left for the AH: the Buy button now targets this step
local target, isStep = NS.ShopTarget(plan)
assert(isStep and #target.shop == 2, "focus stays on the step")
if SIM.CloseMerchant then SIM.CloseMerchant() end; NS.merchantOpen = false; NS.ahOpen = true
NS.BuyForStep(st, plan); SIM.Advance(0.5); for i = math.max(1, #SIM.log - 4), #SIM.log do print("LG", SIM.log[i]) end
assert(NS.ah.item and NS.ah.item.id == 2589 and NS.ah.item.buy == 6, "AH: pricing 6 linen " .. tostring(NS.ah.item and NS.ah.item.id) .. " " .. tostring(NS.ah.item and NS.ah.item.buy) .. " " .. tostring(NS.ah.state))
-- confirm (the Buy button click), it arrives: focus is done
NS.AHClick(target, "LeftButton"); SIM.Advance(1); SIM.PutInBags(2589, 6); SIM.Advance(1)
local t2, still = NS.ShopTarget(plan)
assert(not still and t2 == plan, "done: back to the whole plan")
L("ok")
