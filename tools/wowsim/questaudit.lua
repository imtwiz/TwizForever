-- TwizQuest 1.29.0: dungeon quest audit - Ruins of Lordaeron, Hall of Thanes, class quests, Dire Maul wings
local f = io.open(REPO .. "/tools/wowsim/quest.lua"); local src = f:read("*a"); f:close()
src = src:sub(1, src:find("%-%- 1%) fresh plan") - 1)
-- add a dungeon (area 1581 "The Deadmines", entrance in Westfall area 40) and its quests to the fake Questie
local extra = [[
NPC[20] = { name = "Gryan Stoutmantle", spawns = { [12] = { { 40, 40 } } }, friendlyToFaction = "AH" }
NPC[21] = { name = "Wilder Thistlenettle", spawns = { [12] = { { 70, 30 } } }, friendlyToFaction = "AH" }
NPC[22] = { name = "Horde Only Guy", spawns = { [12] = { { 10, 10 } } } }
NPC[23] = { name = "Edwin VanCleef", spawns = { [1581] = { { 50, 50 } } } }
QUEST[200] = { name = "Red Silk Bandanas", questLevel = 17, requiredLevel = 14, zoneOrSort = 1581, startedBy = { { 20 } }, finishedBy = { { 20 } } }
QUEST[201] = { name = "The Defias Brotherhood", questLevel = 18, requiredLevel = 14, zoneOrSort = 40, startedBy = { { 20 } }, finishedBy = { { 20 } }, nextQuestInChain = 202 }
QUEST[202] = { name = "The Defias Brotherhood II", questLevel = 22, requiredLevel = 14, zoneOrSort = 1581, startedBy = { { 20 } }, finishedBy = { { 20 } }, preQuestSingle = { 201 }, nextQuestInChain = 203 }
QUEST[203] = { name = "The Unsent Letter", questLevel = 22, requiredLevel = 16, zoneOrSort = 40, startedBy = { nil, nil, { 9000 } }, finishedBy = { { 21 } } }
QUEST[204] = { name = "Oh Brother...", questLevel = 20, requiredLevel = 15, zoneOrSort = 1581, startedBy = { { 21 } }, finishedBy = { { 21 } } }
QUEST[205] = { name = "Horde Deadmines", questLevel = 20, requiredLevel = 15, zoneOrSort = 1581, startedBy = { { 22 } }, finishedBy = { { 22 } }, requiredRaces = 2 }
QUEST[209] = { name = "Alliance Deadmines (Forever mask)", questLevel = 55, requiredLevel = 50, zoneOrSort = 1581, startedBy = { { 21 } }, finishedBy = { { 21 } }, requiredRaces = 4294967373 }
QUEST[210] = { name = "Horde Deadmines (Forever mask)", questLevel = 20, requiredLevel = 15, zoneOrSort = 1581, startedBy = { { 22 } }, finishedBy = { { 22 } }, requiredRaces = 8589934770 }
QUEST[207] = { name = "Mapping the Way Forward", questLevel = 60, requiredLevel = 55, zoneOrSort = 16985, startedBy = { { 21 } }, finishedBy = { { 21 } } }
QUEST[208] = { name = "Important Heirlooms", questLevel = 15, requiredLevel = 10, zoneOrSort = 16919, startedBy = { { 21 } }, finishedBy = { { 21 } } }
QUEST[300] = { name = "Rocknot's Ale", questLevel = 1, requiredLevel = 42, zoneOrSort = 1584, startedBy = { { 21 } }, finishedBy = { { 21 } } }
QUEST[3907] = { name = "Disharmony of Fire", questLevel = 56, requiredLevel = 48, zoneOrSort = 1584, startedBy = { { 21 } }, finishedBy = { { 21 } } }
QUEST[3906] = { name = "Disharmony of Flame", questLevel = 52, requiredLevel = 48, zoneOrSort = 25, startedBy = { { 21 } }, finishedBy = { { 21 } } }
QUEST[4701] = { name = "Put Her Down", questLevel = 59, requiredLevel = 55, zoneOrSort = 1583, startedBy = { { 21 } }, finishedBy = { { 21 } } }
QUEST[4903] = { name = "Warlord's Command", questLevel = 60, requiredLevel = 55, zoneOrSort = 1583, startedBy = { { 21 } }, finishedBy = { { 21 } } }
QUEST[5089] = { name = "General Drakkisath's Command", questLevel = 60, requiredLevel = 55, zoneOrSort = 1583, startedBy = { { 21 } }, finishedBy = { { 21 } } }
QUEST[4734] = { name = "Egg Freezing", questLevel = 60, requiredLevel = 57, zoneOrSort = 1583, startedBy = { { 21 } }, finishedBy = { { 21 } } }
QUEST[95250] = { name = "Abominable Creatures", questLevel = 21, requiredLevel = 18, zoneOrSort = 153, startedBy = { { 21 } }, finishedBy = { { 21 } }, requiredRaces = 4294967373 }
QUEST[95195] = { name = "Bloodied Insignia", questLevel = 22, requiredLevel = 18, zoneOrSort = 153, startedBy = { { 21 } }, finishedBy = { { 21 } }, requiredRaces = 4294967373 }
QUEST[98423] = { name = "The Treaty of Understanding", questLevel = 16, requiredLevel = 13, zoneOrSort = 1, startedBy = { { 21 } }, finishedBy = { { 21 } } }
QUEST[9053] = { name = "A Better Ingredient", questLevel = 52, requiredLevel = 50, zoneOrSort = -263, startedBy = { { 21 } }, finishedBy = { { 21 } }, requiredClasses = 1024 }
QUEST[8425] = { name = "Voodoo Feathers", questLevel = 52, requiredLevel = 50, zoneOrSort = -81, startedBy = { { 21 } }, finishedBy = { { 21 } }, requiredClasses = 1 }
QUEST[7581] = { name = "The Prison's Bindings", questLevel = 60, requiredLevel = 60, zoneOrSort = 10025, startedBy = { { 21 } }, finishedBy = { { 21 } } }
QUEST[1940] = { name = "Somewhere in Ruins of Lordaeron (outdoor)", questLevel = 10, requiredLevel = 5, zoneOrSort = 85, startedBy = { { 21 } }, finishedBy = { { 21 } } }
QUEST[206] = { name = "Underground Assault", questLevel = 30, requiredLevel = 25, zoneOrSort = 1581, startedBy = { { 21 } }, finishedBy = { { 21 } } }
]]
src = src:gsub("local DB = {", function() return extra .. "local DB = {" end, 1)
src = src:gsub("local ZoneDB = { GetUiMapIdByAreaId = function%(_, a%) return 1453 end }", function() return [[
local DUNGEONS = { [1581] = { "The Deadmines", nil, nil, { [12] = { { 42, 71 } } } }, [1583] = { "Blackrock Spire", nil, 51, { [51] = { { 34.8, 85.3 } } } }, [1584] = { "Blackrock Depths", nil, 51, { [51] = { { 34.8, 85.3 } } } }, [1477] = { "The Temple of Atal'Hakkar", nil, 8, { [8] = { { 69.9, 53.5 } } } }, [2557] = { "Dire Maul", nil, 357, { [357] = { { 59, 45 } } } }, [10025] = { "Dire Maul", nil, 357, { [357] = { { 60, 30 } } } } }
local ZoneDB = { GetUiMapIdByAreaId = function(_, a) if a == 1581 then return 291 end return 1453 end,
  GetDungeons = function() return DUNGEONS end,
  IsDungeonZone = function(a) return DUNGEONS[a] ~= nil end,
  GetParentZoneId = function() return nil end,
  GetDungeonLocation = function(_, a) return DUNGEONS[a] and DUNGEONS[a][4] end,
  GetLocalizedDungeonName = function(_, a) return DUNGEONS[a] and DUNGEONS[a][1] end }
]] end, 1)
assert(src:find("GetDungeons"), "zone mock not injected")
assert(loadstring(src))()
local ns = TwizQuest
ns.db.closest = false   -- this test checks the waypoint hand-over on the XP-rate route (1.27.1 builds closest-first from every quest)
local L = function(s) SIM.log[#SIM.log + 1] = s end
-- the dungeon map (291) is another instance: no distance from Elwynn
local HBD = LibStub("HereBeDragons-2.0")
local realW = HBD.GetWorldCoordinatesFromZone
HBD.GetWorldCoordinatesFromZone = function(self, x, y, map) if map == 291 then return x * 1000, y * 1000, 36 end return realW(self, x, y, map) end
C_Map.GetAreaInfo = function(a) return ({ [12] = "Elwynn Forest", [40] = "Westfall", [1581] = "The Deadmines", [1583] = "Blackrock Spire", [1584] = "Blackrock Depths" })[a] end
UnitRace = function() return "Human", "Human", 1 end
UnitClass = function() return "Druid", "DRUID", 11 end
-- a bit.band that, like the game's, can't handle masks above 2^31 (TwizQuest must not rely on it)
bit = { band = function(a, b) if a >= 2 ^ 31 or b >= 2 ^ 31 then return 0 end local r, m = 0, 1; while a > 0 and b > 0 do if a % 2 == 1 and b % 2 == 1 then r = r + m end; a, b, m = math.floor(a / 2), math.floor(b / 2), m * 2 end; return r end }
local _unusedBand = { band = function(a, b) local r, m = 0, 1; while a > 0 and b > 0 do if a % 2 == 1 and b % 2 == 1 then r = r + m end; a, b, m = math.floor(a / 2), math.floor(b / 2), m * 2 end; return r end }
local done, log = {}, {}
C_QuestLog.IsQuestFlaggedCompleted = function(id) return done[id] or false end
C_QuestLog.GetLogIndexForQuestID = function(id) return log[id] and 1 or nil end
C_QuestLog.IsComplete = function(id) return log[id] == "complete" end
C_QuestLog.GetQuestObjectives = function(id) return log[id] and { { text = "Red Silk Bandana: 4/10", finished = false } } or {} end
local DB = QuestieLoader:ImportModule("QuestieDB")
DB.IsDoable = function(id)
  if done[id] or log[id] then return false end
  if id == 202 then return done[201] or false end
  if id == 203 then return false end
  return true
end
local ways = {}
local live = {}   -- waypoints currently on the map
TomTom = { AddWaypoint = function(_, map, x, y, o) ways[#ways + 1] = o.title; live[#ways] = o.title; return #ways end,
  RemoveWaypoint = function(_, uid) live[uid] = nil end }
local function onMap() local t = {}; for _, v in pairs(live) do t[#t + 1] = v end; table.sort(t); return table.concat(t, " | ") end
SIM.level = 20
SIM.Advance(2)

local G = ns.DungeonGuide
G.BuildIndex()
local by = {}
for _, d in ipairs(G.List(true)) do by[d.name] = d end
local names = {}
for n, d in pairs(by) do names[#names + 1] = n .. " x" .. d.total end
table.sort(names); L("dungeons: " .. table.concat(names, " | "))
assert(by["Ruins of Lordaeron"] and by["Ruins of Lordaeron"].total == 2, "Ruins of Lordaeron lists its quests filed under the outdoor ruins")
assert(by["The Hall of Thanes"] and by["The Hall of Thanes"].total == 2, "Hall of Thanes gets The Treaty of Understanding")
assert(by["The Temple of Atal'Hakkar"] and by["The Temple of Atal'Hakkar"].total == 1, "druid sees A Better Ingredient, not the warrior quest")
local dm = 0
for _, d in ipairs(G.List(true)) do if d.name == "Dire Maul" then dm = dm + 1; assert(d.area == 2557, "Dire Maul's wing quests file under Dire Maul") end end
assert(dm == 1, "one Dire Maul entry, not one per wing")
L("ok")
