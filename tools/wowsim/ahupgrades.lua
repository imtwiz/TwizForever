-- TwizAH 2.10.0: Upgrades tab shows Cheap Upgrades' own results; turn-on button when it's off
local L = function(s) SIM.log[#SIM.log + 1] = s end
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
assert(tab.buttons[2].label() == "Turn On Cheap Upgrades")
tab.buttons[2].onClick()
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
assert(tab.buttons[2].label() == "Cheap Upgrades window")
-- click: searches the AH for it
local searched
ns.SearchAHFor = function(d) searched = d.name end
AuctionHouseFrame.__shown = true; SIM.Fire("AUCTION_HOUSE_SHOW"); SIM.Advance(3)
tab.onClick(rows[1]); assert(searched == "Wild Leather Vest", "searched")
-- the tab draws
ns.UI.Show(); ns.UI.SetTab("UPGRADES"); ns.UI.Refresh()
SlashCmdList.DEPOSITWISE("upgrades")
L("ok")
