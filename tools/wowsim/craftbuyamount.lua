-- TwizCraft 1.16.0: buy any amount from a vendor (Alt-click or /tc buy 75 soothing spices)
local L = function(s) SIM.log[#SIM.log + 1] = s end
SIM.items[3713] = { name = "Soothing Spices", vendor = 40, classID = 7 }
SIM.items[159] = { name = "Refreshing Spring Water", vendor = 1, classID = 0 }
function MerchantItemButton_OnModifiedClick(self, button) end
local NS = SIM.LoadAddon(REPO .. "/TwizCraft", "TwizCraft")
SIM.Fire("ADDON_LOADED", "TwizCraft"); SIM.Fire("PLAYER_LOGIN"); SIM.Advance(2)
SIM.merchant = { { id = 159, price = 25 }, { id = 3713, price = 160 } }
SIM.money = 1000000
SIM.OpenMerchant(); SIM.Advance(1)
local buys = 0
local realBuy = BuyMerchantItem
BuyMerchantItem = function(i, q) buys = buys + 1; assert(q <= 20, "never more than a stack per purchase"); return realBuy(i, q) end
-- slash command
SlashCmdList.CRAFTROUTE("buy 75 soothing spices"); SIM.Advance(5)
L(("bought %d spices in %d purchases, gold left %d"):format(NS.BagCount(3713), buys, SIM.money))
assert(NS.BagCount(3713) == 75 and buys == 4 and SIM.money == 1000000 - 75 * 160, "75 in 20+20+20+15")
-- Alt-click opens the amount box; Enter buys
SIM.alt = true
local btn = CreateFrame("Button"); btn.GetID = function() return 2 end
MerchantItemButton_OnModifiedClick(btn, "LeftButton")
assert(SIM.popup == "TWIZCRAFT_BUY_AMOUNT", "amount box")
local dlg = StaticPopupDialogs.TWIZCRAFT_BUY_AMOUNT
local eb = CreateFrame("EditBox"); eb:SetText("30")
dlg.OnAccept({ editBox = eb }, 3713); SIM.Advance(5)
assert(NS.BagCount(3713) == 105, "30 more: " .. NS.BagCount(3713))
SIM.alt = false
-- not enough gold
SIM.money = 100
SlashCmdList.CRAFTROUTE("buy 10 soothing spices"); SIM.Advance(2)
assert(NS.BagCount(3713) == 105, "no gold, no buy")
-- the plain /tc buy (list) still works as before
assert(not NS.VendorBusy(), "idle")
L("ok")
