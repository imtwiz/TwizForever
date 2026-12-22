-- Twiz performance pass: other units' aura / cast spam doesn't reach handlers that only use yours,
-- and TwizBuff doesn't rescan for every mob's aura (or at all mid-fight)
local L = function(s) SIM.log[#SIM.log + 1] = s end
-- a druid in a party of 3 + a friendly target outside the group
SIM.class = "DRUID"
local units = {
  player = { name = "Kitty", class = "DRUID", power = 0, auras = {} },
  party1 = { name = "Bob", class = "WARRIOR", power = 1, auras = { "Mark of the Wild" } },
  party2 = { name = "Sue", class = "MAGE", power = 0, auras = {} },
  party3 = { name = "Far", class = "PRIEST", power = 0, auras = {}, far = true },
  target = { name = "Stranger", class = "ROGUE", power = 3, auras = {} },
  nameplate1 = { name = "Passerby", class = "PALADIN", power = 0, auras = {} },
  nameplate2 = { name = "Flagged", class = "MAGE", power = 0, auras = {}, pvp = true },
  nameplate3 = { name = "Sue", class = "MAGE", power = 0, auras = {}, same = "party2" },
  nameplate9 = { name = "Defias Thug", class = "WARRIOR", power = 1, auras = {}, mob = true },
}
UnitIsUnit = function(a, b) return a == b end
UnitIsPVP = function(u) return units[u] and units[u].pvp or false end
SIM.cvars = { nameplateShowFriends = "0" }
GetCVar = function(k) return SIM.cvars[k] end
SetCVar = function(k, v) SIM.cvars[k] = tostring(v) end
UnitExists = function(u) return units[u] ~= nil end
UnitGUID = function(u) local x = units[u] if not x then return nil end return "GUID-" .. (x.same and units[x.same].name or x.name) end
UnitName = function(u) return units[u] and units[u].name end
UnitClass = function(u) local x = units[u or "player"] return x.class:lower(), x.class end
UnitPowerType = function(u) return units[u].power end
UnitIsConnected = function() return true end
UnitIsDeadOrGhost = function() return false end
UnitIsPlayer = function(u) return units[u] ~= nil and not units[u].mob end
UnitIsFriend = function(_, u) return not (units[u] and units[u].mob) end
UnitIsVisible = function() return true end
IsInRaid = function() return false end
C_UnitAuras = { GetAuraDataByIndex = function(u, i) local n = units[u] and units[u].auras[i] return n and { name = n } end }
SIM.known = { ["Mark of the Wild"] = 1126, ["Thorns"] = 467 }
C_Spell = C_Spell or {}
C_Spell.GetSpellInfo = function(name) local id = SIM.known[name] return id and { spellID = id, name = name } end
IsPlayerSpell = function(id) for _, v in pairs(SIM.known) do if v == id then return true end end return false end
C_Spell.IsSpellUsable = function(name) return SIM.known[name] ~= nil and (name ~= "Gift of the Wild" or SIM.haveBerries) end
C_Spell.IsSpellInRange = function(name, u) return not units[u].far end
RAID_CLASS_COLORS = {}
local NS = SIM.LoadAddon(REPO .. "/TwizBuff", "TwizBuff")
SIM.Fire("ADDON_LOADED", "TwizBuff"); SIM.Fire("PLAYER_ENTERING_WORLD"); SIM.Advance(1.5)
for _, a in ipairs({ "TwizChef", "TwizWardrobe", "TwizDruid", "TwizHeal", "TwizCraft", "TwizMage", "TwizWarrior", "TwizRogue" }) do
  SIM.LoadAddon(REPO .. "/" .. a, a); SIM.Fire("ADDON_LOADED", a)
end
SIM.Advance(1)
local updates = 0
local real = NS.Update
NS.Update = function(...) updates = updates + 1; return real(...) end
InCombatLockdown = function() return SIM.combat == true end
-- the window's own 1-second refresh, with no events at all
updates = 0; SIM.Advance(2); local base = updates; L("baseline over 2s: " .. base)
updates = 0
-- 1) a mob's aura flickering 200 times: no extra rescans
SIM.handled = 0
for i = 1, 200 do SIM.Fire("UNIT_AURA", "nameplate9") end
SIM.Advance(2)
L(("mob auras: %d handler calls, %d TwizBuff updates"):format(SIM.handled, updates))
assert(updates <= base, "rescanned for a mob's aura: " .. updates .. " vs " .. base)
local mobCalls = SIM.handled
-- 2) other people's casts never reach the player-only cast handlers
SIM.handled = 0
for i = 1, 200 do SIM.Fire("UNIT_SPELLCAST_SUCCEEDED", "nameplate9", "cast-1", 133) end
L(("mob casts: %d handler calls"):format(SIM.handled))
assert(SIM.handled == 0, "a player-only cast handler got a mob's cast")
SIM.handled = 0
SIM.Fire("UNIT_SPELLCAST_SUCCEEDED", "player", "cast-2", 1126)
L(("your cast: %d handler calls"):format(SIM.handled))
assert(SIM.handled >= 3, "your own casts still arrive: " .. SIM.handled)
-- 3) your party's buffs changing 50 times in a second: batched to one rescan
updates = 0
for i = 1, 50 do SIM.Fire("UNIT_AURA", "party1"); SIM.Advance(0.02) end
SIM.Advance(1.5)
L(("party auras x50: %d updates"):format(updates))
assert(updates >= 1 and updates <= 2 + base, "party aura burst: " .. updates)
-- 4) mid-fight nothing is queued; the fight's end refreshes once
updates = 0
SIM.combat = true; SIM.Fire("PLAYER_REGEN_DISABLED")
for i = 1, 50 do SIM.Fire("UNIT_AURA", "party2"); SIM.Fire("GROUP_ROSTER_UPDATE") end
SIM.Advance(2)
local during = updates
SIM.combat = false; SIM.Fire("PLAYER_REGEN_ENABLED"); SIM.Advance(1)
L(("combat: %d updates queued during, %d after"):format(during, updates - during))
assert(during <= 2, "queued updates mid-fight: " .. during)   -- the 1s window ticker may still run
assert(updates - during >= 1, "refreshes when the fight ends")
L("ok")
