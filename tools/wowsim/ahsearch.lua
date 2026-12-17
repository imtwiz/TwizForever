-- TwizAH 2.16.0: Search first; item pages with Buy inside TwizAH; Upgrades never jump to the game's window
local L = function(s) SIM.log[#SIM.log + 1] = s end
local G, S_ = 10000, 100
SIM.items[2589] = { name = "Linen Cloth", vendor = 13, classID = 7, quality = 1 }
SIM.items[15112] = { name = "Wild Leather Vest", vendor = 500, classID = 4, quality = 2 }
SIM.ah[2589] = { commodity = true, listings = { { unit = 10 * S_, qty = 40, owner = "A" }, { unit = 12 * S_, qty = 20, owner = "B" } } }
SIM.ah[15112] = { commodity = false, listings = { { unit = 3 * G, qty = 1, owner = "A", auctionID = 501 }, { unit = 4 * G, qty = 1, owner = "B", auctionID = 502 } } }
C_Item.GetItemMaxStackSizeByID = function(id) return id == 15112 and 1 or 20 end
AuctionCategories = { { name = "Weapons", filters = { { classID = 2 } }, subCategories = { { name = "Swords", filters = { { classID = 2, subClassID = 7 } } } } },
  { name = "Trade Goods", filters = { { classID = 7 } } } }
local sentQuery
C_AuctionHouse.SendBrowseQuery = function(q) sentQuery = q; C_Timer.After(0.1, function() SIM.Fire("AUCTION_HOUSE_BROWSE_RESULTS_UPDATED") end) end
C_AuctionHouse.GetBrowseResults = function()
  return { { itemKey = { itemID = 2589 }, minPrice = 10 * S_, totalQuantity = 60 }, { itemKey = { itemID = 15112 }, minPrice = 3 * G, totalQuantity = 2 } }
end
C_AuctionHouse.HasFullBrowseResults = function() return true end
C_AuctionHouse.GetItemKeyInfo = function(k) local it = SIM.items[k.itemID] return it and { itemName = it.name, quality = it.quality, isCommodity = k.itemID == 2589 } end
local defaulted = false
local ns = SIM.LoadAddon(REPO .. "/TwizAH", "TwizAH")
SIM.Fire("ADDON_LOADED", "TwizAH"); SIM.Fire("PLAYER_LOGIN"); SIM.Advance(1)
ns.S.autoFullScan = false; ns.S.autoScanBags = false
local realDefault = ns.ShowDefaultAH
ns.ShowDefaultAH = function(...) defaulted = true; return realDefault(...) end
AuctionHouseFrame.__shown = true
SIM.Fire("AUCTION_HOUSE_SHOW"); SIM.Advance(2)
local f = TwizAHFrame
-- opens on Search; Search is the first tab, Briefing the last
assert(f.tabBar.buttons[1].key == "SEARCH" and f.tabBar.buttons[#f.tabBar.buttons].key == "SESSION", "tab order")
assert(ns.extraTabs.SEARCH.__widgets[1]:IsShown(), "search page showing on open")
-- pick a category, then search text
local tab = ns.extraTabs.SEARCH
local cats = ns.SearchCategories()
assert(#cats == 2 and cats[1].name == "Weapons", "the AH's categories")
local box = tab.__widgets[2]
box:SetText("cloth"); box.__scripts.OnEnterPressed(box); SIM.Advance(1)
assert(sentQuery and sentQuery.searchString == "cloth", "searched")
local res = ns.SearchResults()
assert(#res == 2 and res[1].name == "Linen Cloth", "results")
L("search stats: " .. ns.UI.Stats(tab.stats()))
-- click a stackable: item page with listings, quote then confirm - inside TwizAH
tab.onClick(res[1]); SIM.Advance(3)
assert(ns.ItemPageShown() and not defaulted, "item page, no jump")
local pg = ns.ItemPageFrame()
SIM.calls = {}
pg.qty:SetText("25")
pg.buyStack:Click(); SIM.Advance(1)
assert(ns.buy and ns.buy.page and ns.buy.qty == 25 and ns.buy.stage == "ready", "quoted 25 linen")
L("stack button: " .. pg.buyStack:GetText())
pg.buyStack:Click(); SIM.Advance(1)
local confirmed = false
for _, c in ipairs(SIM.calls) do if c[1] == "ConfirmCommoditiesPurchase" and c[2] == 2589 and c[3] == 25 then confirmed = true end end
assert(confirmed, "bought 25 linen inside TwizAH")
-- gear: each listing has its own Buy
tab.onClick(res[2]); SIM.Advance(3)
assert(pg.list[1]:IsShown() and pg.list[1].buy:IsShown() and not pg.buyStack:IsShown(), "gear listings with Buy")
SIM.bids = {}
pg.list[1].buy:Click()
assert(SIM.bids[1] and SIM.bids[1].id == 501 and SIM.bids[1].amount == 3 * G, "bought the cheapest vest")
assert(not defaulted, "never jumped to the game's window")
-- back
pg.back:Click(); assert(not ns.ItemPageShown(), "back")
-- Upgrades: hover = preview in TwizAH (no pop-up), click = item page (no jump)
cuLoaded = true
C_AddOns = C_AddOns or {}
C_AddOns.IsAddOnLoaded = function(n) return n == "CheapUpgrades" end
GetInventoryItemTexture = GetInventoryItemTexture or function() return 1 end
GetInventoryItemLink = GetInventoryItemLink or function() return nil end
CheapUpgrades = { results = { { link = "|cff1eff00|Hitem:15112::::::|h[Wild Leather Vest]|h|r", name = "Wild Leather Vest", equipLoc = "INVTYPE_CHEST", pct = 18, price = 3 * G } },
  GetSpec = function() return { key = "CAT" } end }
ns.UI.SetTab("UPGRADES"); ns.UI.Refresh(); SIM.Advance(1)
local up = ns.extraTabs.UPGRADES.__widgets[1]
local chest
for _, t in ipairs(up.tiles) do if t.slotID == 5 then chest = t end end
local tipShown = false
local realSetOwner = GameTooltip.SetOwner
GameTooltip.SetOwner = function(...) tipShown = true end
chest.__scripts.OnEnter(chest)
assert(up.detail.cmp.u and up.detail.cmp.u.name == "Wild Leather Vest" and not tipShown, "hover: compare inside TwizAH, no pop-up")
assert(up.detail.lines[1]:IsShown(), "the other-upgrades table stays")
chest.__scripts.OnLeave(chest)
GameTooltip.SetOwner = realSetOwner
ns.OpenUpgrade(CheapUpgrades.results[1], 5); SIM.Advance(3)
assert(ns.ItemPageShown() and not defaulted, "upgrade click: item page inside TwizAH")
L("ok")
