-- TwizAH 2.6.0: leaving-town check (gear, ammo, food, drink, class reagents, bag space)
local L = function(s) SIM.log[#SIM.log + 1] = s end
SIM.items[2512] = { name = "Rough Arrow", vendor = 1, classID = 6 }
SIM.items[4540] = { name = "Tough Hunk of Bread", vendor = 1, classID = 0, subID = 5, spell = "Food" }
SIM.items[159] = { name = "Refreshing Spring Water", vendor = 1, classID = 0, subID = 5, spell = "Drink" }
SIM.items[17026] = { name = "Wild Thornroot", vendor = 1, classID = 5 }
C_Item.GetItemSpell = function(id) return SIM.items[id] and SIM.items[id].spell end
local warns, sounds = {}, 0
RaidNotice_AddMessage = function(_, t) warns[#warns + 1] = t end
RaidWarningFrame, ChatTypeInfo = {}, { RAID_WARNING = {} }
PlaySound = function() sounds = sounds + 1 end
SOUNDKIT = { RAID_WARNING = 8959 }
SIM.class = "DRUID"
SIM.resting = true
local ns = SIM.LoadAddon(REPO .. "/TwizAH", "TwizAH")
SIM.Fire("ADDON_LOADED", "TwizAH"); SIM.Fire("PLAYER_LOGIN"); SIM.Fire("PLAYER_ENTERING_WORLD"); SIM.Advance(2)
local function Leave() SIM.resting = false; SIM.Fire("PLAYER_UPDATE_RESTING"); SIM.Advance(3) end
local function Enter() SIM.resting = true; SIM.Fire("PLAYER_UPDATE_RESTING"); SIM.Advance(1) end
-- all good: nothing said
SIM.durability = { [1] = { 40, 60 }, [5] = { 90, 100 } }
SIM.PutInBags(4540, 20); SIM.PutInBags(159, 20); SIM.PutInBags(17026, 10)
local p = ns.ReadyProblems(); L("ready: " .. #p .. " problems " .. table.concat(p, "; "))
assert(#p == 0, "ready")
Leave(); assert(#warns == 0 and sounds == 0, "nothing to say")
Enter()
-- worn chest, low water, low thornroot
SIM.durability[5] = { 60, 100 }
SIM.bags = {}; SIM.PutInBags(4540, 20); SIM.PutInBags(159, 4); SIM.PutInBags(17026, 2)
Leave()
L("warn: " .. tostring(warns[1]))
p = ns.ReadyProblems(); L("problems: " .. table.concat(p, "; "))
assert(#warns == 1 and sounds == 1, "warned once")
local all = table.concat(p, "|")
assert(all:find("chest at 60%%") and all:find("drink low: 4") and all:find("low: 2") and not all:find("food low"), "right problems")
-- ran out of thornroot entirely: still warned (seen before)
SIM.bags = {}; SIM.PutInBags(4540, 20); SIM.PutInBags(159, 20)
p = ns.ReadyProblems(); assert(table.concat(p, "|"):find("low: 0"), "reagent run out")
-- warrior: no drink warning; hunter: ammo
SIM.class = "WARRIOR"; SIM.bags = {}; SIM.PutInBags(4540, 20)
SIM.durability = {}
ns.db.readySeen = {}
p = ns.ReadyProblems(); assert(#p == 0, "warrior: no drink needed: " .. table.concat(p, ";"))
SIM.class = "HUNTER"; SIM.equipped = SIM.equipped or {}
GetInventoryItemID = function(_, s) if s == 18 then return 2504 end end
SIM.PutInBags(2512, 200); SIM.PutInBags(159, 20)
p = ns.ReadyProblems(); L("hunter: " .. table.concat(p, "; ")); assert(table.concat(p, "|"):find("ammo low: 200"), "ammo")
-- off
Enter(); warns = {}; SlashCmdList.DEPOSITWISE("ready off"); Leave(); assert(#warns == 0, "off")
SlashCmdList.DEPOSITWISE("ready on"); SlashCmdList.DEPOSITWISE("ready")
L("ok")
