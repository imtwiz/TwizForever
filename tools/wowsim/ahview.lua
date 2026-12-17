-- TwizAH 2.13.0: TwizAH replaces the AH window; buttons switch between it and the game's window
local L = function(s) SIM.log[#SIM.log + 1] = s end
local ns = SIM.LoadAddon(REPO .. "/TwizAH", "TwizAH")
SIM.Fire("ADDON_LOADED", "TwizAH"); SIM.Fire("PLAYER_LOGIN"); SIM.Advance(1)
ns.S.autoFullScan = false; ns.S.autoScanBags = false
local AHF = AuctionHouseFrame
AHF.CloseButton = CreateFrame("Button", nil, AHF)
local hidden = false
HideUIPanel = function(f) if f == AHF then hidden = true; ns.ahOpen = false; SIM.Fire("AUCTION_HOUSE_CLOSED") end end
AHF:SetScale(1); AHF:SetAlpha(1)
AHF.__shown = true
SIM.Fire("AUCTION_HOUSE_SHOW"); SIM.Advance(1)
local tw = TwizAHFrame
L(("open: view %s, game window alpha %s scale %s, TwizAH shown %s"):format(tostring(ns.ahView), tostring(AHF:GetAlpha()), tostring(AHF:GetScale()), tostring(tw:IsShown())))
assert(ns.ahView == "TWIZ" and tw:IsShown(), "TwizAH in front")
assert(AHF:GetAlpha() == 0 and AHF:GetScale() < 0.01, "game window tucked away (still open)")
assert(tw.toDefault:IsShown(), "Default AH button")
-- switch to the game's window
tw.toDefault:Click(); SIM.Advance(1)
assert(ns.ahView == "BLIZZ" and not tw:IsShown() and AHF:GetAlpha() == 1 and AHF:GetScale() == 1, "game window back")
local back = ns.AHBackButton()
assert(back and back:IsShown(), "TwizAH button on the game window")
back:Click(); SIM.Advance(1)
assert(ns.ahView == "TWIZ" and tw:IsShown() and AHF:GetAlpha() == 0, "back to TwizAH")
-- a search switches to the game's window
ns.SearchAHFor({ name = "Linen Cloth" })
assert(ns.ahView == "BLIZZ" and AHF:GetAlpha() == 1, "search shows in the game's window")
back:Click(); SIM.Advance(1)
-- TwizAH's close closes the AH
tw.closeBtn:Click(); SIM.Advance(1)
assert(hidden and not tw:IsShown(), "close = close the AH")
assert(AHF:GetScale() == 1 and AHF:GetAlpha() == 1, "game window restored after closing")
-- replace off: the old way
SlashCmdList.DEPOSITWISE("replace off")
hidden = false; SIM.Fire("AUCTION_HOUSE_SHOW"); ns.ahOpen = true; SIM.Advance(1)
assert(AHF:GetAlpha() == 1 and not tw.toDefault:IsShown(), "replace off: game window as usual")
L("ok")
