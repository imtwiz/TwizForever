-- TwizQuest 1.24.0: zone guide (1.25.0: sorted by distance)
local f = io.open(REPO .. "/tools/wowsim/quest.lua"); local src = f:read("*a"); f:close()
src = src:sub(1, src:find("%-%- 1%) fresh plan") - 1)
local extra = [[
for _, id in ipairs({ 100, 101, 102, 103 }) do QUEST[id].zoneOrSort = 12 end
QUEST[110] = { name = "Report to Goldshire", questLevel = 18, requiredLevel = 14, zoneOrSort = 12, startedBy = { { 1 } }, finishedBy = { { 2 } }, nextQuestInChain = 111 }
QUEST[111] = { name = "Goldshire Business", questLevel = 19, requiredLevel = 14, zoneOrSort = 12, startedBy = { { 2 } }, finishedBy = { { 2 } }, preQuestSingle = { 110 },
               objectives = { { { 11, "Defias Thug slain" } } } }
QUEST[113] = { name = "Far Thug Hunt", questLevel = 15, requiredLevel = 10, zoneOrSort = 12, startedBy = { { 11 } }, finishedBy = { { 11 } } }
QUEST[112] = { name = "Westfall Thing", questLevel = 19, requiredLevel = 14, zoneOrSort = 40, startedBy = { { 1 } }, finishedBy = { { 1 } } }
]]
src = src:gsub("local DB = {", function() return extra .. "local DB = {" end, 1)
src = src:gsub("local ZoneDB = { GetUiMapIdByAreaId = function%(_, a%) return 1453 end }", function() return [[
local ZoneDB = { GetUiMapIdByAreaId = function(_, a) return 1453 end,
  GetDungeons = function() return {} end, IsDungeonZone = function() return false end,
  GetParentZoneId = function() return nil end, GetDungeonLocation = function() return nil end,
  GetLocalizedDungeonName = function() return nil end,
  GetAreaIdByUiMapId = function(_, m) if m == 1453 then return 12 end end }
]] end, 1)
assert(loadstring(src))()
local ns = TwizQuest
local L = function(s) SIM.log[#SIM.log + 1] = s end
C_Map.GetAreaInfo = function(a) return ({ [12] = "Elwynn Forest", [40] = "Westfall" })[a] end
C_Map.GetBestMapForUnit = function() return 1453 end
UnitRace = function() return "Human", "Human", 1 end
UnitClass = function() return "Hunter", "HUNTER", 3 end
local done, log, objdone = {}, {}, {}
C_QuestLog.IsQuestFlaggedCompleted = function(id) return done[id] or false end
C_QuestLog.GetLogIndexForQuestID = function(id) return log[id] and 1 or nil end
C_QuestLog.IsComplete = function(id) return log[id] == "complete" end
C_QuestLog.GetQuestObjectives = function(id) return log[id] and { { text = "Defias Thug slain: 1/8", finished = objdone[id] or false } } or {} end
local DB = QuestieLoader:ImportModule("QuestieDB")
DB.IsDoable = function(id)
  if done[id] or log[id] then return false end
  if id == 111 then return done[110] or false end
  return true
end
local ways, live = {}, {}
TomTom = { AddWaypoint = function(_, map, x, y, o) ways[#ways + 1] = o.title; live[#ways] = o.title; return #ways end,
  RemoveWaypoint = function(_, uid) live[uid] = nil end }
SIM.level = 20
SIM.Advance(2)

local Z = ns.ZoneGuide
local list = Z.List(true, "zone")
local names = {}; for _, d in ipairs(list) do names[#names + 1] = d.name .. ":" .. d.total end
L("zones: " .. table.concat(names, ", "))
assert(#list == 2, "Elwynn and Westfall")
-- opens on the zone you're in
ns.db.zoneAutoWay2 = true
SlashCmdList.QUESTROUTE("zone")
local fr = TwizQuestZoneFrame
assert(fr and fr:IsShown() and ns.db.zonePick == 12, "opened: fr=" .. tostring(fr) .. " shown=" .. tostring(fr and fr:IsShown()) .. " pick=" .. tostring(ns.db.zonePick) .. " cur=" .. tostring(ns.DungeonGuide.CurrentArea()))
local function plain(t) return (t or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|T.-|t", "") end
L("pick: " .. plain(fr.pick:GetText()))
L("next: " .. plain(fr.next:GetText()))
L("counts: " .. plain(fr.counts:GetText()))
assert(plain(fr.next:GetText()):find("Pick up"))
assert(plain(fr.counts:GetText()):find("0 done") and plain(fr.counts:GetText()):find("to pick up"))
-- chain shown: Report to Goldshire > Goldshire Business
local rowsText = {}
for _, r in ipairs(Z.Rows()) do if r:IsShown() then rowsText[#rowsText + 1] = plain(r.text:GetText()) end end
local all = table.concat(rowsText, "\n")
assert(all:find("Pick up Report to Goldshire") and all:find("Then: Goldshire Business"), all)
-- 1.25.0: chains sorted closest first, yards on each chain line
local yds = {}
for _, t in ipairs(rowsText) do
  local d = t:match("^[^ ].-  · (%d+) yd$"); if d then yds[#yds + 1] = tonumber(d) end
end
L("chain distances: " .. table.concat(yds, ", "))
assert(#yds >= 2 and yds[#yds] > 0, "distances on chain lines:\n" .. all)
local farAt, nearAt = all:find("Far Thug Hunt", 1, true), all:find("Old Gray Errand", 1, true)
assert(farAt and nearAt and nearAt < farAt, "far chain after near ones:\n" .. all)
for i = 2, #yds do assert(yds[i - 1] <= yds[i], "sorted by distance:\n" .. all) end
-- 1.30.0: walking around doesn't reshuffle the list or scroll it; distances update in place
local function order() local t = {}; for _, r in ipairs(Z.Rows()) do if r:IsShown() then local x = plain(r.text:GetText()); x = x:match("^ (.-) from ") or x:gsub("%s*· %d+ yd$", ""); t[#t + 1] = x end end; return table.concat(t, "\n") end
local before = order()
fr.scroll.__vrange = 200; fr.scroll:SetVerticalScroll(120)
local opx, opy = SIM.px, SIM.py
SIM.px, SIM.py = -5000, 9000          -- now the far chain is the nearest
fr:GetScript("OnUpdate")(fr, 3)
assert(order() == before, "rows moved on the 2s tick:\nBEFORE\n" .. before .. "\nAFTER\n" .. order())
assert(fr.scroll:GetVerticalScroll() == 120, "scroll kept: " .. tostring(fr.scroll:GetVerticalScroll()))
L("moved: list order and scroll position kept")
SIM.px, SIM.py = opx, opy
fr:GetScript("OnUpdate")(fr, 3)
-- take Goldshire Business (doing): NEXT shows the nearest Defias Thug spot, waypoint there
done[110] = true; log[111] = "doing"
for _, id in ipairs({ 100, 101, 102, 103, 113 }) do done[id] = true end
SIM.Fire("QUEST_ACCEPTED"); SIM.Advance(1)
L("next: " .. plain(fr.next:GetText()))
assert(plain(fr.next:GetText()):find("Go do Goldshire Business %- head to Defias Thug"), plain(fr.next:GetText()))
L("waypoint: " .. ways[#ways]); assert(ways[#ways] == "Do: Goldshire Business")
rowsText = {}
for _, r in ipairs(Z.Rows()) do if r:IsShown() then rowsText[#rowsText + 1] = plain(r.text:GetText()) end end
for _, t in ipairs(rowsText) do L("  row: " .. t) end
assert(table.concat(rowsText, "\n"):find("Do Goldshire Business %[19%]: Defias Thug slain: 1/8 %- Defias Thug, Elwynn Forest"))
-- objectives done -> turn in
log[111] = "complete"; objdone[111] = true
SIM.Fire("QUEST_LOG_UPDATE"); SIM.Advance(1)
L("next: " .. plain(fr.next:GetText())); assert(plain(fr.next:GetText()):find("Turn in Goldshire Business at Brother Danil"))
L("counts: " .. plain(fr.counts:GetText()))
-- only one guide at a time; the dungeon guide closes the zone guide
SlashCmdList.QUESTROUTE("dungeon")
assert(not fr:IsShown()); L("dungeon guide opened: zone guide closed")
-- /tq zone westfall
SlashCmdList.QUESTROUTE("zone westfall")
assert(fr:IsShown() and ns.db.zonePick == 40); L("by name: " .. plain(fr.pick:GetText()))
