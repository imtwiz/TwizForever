-- TwizAH 2.22.0: shift-click an item while the Search page is up: its name goes in the box and searches
local L = function(s) SIM.log[#SIM.log + 1] = s end
SIM.items[2589] = { name = "Linen Cloth", vendor = 13, classID = 7, quality = 1 }
local chatLinks = {}
function ChatEdit_InsertLink(link) chatLinks[#chatLinks + 1] = link; return false end
function HandleModifiedItemClick(link) if IsShiftKeyDown() then ChatEdit_InsertLink(link) end end
local sent, n = nil, 0
C_AuctionHouse.SendBrowseQuery = function(q) sent = q; n = n + 1; C_Timer.After(0.1, function() SIM.Fire("AUCTION_HOUSE_BROWSE_RESULTS_UPDATED") end) end
C_AuctionHouse.GetBrowseResults = function() return {} end
C_AuctionHouse.HasFullBrowseResults = function() return true end
AuctionCategories = { { name = "Weapons", filters = { { classID = 2 } } } }
local ns = SIM.LoadAddon(REPO .. "/TwizAH", "TwizAH")
SIM.Fire("ADDON_LOADED", "TwizAH"); SIM.Fire("PLAYER_LOGIN"); SIM.Advance(1)
ns.S.autoFullScan = false; ns.S.autoScanBags = false
local LINK = "|cffffffff|Hitem:2589::::::::60:::::|h[Linen Cloth]|h|r"
-- AH closed: nothing happens
SIM.shift = true
HandleModifiedItemClick(LINK); SIM.Advance(1)
assert(n == 0, "no search with the AH closed")
AuctionHouseFrame.__shown = true
SIM.Fire("AUCTION_HOUSE_SHOW"); SIM.Advance(2)
local box = ns.extraTabs.SEARCH.__widgets[2]
-- a category was picked: shift-click searches the item by name, across all categories
ns.SearchCategories()
HandleModifiedItemClick(LINK); SIM.Advance(1)
assert(box:GetText() == "Linen Cloth", "name in the box: " .. tostring(box:GetText()))
assert(sent and sent.searchString == "Linen Cloth" and #sent.itemClassFilters == 0, "searched")
assert(n == 1, "one search per click, not one per hook: " .. n)
L("shift-click searched: " .. sent.searchString)
-- a link from chat (ChatEdit_InsertLink directly) too, after the dedupe window
SIM.Advance(1)
ChatEdit_InsertLink("|cff1eff00|Hitem:15112::::::|h[Wild Leather Vest]|h|r"); SIM.Advance(1)
assert(box:GetText() == "Wild Leather Vest" and n == 2, "chat link")
-- the item page closes so the results show
ns.OpenItemPage({ itemID = 2589 }); SIM.Advance(1)
SIM.Advance(1); HandleModifiedItemClick(LINK); SIM.Advance(1)
assert(not ns.ItemPageShown() and n == 3, "page closed, searched")
-- another tab: leave it alone
ns.UI.SetTab("BAGS"); SIM.Advance(1)
HandleModifiedItemClick(LINK); SIM.Advance(1)
assert(n == 3, "not on Search: no search")
-- spell / quest links are not items
ns.UI.SetTab("SEARCH"); SIM.Advance(1)
ChatEdit_InsertLink("|cff71d5ff|Hspell:133|h[Fireball]|h|r"); SIM.Advance(1)
assert(n == 3, "not an item")
L("ok")
