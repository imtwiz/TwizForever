-- TwizHeal 1.29.0: reads your talents; with Improved Regrowth it heals Regrowth-first (combat cycle
-- and top-ups) and counts Regrowth's crits and Gift of Nature when picking a rank
SecureHandlerWrapScript = function(frame, script, header, pre) frame.__pre = pre end
local f = io.open(REPO .. "/tools/wowsim/healrules.lua"); local src = f:read("*a"); f:close()
local cut = src:find("local NS = SIM.LoadAddon")
src = src:sub(1, cut - 1) .. [==[
-- talents: Restoration tree, Improved Regrowth 5/5, Gift of Nature 5/5
SIM.talents = { { "Furor", 5 }, { "Improved Regrowth", 5 }, { "Gift of Nature", 5 }, { "Swiftmend", 1 } }
GetNumTalentTabs = function() return 3 end
GetNumTalents = function(tab) return tab == 3 and #SIM.talents or 0 end
GetTalentInfo = function(tab, i) local t = SIM.talents[i]; if tab == 3 and t then return t[1], 0, 1, 1, t[2], 5 end end
GetSpellCritChance = function() return 10 end
local gsi = C_Spell and C_Spell.GetSpellInfo
C_Spell = C_Spell or {}
C_Spell.GetSpellInfo = function(n) if n == "Swiftmend" then return { name = n, spellID = 18562 } end return gsi and gsi(n) end
]==] .. src:sub(cut)
src = src:sub(1, src:find("SIM.Advance%(0.3%); L%(\"1 tank 90%%") - 1)
local rest = [==[
local NS = TwizHeal
local L = function(s) SIM.log[#SIM.log + 1] = s end
SIM.Advance(0.3)
local t = NS.ReadTalents()
assert(t["Improved Regrowth"] == 5 and NS.RegrowthFirst(), "reads Improved Regrowth")
-- combat cycle: Regrowth, Rejuvenation, Swiftmend, then Regrowth (not Healing Touch)
local cyc = TwizHealCycleBar2
local ids = tostring(cyc and cyc:GetAttribute("cycleids"))
L("cycle ids with Improved Regrowth: " .. ids)
assert(ids == "8938,1430,18562,8938", "cycle ends with Regrowth: " .. ids)
-- the expected Regrowth heal counts crits: 10% spell crit + 50% talent, +10% Gift of Nature
local rg
for _, r in ipairs(NS.ranks) do if r.name == "Regrowth" then rg = r end end
local e = NS.Expected(rg)
L(("Regrowth rank 2: listed %d, expected with talents %d"):format(rg.total, e))
assert(e > rg.total * 1.2, "crits and Gift of Nature counted: " .. e)
-- out of combat, combo done (Regrowth + Rejuvenation on, Swiftmend on cooldown): another Regrowth
SIM.hots.party1 = { { "Regrowth", 15 }, { "Rejuvenation", 10 } }
local realReady = C_Spell.GetSpellCooldown
C_Spell.GetSpellCooldown = function(n) if n == "Swiftmend" then return { startTime = GetTime(), duration = 15, isEnabled = true } end return realReady and realReady(n) end
units.party1.hp = 1200 -- 60%
local spell, why = NS.OocRule("party1")
L("combo done, tank 60%: " .. tostring(spell and spell.name) .. " (" .. tostring(why) .. ")")
assert(spell and spell.name == "Regrowth", "tops up with Regrowth")
-- /th regrowth off: the old way (Healing Touch)
SlashCmdList.TWIZHEAL("regrowth off"); SIM.Advance(0.3)
ids = tostring(cyc:GetAttribute("cycleids"))
L("regrowth off -> " .. ids)
assert(not ids:find(",8938$"), "Healing Touch again")
spell = NS.OocRule("party1")
assert(spell and spell.name == "Healing Touch", "top-up Healing Touch with it off")
SlashCmdList.TWIZHEAL("regrowth on"); SIM.Advance(0.3)
-- talents reset (no Improved Regrowth): no Regrowth-first
SIM.talents = { { "Furor", 5 } }; SIM.Fire("CHARACTER_POINTS_CHANGED"); SIM.Advance(0.5)
assert(not NS.RegrowthFirst(), "re-reads talents when they change")
L("ok")
]==]
assert(loadstring(src .. "\n" .. rest))()
