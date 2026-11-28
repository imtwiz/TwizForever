-- TwizQuest 1.22.0: drop unfinished quests (keeping dungeon/class), drop unfinished dungeon quests only
local f = io.open(REPO .. "/tools/wowsim/quest.lua"); local src = f:read("*a"); f:close()
src = src:sub(1, src:find("%-%- 1%) fresh plan") - 1)
assert(loadstring(src))()
local ns = TwizQuest
local L = function(s) SIM.log[#SIM.log + 1] = s end

-- a quest log: 1 normal unfinished, 2 normal finished, 3 dungeon unfinished, 4 dungeon finished,
-- 5 class unfinished, 6 raid unfinished
SIM.quests = {
  { questID = 9001, title = "Wolves" }, { questID = 9002, title = "Done Normal" },
  { questID = 9003, title = "Deadmines" }, { questID = 9004, title = "Done Deadmines" },
  { questID = 9005, title = "Class Quest" }, { questID = 9006, title = "Raid" },
}
local done = { [9002] = true, [9004] = true }
C_QuestLog.IsComplete = function(id) return done[id] or false end
C_QuestLog.GetQuestTagInfo = function(id)
  if id == 9003 or id == 9004 then return { tagID = 81 } end
  if id == 9006 then return { tagID = 62 } end
  if id == 9005 then return { tagID = 21 } end
end
local B = ns.Bridge and ns.Bridge(); if B and B.DB then B.DB.IsDungeonQuest = nil; B.DB.IsRaidQuest = nil end
ns.KeepAllQuests = function() return false end
local abandoned = {}
local sel
C_QuestLog.SetSelectedQuest = function(id) sel = id end
C_QuestLog.AbandonQuest = function() abandoned[#abandoned + 1] = sel end
ns.Replan = function() end

local function ids(mode) local t = ns.DropList(mode); table.sort(t); return table.concat(t, ",") end
L("incomplete -> " .. ids("incomplete")); assert(ids("incomplete") == "9001")
L("dungeon    -> " .. ids("dungeon")); assert(ids("dungeon") == "9003,9006")
L("all        -> " .. ids("all")); assert(ids("all") == "9001,9002")
L("everything -> " .. ids(true)); assert(ids(true) == "9001,9002,9003,9004,9005,9006")

-- the command asks first, then the popup's Yes abandons exactly that list
SIM.popup = nil
SlashCmdList.QUESTROUTE("dropunfinished"); assert(SIM.popup == "TWIZQUEST_ABANDON_ALL"); L("dropunfinished asks first")
StaticPopupDialogs.TWIZQUEST_ABANDON_ALL.OnAccept(nil, "incomplete")
L("abandoned: " .. table.concat(abandoned, ",")); assert(#abandoned == 1 and abandoned[1] == 9001)
abandoned = {}
SIM.popup = nil
SlashCmdList.QUESTROUTE("dropdungeons"); assert(SIM.popup == "TWIZQUEST_ABANDON_ALL")
StaticPopupDialogs.TWIZQUEST_ABANDON_ALL.OnAccept(nil, "dungeon")
table.sort(abandoned); L("abandoned: " .. table.concat(abandoned, ",")); assert(table.concat(abandoned, ",") == "9003,9006")
-- refuses while synced
ns.KeepAllQuests = function() return true end
abandoned = {}; SIM.popup = nil
SlashCmdList.QUESTROUTE("dropdungeons"); assert(SIM.popup == nil and #abandoned == 0); L("synced: refused")
-- nothing to drop
ns.KeepAllQuests = function() return false end
SIM.quests = { { questID = 9002, title = "Done Normal" } }
SIM.popup = nil; SlashCmdList.QUESTROUTE("dropunfinished"); assert(SIM.popup == nil); L("nothing unfinished: no popup")
