-- TwizAH 2.20.0: click any column title to sort by it
local L = function(s) SIM.log[#SIM.log + 1] = s end
local ns = SIM.LoadAddon(REPO .. "/TwizAH", "TwizAH")
SIM.Fire("ADDON_LOADED", "TwizAH"); SIM.Fire("PLAYER_LOGIN"); SIM.Advance(1)
ns.S.autoFullScan = false
local UI = ns.UI
-- values read from what a cell shows
assert(UI.SortValue("12g 34s 5c") == 123405 and UI.SortValue("|cff40ff40-3g|r") == -30000, "money")
assert(UI.SortValue("|cff8fe08f+18%|r") == 18 and UI.SortValue("1,234") == 1234 and UI.SortValue("3.5") == 3.5, "numbers")
assert(UI.SortValue("2:05") == 125 and UI.SortValue("12h") == 43200, "time")
assert(UI.SortValue("|cffffffff|Hitem:1|h[Zebra Hide]|h|r") == "[zebra hide]" and UI.SortValue("") == nil, "names")
ns.movers = {
  { itemID = 1, name = "Copper Ore", link = "[Copper Ore]", before = 50, now = 80, change = 0.6, q = 40 },
  { itemID = 2, name = "Arcane Dust", link = "[Arcane Dust]", before = 30000, now = 20000, change = -0.33, q = 5 },
  { itemID = 3, name = "Mithril Bar", link = "[Mithril Bar]", before = 5000, now = 7000, change = 0.4, q = 120 },
}
UI.Show(); UI.SetTab("MOVERS"); UI.Refresh(); SIM.Advance(1)
local f = TwizAHFrame
local function order() local out = {} for _, row in ipairs(ns.UI.Rows()) do if row.data then out[#out + 1] = row.data.itemID end end return table.concat(out, ",") end
assert(f.headerBtns[3]:IsShown() and f.headerBtns[1]:IsShown(), "sort buttons on every tab")
-- Today (money): biggest first
f.headerBtns[3]:GetScript("OnClick")(f.headerBtns[3], "LeftButton"); SIM.Advance(1)
L("today: " .. order()); assert(order() == "2,3,1", "money desc")
assert(f.headers[3]:GetText():find(" v"), "arrow")
f.headerBtns[3]:GetScript("OnClick")(f.headerBtns[3], "LeftButton"); SIM.Advance(1)
assert(order() == "1,3,2", "reversed")
-- Item (text): A-Z first
f.headerBtns[1]:GetScript("OnClick")(f.headerBtns[1], "LeftButton"); SIM.Advance(1)
L("item: " .. order()); assert(order() == "2,1,3", "names A-Z")
-- Change (percent, with a negative)
f.headerBtns[4]:GetScript("OnClick")(f.headerBtns[4], "LeftButton"); SIM.Advance(1)
assert(order() == "1,3,2", "percent desc")
-- right-click: the tab's own order
f.headerBtns[4]:GetScript("OnClick")(f.headerBtns[4], "RightButton"); SIM.Advance(1)
assert(order() == "1,2,3" and not f.headers[4]:GetText():find(" v"), "default order")
-- an extra tab (Upgrades list) sorts too
CheapUpgrades = { GetSpec = function() return {key="CAT"} end, results = {
  { link = "[Vest]", name = "Vest", equipLoc = "INVTYPE_CHEST", pct = 5, price = 90000 },
  { link = "[Belt]", name = "Belt", equipLoc = "INVTYPE_WAIST", pct = 20, price = 10000 } } }
C_AddOns = C_AddOns or {}; C_AddOns.IsAddOnLoaded = function() return true end
C_AddOns.GetAddOnInfo = function() return "CheapUpgrades" end
UI.SetTab("UPGRADES"); ns.extraTabs.UPGRADES.buttons[1].onClick(); UI.Refresh(); SIM.Advance(1)
local function names() local out = {} for _, row in ipairs(ns.UI.Rows()) do if row.data then out[#out + 1] = row.data.name end end return table.concat(out, ",") end
f.headerBtns[4]:GetScript("OnClick")(f.headerBtns[4], "LeftButton"); SIM.Advance(1)
L("upgrades by price: " .. names()); assert(names() == "Vest,Belt", "price desc")
f.headerBtns[1]:GetScript("OnClick")(f.headerBtns[1], "LeftButton"); SIM.Advance(1)
assert(names() == "Belt,Vest", "item A-Z")
L("ok")
