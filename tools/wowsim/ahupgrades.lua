-- TwizAH 2.10.0: Upgrades tab shows Cheap Upgrades' own results; turn-on button when it's off
local L = function(s) SIM.log[#SIM.log + 1] = s end
GetInventoryItemTexture = GetInventoryItemTexture or function(_, s) return 100 + s end
GetInventoryItemLink = GetInventoryItemLink or function() return nil end
local G, S_ = 10000, 100
local enabled, reloaded = nil, false
C_AddOns = C_AddOns or {}
local cuLoaded = false
C_AddOns.GetAddOnInfo = function(n) if n == "CheapUpgrades" then return "CheapUpgrades", "Cheap Upgrades" end end
C_AddOns.IsAddOnLoaded = function(n) return n == "CheapUpgrades" and cuLoaded end
C_AddOns.EnableAddOn = function(n, who) enabled = { n, who } end
ReloadUI = function() reloaded = true end
local ns = SIM.LoadAddon(REPO .. "/TwizAH", "TwizAH")
SIM.Fire("ADDON_LOADED", "TwizAH"); SIM.Fire("PLAYER_LOGIN"); SIM.Advance(1)
ns.S.autoFullScan = false
local tab = ns.extraTabs.UPGRADES
assert(tab, "Upgrades tab registered")
-- Cheap Upgrades off: says so, the button turns it on and reloads
local s = tab.summary(); L("off: " .. s); assert(s:find("turned off"), "off message")
assert(tab.buttons[3].label() == "Turn On Cheap Upgrades")
tab.buttons[3].onClick()
assert(enabled and enabled[1] == "CheapUpgrades" and reloaded, "turned on + reload")
-- Cheap Upgrades on with results
cuLoaded = true
CheapUpgrades = {
  GetSpec = function() return "Feral (cat)" end, GetBudget = function() return 25 * G end,
  results = {
    { link = "|cff1eff00|Hitem:15112::::::|h[Wild Leather Vest]|h|r", name = "Wild Leather Vest", equipLoc = "INVTYPE_CHEST", pct = 18.4, price = 3 * G + 50 * S_, reqLevel = 30 },
    { pair = true, main = { link = "[Sword]", name = "Sword", reqLevel = 31 }, off = { name = "Dagger" }, pct = 7.6, price = 9 * G },
  },
}
local rows = ns.UpgradeRows()
assert(#rows == 2 and rows[1].slot == "Chest" and rows[2].slot == "Weapons" and rows[2].other == "Dagger", "rows")
s = tab.summary(); L("on: " .. s); assert(s:find("2 cheap upgrades for Feral %(cat%)") and s:find("25g"), "summary")
assert(tab.buttons[3].label() == "Cheap Upgrades window")
-- click: the item page inside TwizAH (2.16.0 - no jump to the game's window)
local searched
ns.SearchAHFor = function(d) searched = d.name end
AuctionHouseFrame.__shown = true; SIM.Fire("AUCTION_HOUSE_SHOW"); SIM.Advance(3)
tab.onClick(rows[1]); SIM.Advance(1)
assert(ns.ItemPageShown() and not searched, "item page, not the game's search")
ns.CloseItemPage()
-- the tab draws
ns.UI.Show(); ns.UI.SetTab("UPGRADES"); ns.UI.Refresh()
SlashCmdList.DEPOSITWISE("upgrades")
-- 2.11.0: by slot
CheapUpgrades.results[3] = { link = "[Ring A]", name = "Ring A", equipLoc = "INVTYPE_FINGER", pct = 5, price = 2 * G }
CheapUpgrades.results[4] = { link = "[Vest B]", name = "Vest B", equipLoc = "INVTYPE_CHEST", pct = 9, price = 1 * G }
local by = ns.UpgradesBySlot()
assert(by[5] and #by[5] == 2 and by[5][1].name == "Wild Leather Vest", "chest: 2 options, best first")
assert(by[16] and by[16][1].other == "Dagger", "weapon pair on main hand")
assert(by[11] and by[12], "a ring shows on both ring slots")
ns.UI.SetTab("UPGRADES"); ns.UI.Refresh(); SIM.Advance(1)
local list = ns.extraTabs.UPGRADES.list()
assert(#list == 0, "slot view: no list rows")
local panel = ns.extraTabs.UPGRADES.__widgets[1]
assert(panel and panel:IsShown(), "slot panel shown")
L("slot tiles: " .. #panel.tiles)
assert(#panel.tiles == 17, "17 slots")
-- the biggest upgrade's slot is shown first (chest, +18%)
local d = panel.detail
assert(d.title:GetText():find("Chest %- 2 upgrades"), "detail: " .. tostring(d.title:GetText()))
-- 2.18.0: side-by-side compare (wearing vs upgrade) stays on top, other upgrades stay listed below
local TIP = {
  ["[Old Vest]"] = { "[Old Vest]", "Chest", "Item Level 25", "88 Armor", "+6 Agility", "+4 Stamina", "Equip: Increases your critical strike by 5.", "Durability 70 / 70", "Requires Level 20" },
  ["|cff1eff00|Hitem:15112::::::|h[Wild Leather Vest]|h|r"] = { "Wild Leather Vest", "Item Level 32", "121 Armor", "+11 Agility", "+3 Stamina", "+5 Intellect", "Use: Feel wild.", "Requires Level 30" },
}
C_TooltipInfo.GetHyperlink = function(link) local t = TIP[link]; if not t then return nil end
  local out = {}; for _, x in ipairs(t) do out[#out + 1] = { leftText = x } end; return { lines = out } end
local realInv = GetInventoryItemLink
GetInventoryItemLink = function(_, slot) if slot == 5 then return "[Old Vest]" end end
ns.FillUpgradePanel()
local c = d.cmp
local function row(name) for _, r in ipairs(c.rows) do if r.name:IsShown() and r.name:GetText():find(name, 1, true) then return r end end end
assert(c.left.name:GetText() == "[Old Vest]" and c.right.name:GetText():find("Wild Leather Vest"), "two sides")
local ag = row("Agility"); assert(ag and ag.a:GetText() == "6" and ag.b:GetText() == "11" and ag.ch:GetText():find("+5", 1, true), "agility +5")
local st = row("Stamina"); assert(st and st.ch:GetText():find("-1", 1, true), "stamina -1")
local int = row("Intellect"); assert(int and int.a:GetText():find("-", 1, true) and int.b:GetText() == "5", "new stat")
assert(row("Critical strike") and row("Item level") and row("Armor") and row("Req. level"), "crit from Equip line, ilvl, armor, req")
assert(c.rows[1].name:GetText():find("Item level") , "item level first")
assert(c.fx1:GetText():find("Feel wild") and c.fx2:GetText() == "", "effects")
L("compare: " .. ag.name:GetText() .. " " .. ag.a:GetText() .. " -> " .. ag.b:GetText() .. " " .. ag.ch:GetText())
-- hovering the second upgrade compares it; the table keeps both rows
d.lines[2]:GetScript("OnEnter")(d.lines[2])
assert(c.u == d.lines[2].data and d.lines[1]:IsShown() and d.lines[2]:IsShown() and d.lines[2].sel:IsShown(), "hover keeps the list")
d.lines[2]:GetScript("OnLeave")(d.lines[2])
assert(c.u.link == d.lines[1].data.link and d.lines[1].sel:IsShown() and not d.lines[2].sel:IsShown(), "back to the best one")
GetInventoryItemLink = realInv
-- list view toggle
ns.extraTabs.UPGRADES.buttons[1].onClick()
assert(#ns.extraTabs.UPGRADES.list() == 4 and not panel:IsShown(), "list view")
ns.extraTabs.UPGRADES.buttons[1].onClick()
-- 2.13.0: spec + level pickers
local setSpec, ahead = nil, 0
CheapUpgrades.Scoring = { SPECS = { DRUID = { { key = "BALANCE", name = "Balance" }, { key = "CAT", name = "Feral (cat)" }, { key = "BEAR", name = "Feral (bear)" }, { key = "RESTO", name = "Restoration" } } } }
CheapUpgrades.GetClass = function() return "DRUID" end
CheapUpgrades.GetSpec = function() return { key = setSpec or "CAT", name = "x" } end
CheapUpgrades.SetSpec = function(self, k) setSpec = k end
CheapUpgrades.levelAhead = 0
CheapUpgrades.MaxLevelAhead = function() return 10 end
CheapUpgrades.SetLevelAhead = function(self, n) self.levelAhead = math.max(0, math.min(10, n)) end
ns.UI.Refresh(); SIM.Advance(1)
local st = panel.strip
assert(st.specs[1]:IsShown() and st.specs[4]:IsShown() and st.specs[2].selected, "4 specs, cat selected")
st.specs[4]:Click(); SIM.Advance(1)
assert(setSpec == "RESTO" and st.specs[4].selected, "picked resto")
assert(not st.minus:IsEnabled(), "can't go below your level")
st.plus:Click(); st.plus:Click(); SIM.Advance(1)
L("level: " .. st.level:GetText())
assert(CheapUpgrades.levelAhead == 2 and st.level:GetText():find("%+2"), "two levels ahead")
assert(st.minus:IsEnabled())
st.minus:Click(); st.minus:Click(); st.minus:Click(); SIM.Advance(1)
assert(CheapUpgrades.levelAhead == 0, "never below 0")
-- leaving the tab hides the panel
ns.UI.SetTab("DEALS"); assert(not panel:IsShown(), "panel hidden on other tabs")
L("ok")
