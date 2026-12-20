-- TwizCraft 1.17.0: only recipes that are in WoW Forever (AtlasLoot Forever's crafting tables)
local L = function(s) SIM.log[#SIM.log + 1] = s end
-- AtlasLoot Forever's crafting data: Engineering lists Goblin Mining Helmet (12717) and 120 more, not Explosive Arrow (12719)
local list = { { 14, 12717 } }
for i = 1, 120 do list[#list + 1] = { i, 50000 + i } end
AtlasLoot = { ItemDB = { Storage = { AtlasLootClassic_Crafting = { Engineering = { name = "Engineering", items = { { name = "Head", [1] = list } } } } } } }
local NS = SIM.LoadAddon(REPO .. "/TwizCraft", "TwizCraft")
SIM.Fire("ADDON_LOADED", "TwizCraft"); SIM.Fire("PLAYER_LOGIN"); SIM.Advance(2)
assert(NS.InForever(12717, false) and not NS.InForever(12719, false), "helmet yes, arrow no")
assert(NS.InForever(12719, true), "a recipe you learned always counts")
local R = function(n) return { name = n, out = 1, made = 1, orange = 1, yellow = 210, green = 230, gray = 250, cast = 3, learned = false, reagents = { { id = 3860, qty = 2 } } } end
NS.Char().profs = { [202] = { name = "Engineering", line = 202, recipes = { [12717] = R("Goblin Mining Helmet"), [12719] = R("Explosive Arrow") } } }
local gone = NS.PurgeNotInForever()
local r = NS.Char().profs[202].recipes
assert(gone == 1 and r[12717] and not r[12719], "Explosive Arrow left out")
L("purged " .. gone .. " (Explosive Arrow)")
-- the login sweep does it by itself
NS.Char().profs[202].recipes[12719] = R("Explosive Arrow")
SIM.Fire("PLAYER_LOGIN"); SIM.Advance(8)
assert(not NS.Char().profs[202].recipes[12719], "login sweep")
-- without AtlasLoot's crafting data nothing is filtered (never lose recipes on a guess)
L("ok")
