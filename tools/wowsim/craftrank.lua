-- TwizCraft 1.15.0: level with the highest skill-up first (orange > yellow > green), then the cheapest
local L = function(s) SIM.log[#SIM.log + 1] = s end
for id, n in pairs({ [1] = "Cheap Mat", [2] = "Dear Mat", [10] = "Cheap Yellow Thing", [11] = "Dear Orange Thing", [12] = "Cheap Orange Thing", [13] = "Cheap Green Thing" }) do
  SIM.items[id] = { name = n, vendor = 1, classID = 7 }
end
local NS = SIM.LoadAddon(REPO .. "/TwizCraft", "TwizCraft")
SIM.Fire("ADDON_LOADED", "TwizCraft"); SIM.Fire("PLAYER_LOGIN"); SIM.Advance(2)
local prices = { [1] = 10, [2] = 900 }
NS.AHPrice = function(id) return prices[id] end
NS.VendorBuy = function() return nil end
NS.Owned = function() return 0 end
NS.Resale = function() return 0 end
local skill = 100
NS.SkillFor = function() return skill, 150 end
local function R(name, out, mat, o, y, g, gr) return { name = name, out = out, made = 1, orange = o, yellow = y, green = g, gray = gr, cast = 3, learned = true, reagents = { { id = mat, qty = 1 } } } end
local recipes = {
  [1] = R("Cheap Yellow Thing", 10, 1, 80, 95, 110, 125),   -- yellow at 100, cheap
  [2] = R("Dear Orange Thing", 11, 2, 100, 115, 125, 135),  -- orange at 100, expensive
  [3] = R("Cheap Green Thing", 13, 1, 60, 75, 90, 120),     -- green at 100, cheapest per craft
}
NS.Char().profs = { [202] = { name = "Engineering", line = 202, recipes = recipes } }
NS.db.target = { [202] = 101 }
local plan = assert(NS.PlanFor(202))
L("pick at 100: " .. plan.steps[1].r.name)
assert(plan.steps[1].r.name == "Dear Orange Thing", "orange beats a cheaper yellow and green")
-- two oranges: the cheaper one
recipes[4] = R("Cheap Orange Thing", 12, 1, 95, 110, 120, 130)
plan = assert(NS.PlanFor(202))
L("two oranges: " .. plan.steps[1].r.name)
assert(plan.steps[1].r.name == "Cheap Orange Thing", "cheapest of the oranges")
-- no orange left: yellow beats green
recipes[2], recipes[4] = nil, nil
plan = assert(NS.PlanFor(202))
assert(plan.steps[1].r.name == "Cheap Yellow Thing", "yellow before green")
L("ok")
