-- TwizAH 2.24.0: vendor pays / vendor sells / vendor -> AH profit, on tooltips and the item page
local L = function(s) SIM.log[#SIM.log + 1] = s end
SIM.items[3713] = { name = "Soothing Spices", vendor = 10, classID = 7 }
SIM.items[159] = { name = "Refreshing Spring Water", vendor = 1, classID = 0 }
SIM.items[2589] = { name = "Linen Cloth", vendor = 13, classID = 7 }
local ns = SIM.LoadAddon(REPO .. "/TwizAH", "TwizAH")
SIM.Fire("ADDON_LOADED", "TwizAH"); SIM.Fire("PLAYER_LOGIN"); SIM.Advance(1)
ns.S.autoFullScan = false; ns.S.autoScanBags = false; ns.S.tooltip = true
-- a vendor visit teaches the prices
SIM.merchant = { { id = 3713, price = 40 }, { id = 159, price = 25 } }
SIM.money = 100000
SIM.OpenMerchant(); SIM.Advance(1)
assert(ns.db.merchant[3713] and ns.db.merchant[3713].cost == 40, "learned")
-- AH: spices 1s (flip: 99*0.95=94 - 40 = +54), water 20c (19*0.95=18 - 25 = -7)
local now = time()
ns.db.prices[3713] = { p = 100, t = now }
ns.db.prices[159] = { p = 20, t = now }
local f = ns.VendorFlip(3713)
assert(f.pays == 10 and f.cost == 40 and f.net == 94 and f.profit == 54, "spices flip " .. tostring(f.profit))
assert(ns.VendorFlip(159).profit == -7, "water: no profit")
assert(ns.VendorFlip(2589).cost == nil and ns.VendorFlip(2589).pays == 13, "cloth: no vendor sells it")
-- tooltip lines
local lines = {}
GameTooltip.AddDoubleLine = function(_, a, b) lines[#lines + 1] = (a or "") .. " | " .. (b or "") end
SIM.tooltipPost(GameTooltip, { id = 3713 })
local all = table.concat(lines, "\n"); L(all)
assert(all:find("Vendor pays you") and all:find("Vendor sells it for") and all:find("Buy from vendor, sell on AH"), "tooltip")
lines = {}; SIM.tooltipPost(GameTooltip, { id = 159 })
assert(table.concat(lines, "\n"):find("no profit"), "water says no profit")
-- item page shows the same
AuctionHouseFrame.__shown = true; SIM.Fire("AUCTION_HOUSE_SHOW"); SIM.Advance(1)
ns.OpenItemPage({ itemID = 3713 }); SIM.Advance(1)
local pg = ns.ItemPageFrame()
local txt = {}
for _, w in ipairs(pg.vendor) do txt[#txt + 1] = (w.l:GetText() or "") .. " " .. (w.r:GetText() or "") end
L("page: " .. table.concat(txt, " / "))
assert(table.concat(txt, " "):find("sell on AH"), "item page vendor block")
L("ok")
