-- TwizAH 2.14.0: rarity-colored borders around item icons
local L = function(s) SIM.log[#SIM.log + 1] = s end
SIM.items[2589] = { name = "Linen Cloth", vendor = 13, classID = 7, quality = 1 }
SIM.items[700] = { name = "Broken Tooth", vendor = 300, classID = 15, quality = 0 }
SIM.items[15112] = { name = "Wild Leather Vest", vendor = 500, classID = 4, quality = 2 }
SIM.PutInBags(2589, 20); SIM.PutInBags(700, 3); SIM.PutInBags(15112, 1)
C_Item.GetItemQualityColor = function(q) local c = { [0] = { 0.6, 0.6, 0.6 }, [1] = { 1, 1, 1 }, [2] = { 0.12, 1, 0 } } local x = c[q] or { 1, 0, 1 } return x[1], x[2], x[3] end
local ns = SIM.LoadAddon(REPO .. "/TwizAH", "TwizAH")
SIM.Fire("ADDON_LOADED", "TwizAH"); SIM.Fire("PLAYER_LOGIN"); SIM.Advance(1)
ns.S.keepReagents = false -- 2.29.0: these test posting with cloth and bars as sample items
ns.S.autoFullScan = false
-- a border by itself
local f = CreateFrame("Frame"); local ic = f:CreateTexture()
local b = ns.Skin.QualityBorder(f, ic)
b:SetQuality(2); assert(b.edges[1]:IsShown() and b.q == 2, "green border shown")
b:SetQuality(nil); assert(not b.edges[1]:IsShown(), "no item: hidden")
assert(ns.Skin.QualityOf(15112) == 2 and ns.Skin.QualityOf(700) == 0, "quality from ID")
-- the bag list draws a border per row
AuctionHouseFrame.__shown = true; SIM.Fire("AUCTION_HOUSE_SHOW"); SIM.Advance(20)
ns.UI.Show(); ns.UI.SetTab("BAGS"); ns.UI.Refresh(); SIM.Advance(1)
local seen = {}
for _, row in ipairs(ns.UI._rows()) do
  if row:IsShown() and row.data then seen[row.data.itemID] = row.qborder.q end
end
L(("bag rows: linen %s, tooth %s, vest %s"):format(tostring(seen[2589]), tostring(seen[700]), tostring(seen[15112])))
assert(seen[2589] == 1 and seen[700] == 0 and seen[15112] == 2, "each row has its rarity")
L("ok")
