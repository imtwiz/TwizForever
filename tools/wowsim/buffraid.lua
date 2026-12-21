-- TwizBuff 1.7.2: in a raid the game can hide aura names - never spam-buff yourself
local L = function(s) SIM.log[#SIM.log + 1] = s end
SIM.class = "DRUID"
local units = {
  player = { name = "Kitty", class = "DRUID", auras = { "Mark of the Wild" } },
  raid1  = { name = "Kitty", class = "DRUID", auras = { "Mark of the Wild" }, same = "player" },
  raid2  = { name = "Bob", class = "WARRIOR", auras = { "Battle Shout" } },
  raid3  = { name = "Sue", class = "MAGE", auras = { "Mark of the Wild" } },
}
UnitIsUnit = function(a, b) return a == b end
UnitExists = function(u) return units[u] ~= nil end
UnitGUID = function(u) local x = units[u] if not x then return nil end return "GUID-" .. x.name end
UnitName = function(u) return units[u] and units[u].name end
UnitClass = function(u) local x = units[u or "player"] return x.class:lower(), x.class end
UnitPowerType = function(u) return 0 end
UnitIsConnected = function() return true end
UnitIsDeadOrGhost = function() return false end
UnitIsPlayer = function(u) return units[u] ~= nil end
UnitIsFriend = function() return true end
UnitIsVisible = function() return true end
IsInRaid = function() return true end
GetNumGroupMembers = function() return 3 end
-- the raid hides every aura name: each comes back as a secret value
local SECRET = setmetatable({}, { __tostring = function() return "<secret>" end })
issecretvalue = function(v) return v == SECRET end
C_UnitAuras = {
  GetAuraDataByIndex = function(u, i) local x = units[u]; if x and x.auras[i] then return { name = SECRET } end end,
  GetAuraDataBySpellName = function(u, name) local x = units[u]; for _, a in ipairs(x and x.auras or {}) do if a == name then return { name = SECRET } end end end,
}
C_Spell = C_Spell or {}
IsPlayerSpell = function(id) return id == 1126 end
RAID_CLASS_COLORS = {}
C_Spell.GetSpellInfo = function(n) if n == "Mark of the Wild" then return { name = n, spellID = 1126 } end end
C_Spell.IsSpellInRange = function() return true end
C_Spell.IsSpellUsable = function() return true end
local NS = SIM.LoadAddon(REPO .. "/TwizBuff", "TwizBuff")
SIM.Fire("ADDON_LOADED", "TwizBuff"); SIM.Fire("PLAYER_LOGIN"); SIM.Advance(1)
local miss = NS.Missing()
local who = {}
for _, m in ipairs(miss) do who[#who + 1] = m.name end
L("missing: " .. table.concat(who, ", "))
assert(#miss == 1 and miss[1].name == "Bob", "only Bob needs it - not you (hidden names read by spell name)")
-- and even if the game says nothing at all, the same buff isn't picked again right after casting it
NS.NoteCast("raid2", "motw")
assert(#NS.Missing() == 0, "just cast on Bob: skipped for a few seconds")
SIM.Advance(9)
assert(#NS.Missing() == 1, "back after 8 s if he still lacks it")
-- nothing readable at all: skip rather than cast blind
C_UnitAuras.GetAuraDataBySpellName = function() error("secret") end
assert(#NS.Missing() == 0, "can't tell: don't spam")
-- a nameplate of a raid member becomes their raid slot, and the line only fires if they're there
units.nameplate5 = { name = "Bob", class = "WARRIOR", auras = { "Battle Shout" } }
UnitIsUnit = function(a, b) local x, y = units[a], units[b]; return a == b or (x and y and x.name == y.name) or false end
local line = NS.CastLine("Mark of the Wild", "nameplate5", 1)
L("cast line: " .. line)
assert(line:find("@raid2,exists,help,nodead"), "stable raid token + guard")
-- hidden GUIDs and a hidden UnitIsUnit answer must not break anything
UnitGUID = function() return SECRET end
UnitIsUnit = function() return SECRET end
NS.NoteCast("raid2", "motw")
assert(type(NS.Missing()) == "table", "Missing still works with hidden GUIDs")
local l2 = NS.CastLine("Mark of the Wild", "nameplate5", 1)
assert(l2:find("@nameplate5,exists"), "no raid slot found, but no error")
NS.Update(); SIM.Advance(0.5)
L("ok")
