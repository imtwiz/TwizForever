-- TwizHeal 1.4: rules instead of Shift/Ctrl (druid)
local L = function(s) SIM.log[#SIM.log + 1] = s end
SIM.class = "DRUID"
local units = {
  player = { name = "Kitty", class = "DRUID", hp = 1000, max = 1000 },
  party1 = { name = "Tank", class = "WARRIOR", hp = 1800, max = 2000 },
  party2 = { name = "Rogue", class = "ROGUE", hp = 1300, max = 1300 },
}
UnitExists = function(u) return units[u] ~= nil end
UnitName = function(u) return units[u] and units[u].name end
UnitClass = function(u) local x = units[u or "player"] return x.class:lower(), x.class end
UnitHealth = function(u) return units[u].hp end
UnitHealthMax = function(u) return units[u].max end
UnitIsConnected = function() return true end
UnitIsDeadOrGhost = function() return false end
UnitIsUnit = function(a, b) return a == b end
UnitCanAssist = function() return true end
UnitInRange = function() return true, true end
UnitGroupRolesAssigned = function() return "NONE" end
UnitThreatSituation = function() return 0 end
UnitPower = function() return 3000 end
SIM.speed = 0
GetUnitSpeed = function() return SIM.speed end
SIM.hots = {}
C_UnitAuras = { GetAuraDataByIndex = function(u, i) local h = SIM.hots[u] and SIM.hots[u][i] if h then return { name = h[1], sourceUnit = "player", expirationTime = GetTime() + h[2] } end end }
IsInRaid = function() return false end
local book = {
  { "Healing Touch", "Rank 1", 5185, "Heals a friendly target for 40 to 55.", 25 },
  { "Healing Touch", "Rank 3", 5188, "Heals a friendly target for 199 to 244.", 110 },
  { "Healing Touch", "Rank 4", 5189, "Heals a friendly target for 406 to 497.", 185 },
  { "Regrowth", "Rank 2", 8938, "Heals a friendly target for 176 to 197 and another 182 over 21 sec.", 164 },
  { "Rejuvenation", "Rank 4", 1430, "Heals the target for 175 damage over 12 sec.", 90 },
}
C_SpellBook = nil
GetNumSpellTabs = function() return 1 end
GetSpellTabInfo = function() return "General", 0, 0, #book end
GetSpellBookItemName = function(i) return book[i][1], book[i][2] end
GetSpellBookItemInfo = function(i) return "SPELL", book[i][3] end
C_Spell = C_Spell or {}
local desc, cost = {}, {}
for _, b in ipairs(book) do desc[b[3]] = b[4]; cost[b[3]] = b[5] end
C_Spell.GetSpellDescription = function(id) return desc[id] end
C_Spell.GetSpellPowerCost = function(id) return { { cost = cost[id] } } end
local NS = SIM.LoadAddon(REPO .. "/TwizHeal", "TwizHeal")
SIM.Fire("ADDON_LOADED", "TwizHeal"); SIM.Fire("PLAYER_ENTERING_WORLD"); SIM.Advance(0.5)
local function txt() return (tostring(TwizHealFrame.next:GetText()):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) end
local function key() return (tostring(TwizHealButton:GetAttribute("macrotext1")):gsub("\n", " || ")) end
SIM.Advance(0.3); L("1 tank 90%, no HoT: " .. txt())
L("   key: " .. key())
SIM.hots.party1 = { { "Rejuvenation", 10 } }; SIM.Advance(0.3); L("2 tank 90%, Rejuv on: " .. txt())
SIM.speed = 7; SIM.Fire("PLAYER_STARTED_MOVING"); L("3 moving: " .. txt())
SIM.speed = 0; SIM.Fire("PLAYER_STOPPED_MOVING")
units.party1.hp = 800; SIM.Advance(0.3); L("4 tank 40%, Rejuv on: " .. txt())
SIM.hots.party1 = { { "Regrowth", 15 } }; SIM.Advance(0.3); L("5 tank 40%, Regrowth on: " .. txt())
units.party1.hp = 2000; SIM.hots.party1 = nil; SIM.Advance(0.3); L("6 everyone full: " .. txt())
units.target = { name = "Stranger", class = "MAGE", hp = 900, max = 1000 }
SIM.Fire("PLAYER_TARGET_CHANGED"); L("7 friendly target 90%: " .. txt())
L("   key: " .. key())
-- secret auras: don't keep re-casting a HoT you can't see
issecretvalue = function(v) return v == "SECRET" end
SIM.hots.target = { { "SECRET", 5 } }
C_UnitAuras.GetAuraDataByIndex = function(u, i) local h = SIM.hots[u] and SIM.hots[u][i] if h then return { name = h[1] == "SECRET" and "SECRET" or h[1], sourceUnit = "player", expirationTime = GetTime() + h[2] } end end
SIM.Advance(0.3); L("8 target auras hidden: " .. txt())
InCombatLockdown = function() return true end; SIM.Fire("PLAYER_REGEN_DISABLED"); SIM.Advance(0.3); L("9 in combat: " .. txt())
local pf = CreateFrame("Button", "CompactPartyFrameMember2")
InCombatLockdown = function() return false end; TwizHeal.ApplyClickCast()
L("alt-click: " .. tostring(pf:GetAttribute("alt-macrotext1")) .. " | alt-right: " .. tostring(pf:GetAttribute("alt-type2")))
local all = key() .. tostring(pf:GetAttribute("alt-macrotext1"))
L("any modifier in key: " .. tostring(all:find("mod:") ~= nil))
-- feedback after a press (1.4.1)
SIM.log2 = {}
local oldprint = print; print = function(m) L("CHAT " .. tostring(m)) end
units.target = nil; SIM.hots = {}
local function press() local f = TwizHealButton.__scripts.PostClick if f then f(TwizHealButton, "LeftButton", true) end end
press(); SIM.Advance(0.3); SIM.Fire("UI_ERROR_MESSAGE", 51, "Out of range."); SIM.Advance(0.5)
press(); SIM.Advance(0.1); SIM.Fire("UNIT_SPELLCAST_START", "player"); SIM.Fire("UI_ERROR_MESSAGE", 52, "Another action is in progress"); SIM.Advance(0.7)
SIM.Advance(1); press(); SIM.Advance(0.8)
SlashCmdList.TWIZHEAL("test")
-- a client that doesn't accept "Spell(Rank N)": labels become plain names
C_Spell.GetSpellInfo = function(n) if n:find("%(") then return nil end return { name = n } end
pcall(NS.ReadRanks); InCombatLockdown = function() return false end; SIM.Advance(0.3)
L("no-rank client key: " .. key())
print = oldprint
-- 1.5.0: party window back, hover a bar + key heals that bar's person (secure enter/leave swap)
L("window shown by default: " .. tostring(TwizHeal.db.shown))
local b2 = TwizHealBar2
L("bar2 heal macro: " .. tostring(b2:GetAttribute("healmacro")):gsub("\n", " || "))
L("bar2 clicks: " .. tostring(b2:GetAttribute("type")) .. " | onenter set: " .. tostring(b2:GetAttribute("_onenter") ~= nil))
TwizHeal.hoverUnit = "party1"; SIM.Advance(0.3)
L("hovering bar2, key: " .. key())
L("window: " .. txt())
TwizHeal.hoverUnit = nil; SIM.Advance(0.3)
L("left bar, key back to: " .. key())
-- 1.5.1: move + resize
TwizHeal.db.width, TwizHeal.db.barH = 300, 30; TwizHeal.Layout()
L(("resized: window %dx%d, bar1 %dx%d"):format(TwizHealFrame:GetWidth(), TwizHealFrame:GetHeight(), TwizHealBar1:GetWidth(), TwizHealBar1:GetHeight()))
-- 1.6.0: no title bar; mana (even in cat form) + energy under each health bar
UnitPowerMax = function(u, t) return t == 0 and 1000 or 100 end
UnitPower = function(u, t) return t == 0 and 640 or 35 end
UnitPowerType = function(u) return u == "player" and 3 or (units[u] and units[u].class == "WARRIOR" and 1 or 0) end
SIM.Advance(0.3)
local b1, b2 = TwizHealBar1, TwizHealBar2
L(("title shown: %s | spell text shown: %s"):format(tostring(TwizHealFrame.title.__shown), tostring(TwizHealFrame.next.__shown)))
L(("you (cat): mana shown=%s val=%s | energy shown=%s val=%s"):format(tostring(b1.mana.__shown), tostring(b1.mana.__value), tostring(b1.power.__shown), tostring(b1.power.__value)))
L(("tank (warrior): mana shown=%s | rage shown=%s"):format(tostring(b2.mana.__shown), tostring(b2.power.__shown)))
-- 1.31.0: a druid always shows mana | energy | rage, in any form
UnitPower = function(u, t) return t == 0 and 640 or t == 3 and 35 or t == 1 and 20 or 0 end
for _, form in ipairs({ 3, 0, 1 }) do   -- cat, caster, bear
  UnitPowerType = function(u) return u == "player" and form or (units[u] and units[u].class == "WARRIOR" and 1 or 0) end
  SIM.Advance(0.3)
  assert(b1.mana.__shown and b1.power.__shown and b1.power2.__shown, "druid shows three bars in form " .. form)
  assert(b1.mana.__value == 640 and b1.power.__value == 35 and b1.power2.__value == 20, ("mana/energy/rage values in form %d: %s %s %s"):format(form, tostring(b1.mana.__value), tostring(b1.power.__value), tostring(b1.power2.__value)))
end
L(("you (druid, any form): mana %s | energy %s | rage %s"):format(tostring(b1.mana.__value), tostring(b1.power.__value), tostring(b1.power2.__value)))
-- 1.31.1: the game hands power back as secret values - the bars must still fill
local SECRETP = setmetatable({}, { __tostring = function() return "secret" end })
local rawIs = issecretvalue
issecretvalue = function(v) return v == SECRETP end
UnitPower = function(u, t) return SECRETP end
UnitPowerMax = function(u, t) return SECRETP end
SIM.Advance(0.3)
assert(b1.mana.__value == SECRETP and b1.power.__value == SECRETP and b1.power2.__value == SECRETP, "secret power still reaches the bars: " .. tostring(b1.mana.__value))
issecretvalue = rawIs
UnitPowerMax = function(u, t) return t == 0 and 1000 or 100 end
assert(not b2.power2.__shown and b2.power.__shown and not b2.mana.__shown, "the warrior still shows just rage")
UnitPowerType = function(u) return u == "player" and 3 or (units[u] and units[u].class == "WARRIOR" and 1 or 0) end
UnitPower = function(u, t) return t == 0 and 640 or 35 end
SIM.Advance(0.3)
TwizHeal.db.barH = 24; TwizHeal.Layout()
L(("layout: window h=%d, row h=%d, health ends %s above bottom"):format(TwizHealFrame:GetHeight(), b1:GetHeight(), tostring(b1.powerH + 1)))
-- 1.7.0: role icons + status borders
SIM.debuffs = { party1 = { { "Corrupted Blood", "Disease" }, { "Spider Venom", "Poison" } }, party2 = { { "Entangling Roots" } } }
C_UnitAuras.GetAuraDataByIndex = function(u, i, filter)
  local list = filter == "HARMFUL" and SIM.debuffs[u] or SIM.hots[u]
  local h = list and list[i]
  if h then return { name = h[1], dispelName = filter == "HARMFUL" and h[2] or nil, sourceUnit = "player", expirationTime = GetTime() + 10 } end
end
SIM.Advance(0.3)
L(("tank: role %s, border %s | rogue: role %s, border %s | you: border %s"):format(
  tostring(TwizHealBar2.role.role), tostring(TwizHealBar2.statusKind), tostring(TwizHealBar3.role.role), tostring(TwizHealBar3.statusKind), tostring(TwizHealBar1.statusKind)))
SIM.debuffs.party1 = { { "Curse of Weakness", "Curse" }, { "Spider Venom", "Poison" } }; SIM.debuffs.party2 = { { "Rend" } }
SIM.Advance(0.3)
L(("tank border %s | rogue border %s | tank name: %s"):format(tostring(TwizHealBar2.statusKind), tostring(TwizHealBar3.statusKind), tostring(TwizHealBar2.name:GetText())))
-- 1.8.0: incoming heals
SIM.incoming = { party1 = 450 }
UnitGetIncomingHeals = function(u) return SIM.incoming[u] end
SIM.hots.party2 = { { "Rejuvenation", 6 } }
SIM.Advance(0.3)
L(("tank incoming: text=%s bar=%s | rogue (your Rejuv): text=%s | you: shown=%s"):format(
  tostring(TwizHealBar2.inc:GetText()), tostring(TwizHealBar2.incBar.__value), tostring(TwizHealBar3.inc:GetText()), tostring(TwizHealBar1.inc.__shown)))
-- 1.9.0: shields + exact hp
UnitGetTotalAbsorbs = function(u) return u == "party1" and 620 or 0 end
SIM.hots.party1 = { { "Power Word: Shield", 25 } }
units.party1.hp = 1500
SIM.Advance(0.3)
L(("tank: hp text '%s' | shield %s (%s) bar=%s glow=%s icon=%s"):format(tostring(TwizHealBar2.pct:GetText()), tostring(TwizHealBar2.absorb),
  tostring(TwizHealBar2.shieldAura), tostring(TwizHealBar2.absBar.__value), tostring(TwizHealBar2.glow.__shown), tostring(TwizHealBar2.absIcon.__shown)))
L(("rogue: hp text '%s' glow=%s"):format(tostring(TwizHealBar3.pct:GetText()), tostring(TwizHealBar3.glow.__shown)))
-- 1.9.3: moving detected from events even when the game hides your speed; moving fallback out of combat too
GetUnitSpeed = function() return "SECRET" end
units.party1.hp = 800; SIM.hots.party1 = { { "Rejuvenation", 10 } }; SIM.Advance(0.3)
L("standing, tank 40%: " .. tostring(TwizHeal.ooc and TwizHeal.ooc.label))
SIM.Fire("PLAYER_STARTED_MOVING"); L("moving (speed hidden): " .. tostring(TwizHeal.ooc and TwizHeal.ooc.label))
L("   key: " .. key())
SIM.Fire("PLAYER_STOPPED_MOVING"); L("stopped: " .. tostring(TwizHeal.ooc and TwizHeal.ooc.label))
-- 1.10.0: your buffs as icons top-right
SIM.hots.party1 = { { "Mark of the Wild", 1700 }, { "Thorns", 500 }, { "Rejuvenation", 8 } }
SIM.Advance(0.3)
local names = {} for i = 1, (TwizHealBar2.myBuffs or 0) do names[#names + 1] = tostring(TwizHealBar2.buffIcons[i].name) end
L("tank buff icons: " .. table.concat(names, ", ") .. " | you: " .. tostring(TwizHealBar1.myBuffs))
-- 1.10.1: nothing overlaps; text and icons scale with the bar
TwizHeal.db.barH = 16; TwizHeal.Layout(); SIM.Advance(0.3)
L(("short bars: twoLine=%s icon=%d nameW=%s"):format(tostring(TwizHealBar2.twoLine), TwizHealBar2.iconSize, tostring(TwizHealBar2.name.__width or TwizHealBar2.name:GetWidth())))
TwizHeal.db.barH = 30; TwizHeal.Layout(); SIM.Advance(0.3)
L(("tall bars: twoLine=%s icon=%d nameW=%s"):format(tostring(TwizHealBar2.twoLine), TwizHealBar2.iconSize, tostring(TwizHealBar2.name.__width or TwizHealBar2.name:GetWidth())))
-- the mock doesn't size anchored frames: give the bars their real width, then lay out again
for i = 1, 3 do local b = _G["TwizHealBar" .. i]; b.bar:SetWidth(b:GetWidth() - 2); TwizHeal.Arrange(b) end
local b = TwizHealBar2
L(("tall, 288 wide: name %dpx | pct '%s' | icons %d at %s"):format(b.name:GetWidth(), tostring(b.pct:GetText()), b.myBuffs, tostring(b.buffIcons[1].__points and b.buffIcons[1].__points[1] and b.buffIcons[1].__points[1][1])))
TwizHeal.db.barH = 16; TwizHeal.db.width = 200; TwizHeal.Layout(); SIM.Advance(0.3)
for i = 1, 3 do local b = _G["TwizHealBar" .. i]; b.bar:SetWidth(b:GetWidth() - 2); TwizHeal.Arrange(b) end
L(("short, 200 wide: name %dpx, one line, icons in line"):format(b.name:GetWidth()))
-- 1.11.0: instant-heal key (right button) and right-click a bar
L("instant key: " .. tostring(TwizHealButton:GetAttribute("macrotext2")):gsub("\n", " || "))
L("bar2 right-click: " .. tostring(TwizHealBar2:GetAttribute("macrotext2")):gsub("\n", " || ") .. " | hover m2: " .. tostring(TwizHealBar2:GetAttribute("healmacro2") ~= nil))
L("binding: " .. tostring(_G["BINDING_NAME_CLICK TwizHealButton:RightButton"]))
-- 1.11.1: aura reads refused by the game
C_UnitAuras.GetAuraDataByIndex = function() error("Auras cannot be accessed when secret") end
SIM.Advance(0.5)
L("aura reads refused: window still drawn, rule = " .. tostring(TwizHeal.ooc and TwizHeal.ooc.label) .. " (" .. tostring(TwizHeal.oocWhy) .. ")")
