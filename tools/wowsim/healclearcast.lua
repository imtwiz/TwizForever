-- TwizHeal 1.30.0: Clearcasting - Wild Growth, or your top Regrowth when Wild Growth is on cooldown;
-- automatic out of combat, a key that works in combat, and an alert when it procs
SecureHandlerWrapScript = function(frame, script, header, pre) frame.__pre = pre end
local f = io.open(REPO .. "/tools/wowsim/healrules.lua"); local src = f:read("*a"); f:close()
local cut = src:find("local NS = SIM.LoadAddon")
src = src:sub(1, cut - 1) .. [==[
SIM.cc = false
SIM.wgCD = false
C_UnitAuras.GetPlayerAuraBySpellID = function(id) if id == 16870 and SIM.cc then return { name = "Clearcasting", spellId = 16870 } end end
local known = { ["Wild Growth"] = 48438, ["Remove Curse"] = 2782, ["Abolish Poison"] = 2893, ["Cure Poison"] = 8946 }
local gsi = C_Spell and C_Spell.GetSpellInfo
C_Spell.GetSpellInfo = function(n) if known[n] then return { name = n, spellID = known[n] } end return gsi and gsi(n) end
local ips = IsPlayerSpell
IsPlayerSpell = function(id) if id == 48438 or id == 2782 or id == 2893 or id == 8946 then return true end return ips and ips(id) end
local gcd = C_Spell.GetSpellCooldown
C_Spell.GetSpellCooldown = function(n) if n == "Wild Growth" and SIM.wgCD then return { startTime = GetTime(), duration = 6, isEnabled = true } end return gcd and gcd(n) or { startTime = 0, duration = 0, isEnabled = true } end
SIM.warnings = {}
RaidWarningFrame = {}
RaidNotice_AddMessage = function(_, msg) SIM.warnings[#SIM.warnings + 1] = msg end
]==] .. src:sub(cut)
src = src:sub(1, src:find("SIM.Advance%(0.3%); L%(\"1 tank 90%%") - 1)
local rest = [==[
local NS = TwizHeal
local L = function(s) SIM.log[#SIM.log + 1] = s end
SIM.Advance(0.3)
units.party1.hp = 1500  -- 75%
-- no proc: the normal rules (Regrowth first)
local s0, w0 = NS.OocRule("party1")
L("no proc: " .. tostring(s0 and s0.name) .. " (" .. tostring(w0) .. ")")
assert(s0 and s0.name ~= "Wild Growth")
-- proc: Wild Growth
SIM.cc = true; SIM.Fire("UNIT_AURA", "player"); SIM.Advance(0.3)
local s1, w1 = NS.OocRule("party1")
L("Clearcasting: " .. tostring(s1 and s1.name) .. " (" .. tostring(w1) .. ")")
assert(s1 and s1.name == "Wild Growth" and w1 == "Clearcasting")
assert(#SIM.warnings == 1 and SIM.warnings[1]:find("Clearcasting"), "alert once on the proc")
SIM.Fire("UNIT_AURA", "player"); assert(#SIM.warnings == 1, "not again while it lasts")
-- Wild Growth on cooldown: top Regrowth
SIM.wgCD = true
local s2 = NS.OocRule("party1")
L("Wild Growth on cooldown: " .. tostring(s2 and s2.name) .. " " .. tostring(s2 and s2.rankText))
assert(s2 and s2.name == "Regrowth" and s2.label == "Regrowth", "top Regrowth (plain name casts your best rank)")
-- the in-combat key: Wild Growth, then Regrowth (plain name = top rank) on the same person
SIM.Advance(0.3)
local m = tostring(TwizHealButton:GetAttribute("*macrotext-Clearcast"))
L("Clearcasting key: " .. m:gsub("\n", " || "))
assert(m:find("/cast %[@mouseover,help,nodead%]%[@target,help,nodead%]%[@[%w]+%] Wild Growth\n/cast .- Regrowth$"), "key macro")
-- a hovered bar points the key at that person
local bm = tostring(TwizHealBar2:GetAttribute("healmacro7"))
assert(bm:find("%[@party1%] Wild Growth") or bm:find("%[@party%d%] Wild Growth"), "bar macro: " .. bm)
-- 1.30.1: the same key with Shift (and Shift+click a bar) spends the proc - works in combat
local sm = tostring(TwizHealButton:GetAttribute("shift-macrotext1"))
assert(sm == m, "Shift + key = the Clearcasting cast: " .. sm)
local sb = tostring(TwizHealBar2:GetAttribute("shift-macrotext1"))
assert(sb == bm, "Shift+click a bar")
assert(TwizHealButton:GetAttribute("macrotext1") ~= sm, "the plain press still heals as before")
assert(SIM.warnings[1]:find("Shift %+"), "alert says Shift: " .. SIM.warnings[1])
-- TwizBuff 1.7.6: in a fight its key never presses a macro button (the game blocks a macro inside
-- a macro): TwizHeal's cycle button directly, and its Ctrl / Shift lines copied in
SlashCmdList.TWIZHEAL("regrowth on"); SIM.Advance(0.3)
local NB = SIM.LoadAddon(REPO .. "/TwizBuff", "TwizBuff")
SIM.Fire("ADDON_LOADED", "TwizBuff"); SIM.Fire("PLAYER_ENTERING_WORLD"); SIM.Advance(1.5)
local bm2 = tostring(TwizBuffButton:GetAttribute("macrotext1") or TwizBuffButton:GetAttribute("macrotext"))
for l in bm2:gmatch("[^\n]+") do L("buff key: " .. l) end
assert(not bm2:find("/click [^\n]*TwizHealButton"), "no click of TwizHeal macro button:\n" .. bm2)
assert(bm2:find("/click %[combat,nomod%] TwizHealCycle"), "plain press in a fight: the cycle button")
assert(bm2:find("%[combat,mod:shift,nomod:ctrl,@mouseover,help,nodead%]") and bm2:find("Wild Growth"), "Shift: Clearcasting lines")
-- TwizBuff 1.8.0: in a fight the plain press tries a cure first (hovered, you, party), then heals
local cureAt = bm2:find("/cast %[combat,nomod,@player%]Remove Curse")
local healAt = bm2:find("/click %[combat,nomod%] TwizHealCycle")
assert(cureAt and healAt and cureAt < healAt, "plain press: cure before the heal:\n" .. bm2)
assert(bm2:find("%[combat,nomod,@party4%]Remove Curse") and bm2:find("%[combat,nomod,@player%]Cure Poison"), "you and the whole party, curses and poisons")
assert(not bm2:find("nomod[^\n]*Abolish"), "never Abolish Poison there (it would cast on anyone)")
assert(bm2:find("TwizBuff_Quiet") and bm2:find("TwizBuff_Loud"), "no Nothing to dispel spam")
assert(#bm2 < 1024, "fits a macro button: " .. #bm2 .. "\n" .. bm2)
SlashCmdList.TWIZBUFF("combatcure off"); SIM.Advance(0.3)
assert(not tostring(TwizBuffButton:GetAttribute("macrotext")):find("combat,nomod,@player"), "can be turned off")
SlashCmdList.TWIZBUFF("combatcure on"); SIM.Advance(0.3)
-- TwizHeal changing its key refreshes TwizBuff's copy right away
units.party1.hp = 1999; SIM.hots.party1 = {}; SIM.Advance(0.5)
units.party2 = units.party2 or units.party1
TwizHealButton:SetAttribute("macrotext1", "/click [combat] TwizHealCycleKey\n/cast [@party2] Regrowth")
SIM.Advance(0.3)
local bm3 = tostring(TwizBuffButton:GetAttribute("macrotext"))
assert(bm3:find("/cast %[nocombat,@party2%] Regrowth") or not bm3:find("nocombat,@party1"), "follows TwizHeal's key:\n" .. bm3)
-- 1.32.0: each power box shows its %
UnitPower = function(u, t) return t == 0 and 640 or t == 3 and 35 or t == 1 and 20 or 0 end
UnitPowerMax = function(u, t) return t == 0 and 1000 or 100 end
UnitPowerType = function(u) return u == "player" and 3 or 0 end
SIM.Advance(0.3)
local b1 = TwizHealBar1
L(("power %%: %s | %s | %s"):format(tostring(b1.mana.txt:GetText()), tostring(b1.power.txt:GetText()), tostring(b1.power2.txt:GetText())))
assert(b1.mana.txt:GetText() == "64%" and b1.power.txt:GetText() == "35%" and b1.power2.txt:GetText() == "20%", "% in each box")
L("ok")
]==]
assert(loadstring(src .. "\n" .. rest))()
