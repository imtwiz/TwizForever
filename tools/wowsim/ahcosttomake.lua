-- TwizAH 2.27.0: Craft tab "Cost to make" = missing materials for the row's crafts at today's prices
local L = function(s) SIM.log[#SIM.log + 1] = s end
local ns = SIM.LoadAddon(REPO .. "/TwizAH", "TwizAH")
SIM.Fire("ADDON_LOADED", "TwizAH"); SIM.Fire("PLAYER_LOGIN"); SIM.Advance(1)
SIM.items[2589] = { name = "Linen Cloth", vendor = 1, classID = 7 }
SIM.items[2320] = { name = "Coarse Thread", vendor = 3, classID = 7 }
ns.db.prices = ns.db.prices or {}; ns.db.prices[2589] = { p = 20, t = time() }
ns.db.merchant = ns.db.merchant or {}; ns.db.merchant[2320] = { cost = 10 }
SIM.PutInBags(2589, 4)
local c = { n = 5, r = { out = 2570, made = 1, reagents = { { id = 2589, qty = 2 }, { id = 2320, qty = 1 } } } }
local cost, parts = ns.CostToMake(c)
-- 5 crafts: 10 linen (have 4 -> 6 x 20c) + 5 thread (vendor 10c) = 1s70c
assert(cost == 170 and #parts == 2, "cost to make " .. cost)
SIM.PutInBags(2589, 6); SIM.PutInBags(2320, 5)
cost, parts = ns.CostToMake(c)
assert(cost == 0 and #parts == 0, "have all")
L("ok")
-- full vs missing for one craft, and on the item tooltip
local full, missing = ns.RecipeCosts(c.r, 1)
assert(full == 2 * 20 + 10 and missing == 0, "full 50c, missing 0 now")
CraftRouteDB = { chars = { } }
local key = (UnitName("player") or "?") .. "-" .. (GetRealmName() or "")
ns.S.tooltip = true
ns.RecipeFor = function(id) if id == 2570 then return c.r end end
SIM.items[2570] = { name = "Linen Shirt", vendor = 5, classID = 4 }
local lines = {}
GameTooltip.AddDoubleLine = function(_, a, b) lines[#lines + 1] = (a or "") .. " | " .. (b or "") end
SIM.tooltipPost(GameTooltip, { id = 2570 })
local all = table.concat(lines, "\n"); L(all)
assert(all:find("Cost to make, market") and all:find("with what you have"), "tooltip lines")
L("ok2")
