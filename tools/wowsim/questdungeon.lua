-- TwizQuest 1.23.0: dungeon guide (1.26.0: WoW Forever's new dungeons)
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
QUEST[206] = { name = "Underground Assault", questLevel = 30, requiredLevel = 25, zoneOrSort = 1581, startedBy = { { 21 } }, finishedBy = { { 21 } } }
]]
src = src:gsub("local DB = {", function() return extra .. "local DB = {" end, 1)
src = src:gsub("local ZoneDB = { GetUiMapIdByAreaId = function%(_, a%) return 1453 end }", function() return [[
local DUNGEONS = { [1581] = { "The Deadmines", nil, nil, { [12] = { { 42, 71 } } } } }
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
C_Map.GetAreaInfo = function(a) return ({ [12] = "Elwynn Forest", [40] = "Westfall", [1581] = "The Deadmines" })[a] end
UnitRace = function() return "Human", "Human", 1 end
UnitClass = function() return "Hunter", "HUNTER", 3 end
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

-- index: Deadmines has its quests for a human, not the Horde one
local G = ns.DungeonGuide
ns.Replan(); SIM.Advance(10)
L("route waypoint before the guide: " .. onMap()); assert(onMap():find("Kobold"))
G.BuildIndex()
local list = G.List(true)
local dm
for _, d in ipairs(list) do if d.area == 1581 then dm = d end end
L("dungeons: " .. #list .. " - " .. dm.name .. " (" .. dm.lo .. "-" .. dm.hi .. ") " .. dm.total .. " quests")
-- 1.26.1: the Forever-size Alliance mask (2^32 + 77) counts for a human, the Horde one (2^33 + 178) doesn't
assert(#list == 3 and dm.total == 5, "human sees 5 Deadmines quests (not the Horde ones): " .. dm.total)
-- chains: Defias Brotherhood I -> II -> Unsent Letter, shown once
local chains = G.Chains(1581)
for _, c in ipairs(chains) do
  local t = {}; for _, id in ipairs(c.steps) do t[#t + 1] = id end
  L("chain " .. c.root .. ": " .. table.concat(t, " > "))
end
local found
for _, c in ipairs(chains) do if table.concat(c.steps, ">") == "201>202>203" then found = true end end
local dbg = {}; for _, c in ipairs(chains) do dbg[#dbg+1] = table.concat(c.steps, ">") end; assert(found and #chains == 5, "chains: " .. table.concat(dbg, " | "))
-- open the window
-- 1.30.0: auto waypoint starts off - the guide never moves your arrow by itself
assert(ns.db.dungeonAutoWay2 == nil)
local before0 = #ways
SlashCmdList.QUESTROUTE("dungeon deadmines"); SIM.Advance(3)
local moved = 0; for i = before0 + 1, #ways do if not ways[i]:find("Kobold") then moved = moved + 1 end end
assert(moved == 0, "auto off by default: " .. table.concat(ways, " | ")); L("default: auto waypoint off")
TwizQuestDungeonFrame:Hide(); if TwizQuestDungeonFrame:GetScript("OnHide") then TwizQuestDungeonFrame:GetScript("OnHide")(TwizQuestDungeonFrame) end
ns.db.dungeonAutoWay2 = true
SlashCmdList.QUESTROUTE("dungeon deadmines")
local fr = TwizQuestDungeonFrame
assert(fr and fr:IsShown())
local function nextLine() return (fr.next:GetText() or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|T.-|t", "") end
L("next: " .. nextLine())
assert(nextLine():find("Pick up") and ways[#ways]:find("Pick up"), "first: pick up the nearest quest, waypoint set")
L("on the map with the guide open: " .. onMap())
assert(onMap() == "Pick up: Red Silk Bandanas", "only the guide's waypoint is left on the map")
-- the minimap line points at the guide's step
local lt = G.LineTarget(); assert(lt and lt.who == "Gryan Stoutmantle"); L("minimap line -> " .. lt.who)
-- accept Red Silk, make it complete -> turn in comes first
log[200] = "complete"; SIM.Fire("QUEST_LOG_UPDATE"); SIM.Advance(1)
L("next: " .. nextLine()); assert(nextLine():find("Turn in Red Silk Bandanas"))
L("waypoint: " .. ways[#ways]); assert(ways[#ways] == "Turn in: Red Silk Bandanas")
-- turn it in, take the others; only dungeon work left -> head to the entrance
log[200] = nil; done[200] = true; log[201] = "doing"; log[204] = "doing"
SIM.Fire("QUEST_TURNED_IN"); SIM.Advance(1)
L("next: " .. nextLine()); assert(nextLine():find("Go do") and nextLine():find("entrance"))
-- rows show done / doing / later / level
local texts = {}
local i = 1
for _, r in ipairs(G.Rows()) do if r:IsShown() and r.text then texts[#texts + 1] = r.text:GetText():gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|T.-|t", "") end end
for _, t in ipairs(texts) do L("  row: " .. t) end
local all = table.concat(texts, "\n")
assert(all:find("Red Silk Bandanas %[17%] %- done") and all:find("Do The Defias Brotherhood") and all:find("At level 25: Underground Assault")
  and all:find("from the item #9000"), "row states:\n" .. all)
-- auto waypoint off: no new waypoint on change
local n = #ways
ns.db.dungeonAutoWay2 = false
log[201] = "complete"; SIM.Fire("QUEST_LOG_UPDATE"); SIM.Advance(1)
local guideWays = 0; for i = n + 1, #ways do if not ways[i]:find("Kobold") then guideWays = guideWays + 1 end end
assert(guideWays == 0, "auto off: guide moved the waypoint: " .. table.concat(ways, " | ")); L("auto off: waypoint stays")
local before = #ways
fr.way:Click(); assert(#ways == before + 1 and ways[#ways]:find("Turn in"), ways[#ways]); L("button: " .. ways[#ways])
-- while the guide steers the arrow, the main route's automatic waypoint stays off it
ns.db.dungeonAutoWay2 = true; SIM.Fire("QUEST_LOG_UPDATE"); SIM.Advance(1)
before = #ways
ns.Replan(); SIM.Advance(10)
local kob = 0; for i = before + 1, #ways do if ways[i]:find("Kobold") then kob = kob + 1 end end
assert(kob == 0, "main route took the arrow"); L("guide open: main route leaves the waypoint alone")
fr:Hide(); fr:GetScript("OnHide")(fr) -- the mock doesn't fire OnHide itself
L("guide closed, on the map: " .. onMap()); assert(onMap():find("Kobold") and not onMap():find("Turn in"), "after close: " .. onMap() .. " auto=" .. tostring(ns.db.autoWay) .. " plan=" .. tostring(ns._plan() and ns._plan().route[1] and ns._plan().route[1].q.name))
assert(G.LineTarget() == nil)
ns.Replan(); SIM.Advance(10)
kob = 0; for i = before + 1, #ways do if ways[i]:find("Kobold") then kob = kob + 1 end end
L("guide closed: main route waypoints again (" .. kob .. ")")

-- 1.26.0: Forever's new dungeons - the Hall of Thanes listed even though this Questie mock doesn't
-- know it as a dungeon, and the Shaper's Terrace quests Questie files under Un'Goro's 16985
do
  local G = ns.DungeonGuide
  local idx, zidx = G.BuildIndex()
  local function has(t, id) for _, v in ipairs(t or {}) do if v == id then return true end end end
  assert(has(idx[16667], 207), "Shaper's Terrace quest under the dungeon")
  assert(has(idx[16919], 208), "Hall of Thanes quest under the dungeon")
  assert(not zidx[16985] and not zidx[16919], "not in the zone guide")
  local names = {}
  for _, d in ipairs(G.List(true, "dungeon")) do names[#names + 1] = d.name end
  L("dungeons: " .. table.concat(names, ", "))
  local all = table.concat(names, "|")
  assert(all:find("The Shaper's Terrace", 1, true) and all:find("The Hall of Thanes", 1, true), all)
end
-- 1.26.2: /tq dungeon check runs
SlashCmdList.QUESTROUTE("dungeon check")
local saw
for _, l in ipairs(SIM.log) do if l:find("Krol'dok Stronghold:") then saw = true end end
assert(saw, "check printed")
