-- TwizAH 2.9.1 / TwizCraft 1.14.1: no duplicate crafts (blank profession copies, bags + buy&craft)
local L = function(s) SIM.log[#SIM.log + 1] = s end
local S_ = 100
SIM.items[2672] = { name = "Stringy Wolf Meat", vendor = 4, classID = 7 }
SIM.items[2679] = { name = "Charred Wolf Meat", vendor = 10, classID = 0 }
SIM.items[2673] = { name = "Coyote Meat", vendor = 5, classID = 7 }
SIM.items[2684] = { name = "Coyote Steak", vendor = 20, classID = 0 }
local key = UnitName("player") .. "-" .. GetRealmName()
local recipes = {
  [2538] = { name = "Charred Wolf Meat", out = 2679, learned = true, reagents = { { id = 2672, qty = 1 } } },
  [2541] = { name = "Coyote Steak", out = 2684, learned = true, reagents = { { id = 2673, qty = 1 } } },
}
-- what the PC had: the same recipes under Cooking (185) and a blank line 0
CraftRouteDB = { chars = { [key] = { profs = {
  [185] = { name = "Cooking", line = 185, recipes = recipes },
  [0] = { name = "", line = 0, recipes = recipes },
} } } }
SIM.PutInBags(2672, 5)
local ns = SIM.LoadAddon(REPO .. "/TwizAH", "TwizAH")
SIM.Fire("ADDON_LOADED", "TwizAH"); SIM.Fire("PLAYER_LOGIN"); SIM.Advance(1)
ns.db.market[2672] = { min = 1 * S_, med = 1 * S_, t = time(), s = 3 }
ns.db.market[2679] = { min = 50 * S_, med = 50 * S_, t = time(), s = 3 }
ns.db.market[2673] = { min = 2 * S_, med = 2 * S_, t = time(), s = 3 }
ns.db.market[2684] = { min = 60 * S_, med = 60 * S_, t = time(), s = 3 }
local known = ns.KnownRecipes()
assert(#known == 2, "two recipes, not four: " .. #known)
if ns.InvalidateCraft then ns.InvalidateCraft() end
local rows = ns.CraftList()
local per = {}
for _, c in ipairs(rows) do per[c.r.out] = (per[c.r.out] or 0) + 1; L(("%s %s %s"):format(c.r.name, c.kind or "?", c.verdict or "?")) end
for out, n in pairs(per) do assert(n == 1, "product listed " .. n .. " times: " .. out) end
assert(per[2679] and per[2684], "both products shown")
-- TwizCraft cleans the blank copy out of its saved data
local tc = SIM.LoadAddon(REPO .. "/TwizCraft", "TwizCraft")
SIM.Fire("ADDON_LOADED", "TwizCraft"); SIM.Fire("PLAYER_LOGIN"); SIM.Advance(1)
if tc and tc.Char then tc.Char() end
L("TwizCraft lines left: " .. (function() local t = {} for k in pairs(CraftRouteDB.chars[key].profs) do t[#t + 1] = tostring(k) end return table.concat(t, ",") end)())
assert(CraftRouteDB.chars[key].profs[0] == nil and CraftRouteDB.chars[key].profs[185], "blank copy removed")
L("ok")
-- 2.12.0: click a Craft column title to sort
ns.UI.Show(); ns.UI.SetTab("CRAFT"); ns.UI.Refresh(); SIM.Advance(1)
local function firstName() local l = ns.UI.ListForTest and ns.UI.ListForTest("CRAFT") return l end
ns.UI.SortCraftBy(1)                      -- Make: A-Z
assert(ns.S.craftSort.key == "item" and not ns.S.craftSort.desc, "item A-Z")
local f = TwizAHFrame
assert(f.headers[1]:GetText():find("MAKE %^"), "arrow on the sorted title: " .. tostring(f.headers[1]:GetText()))
assert(f.headerBtns[1]:IsShown(), "title clickable on Craft")
ns.UI.SortCraftBy(1); assert(ns.S.craftSort.desc, "click again: Z-A")
ns.UI.SortCraftBy(7); assert(ns.S.craftSort.key == "diff" and ns.S.craftSort.desc, "gain: biggest first")
ns.UI.SetTab("DEALS"); assert(not f.headerBtns[1]:IsShown(), "only on the Craft tab")
L("sort ok")
