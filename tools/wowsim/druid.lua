-- TwizDruid 1.0.0 / 1.1.0 (Faerie Fire once per target): YEMS-style keys - one secure button, the snippet picks the step at the press
local L = function(s) SIM.log[#SIM.log + 1] = s end
SIM.class = "DRUID"
UnitClass = function() return "druid", "DRUID" end
local known = { ["Cat Form"] = 768, ["Dire Bear Form"] = 9634, ["Bear Form"] = 5487, ["Prowl"] = 5215, ["Pounce"] = 9005,
  ["Ravage"] = 6785, ["Rake"] = 1822, ["Claw"] = 1082, ["Rip"] = 1079, ["Ferocious Bite"] = 22568, ["Lacerate"] = 33745,
  ["Maul"] = 6807, ["Feral Charge"] = 1238122, ["Shifting Power"] = 99001, ["Aquatic Form"] = 1066, ["Faerie Fire"] = 770 }
C_Spell = C_Spell or {}
C_Spell.GetSpellInfo = function(n) local id = known[n]; return id and { spellID = id, name = n } end
IsPlayerSpell = function(id) for _, v in pairs(known) do if v == id then return true end end return false end
local forms = { 9634, 1066, 768 }   -- bear 1, aquatic 2, cat 3 (like Kitty-Scratcher's macros)
GetNumShapeshiftForms = function() return #forms end
GetShapeshiftFormInfo = function(i) return 0, false, true, forms[i] end
-- capture the snippet the addon wraps on its button
local snippet, wrappedBtn
SecureHandlerWrapScript = function(b, script, header, body) wrappedBtn, snippet = b, body end
local ns = SIM.LoadAddon(REPO .. "/TwizDruid", "TwizDruid")
SIM.Fire("ADDON_LOADED", "TwizDruid"); SIM.Fire("PLAYER_ENTERING_WORLD"); SIM.Advance(1)
local b = TwizDruidButton
assert(snippet and wrappedBtn == b and ns.wrapped, "snippet wrapped")
assert(b:GetAttribute("type") == "macro" and b:GetAttribute("useOnKeyDown") == false, "macro button, fires on release")
-- run the snippet like the game would, with macro conditions from a little state table
local state = {}
local function cond(c)
  -- "[a][b] 1": true if any bracket group matches; a group matches if all its parts do
  for group in c:gmatch("%[(.-)%]") do
    local all = true
    for part in group:gmatch("[^,]+") do
      local neg, w = part:match("^(no)(.+)$")
      local key = w or part
      local v = state[key] and true or false
      if neg then v = not v end
      if not v then all = false end
    end
    if all then return "1" end
  end
  return nil
end
local env = setmetatable({ SecureCmdOptionParse = cond, newtable = function() return {} end }, { __index = _G })
local run = assert(loadstring("local self, button = ...\n" .. snippet))
setfenv(run, env)
local function press(k) run(b, k); return b:GetAttribute("macrotext") end
for i = 1, 9 do L("cat step " .. i .. " skip " .. tostring(b:GetAttribute("LeftButton_c" .. i)) .. ":\n" .. tostring(b:GetAttribute("LeftButton_t" .. i))) end
-- out of a fight, enemy targeted, caster form: the shift gets its own press, then Prowl
state = { harm = true }
local m = press("LeftButton"); L("press 0: " .. m); assert(m == "/cast Cat Form", "shift first")
state = { harm = true, ["form:3"] = true }
m = press("LeftButton"); L("press 1: " .. m)
assert(m:find("Prowl") and not m:find("Cat Form") and not m:find("harm"), "prowl next, no enemy needed")
-- 1.4.0: Feral Charge comes right after Prowl (also out of a fight: it opens the pull)
m = press("LeftButton"); L("press 1b: " .. m); assert(m:find("Feral Charge"), "charge after prowl")
-- Prowl refused (cooldown): the next press is still unstealthed -> the fight starts
m = press("LeftButton"); L("press 1c: " .. m); assert(m:find("startattack"), "falls through to attacking")
-- start over: Prowl worked
-- now stealthed: the opener, every press (the fight step is skipped in stealth)
state = { harm = true, ["form:3"] = true }
for _ = 1, 6 do m = press("LeftButton"); if m:find("Prowl") then break end end
assert(m:find("Prowl"), m)
state = { harm = true, stealth = true, ["form:3"] = true }
-- in stealth only the opener and Feral Charge take turns (never Prowl, never the fight)
for p = 2, 5 do
  m = press("LeftButton"); L("press " .. p .. ": " .. m)
  assert((m:find("Pounce") or m:find("Feral Charge")) and not m:find("Prowl") and not m:find("Rake"), "stealth: " .. m)
end
-- in the fight: the Rake/Claw sequence on every press
state = { harm = true, combat = true, ["form:3"] = true }
-- 1.2.0: Shifting Power is out of the sequence and gets every fourth press of its own
local sp, rk, ch = 0, 0, 0
for p = 4, 13 do
  m = press("LeftButton"); L("press " .. p .. ": " .. m)
  if m:find("Feral Charge") then
    ch = ch + 1
    assert(m == "/cast [form:3,harm,nodead][form:1,harm,nodead] Feral Charge\n/startattack [combat]", m)
  else
    assert(m:find("/castsequence %[combat,harm,nodead%] reset=target Faerie Fire, null1\n", 1, false), "faerie fire first in the fight")
  end
  assert(not m:find("Shifting Power,") and not m:find(", Shifting Power"), "not in a sequence")
  if m:find("/cast %[harm,nodead%] Shifting Power$") then sp = sp + 1 end
  if m:find("/castsequence %[harm,nodead%] reset=target Rake, Claw, Claw, Claw") then rk = rk + 1 end
end
L(("10 fight presses: %d Rake/Claw, %d Shifting Power, %d Feral Charge"):format(rk, sp, ch))
assert(sp == 2 and rk == 6 and ch == 2, "round of five")
SlashCmdList.TWIZDRUID("shifting")
for _ = 1, 5 do assert(not press("LeftButton"):find("Shifting")) end
SlashCmdList.TWIZDRUID("shifting")
-- the other keys
L("finisher: " .. press("RightButton")); assert(b:GetAttribute("macrotext"):find("Rip, Ferocious Bite"))
L("bear: " .. press("MiddleButton")); assert(b:GetAttribute("macrotext"):find("%[noform:1%] Dire Bear Form") and b:GetAttribute("macrotext"):find("Maul\n?$"))
assert(not b:GetAttribute("Button4_n") or b:GetAttribute("Button4_n") == 0, "no separate charge key")
-- nothing anywhere: no "null", no "!", no trailing comma in a sequence
for _, k in ipairs({ "LeftButton", "RightButton", "MiddleButton" }) do
  for i = 1, b:GetAttribute(k .. "_n") do
    local t = b:GetAttribute(k .. "_t" .. i)
    assert(#t <= ns.MAXLEN, "under 255: " .. #t .. "\n" .. t)
    assert(not t:find("null%f[^%d]") and not t:find("!") and not t:find(",%s*$") and not t:find(",\n"), "clean sequence: " .. t)
  end
end
-- /druid opener ravage
SlashCmdList.TWIZDRUID("opener ravage")
state = { harm = true, stealth = true, ["form:3"] = true }
for _ = 1, 3 do m = press("LeftButton"); if m:find("Ravage") then break end end
L("ravage: " .. m); assert(m:find("Ravage"))

-- Cat and Bear share the one Faerie Fire line (one cast per target whichever form)
local function ffLine(t) return t:match("(/castsequence [^\n]-Faerie Fire, null1)") end
local catT, bearT = b:GetAttribute("LeftButton_t5"), b:GetAttribute("MiddleButton_t2")
L("cat fight (" .. #catT .. " chars), bear (" .. #bearT .. " chars)")
assert(ffLine(catT) and ffLine(catT) == ffLine(bearT), "same line in cat and bear")
-- /druid faerie off removes it
SlashCmdList.TWIZDRUID("faerie")
assert(not b:GetAttribute("MiddleButton_t2"):find("Faerie"), "off")

-- 1.2.1: Prowl with nothing targeted too, as long as you're in Cat Form out of a fight
state = { ["form:3"] = true }
local got
for _ = 1, 8 do if press("LeftButton"):find("Prowl") then got = true break end end
assert(got, "prowl without a target")
state = { ["form:3"] = true, combat = true }
for _ = 1, 8 do assert(not press("LeftButton"):find("Prowl"), "never in a fight") end
state = {}
for _ = 1, 8 do assert(not press("LeftButton"):find("Prowl"), "never out of cat") end

-- 1.3.0 bear key in a fight: three Lacerate/Maul presses, then Feral Charge (Bear) - skipped out of a fight
known["Bash"] = 5211
SlashCmdList.TWIZDRUID("status")   -- (rebuilds nothing by itself)
ns.Update()
state = { harm = true, combat = true, ["form:1"] = true }
local bc = 0
local bb = 0
for _ = 1, 12 do local t = press("MiddleButton"); if t:find("%[form:1,harm,nodead%] Feral Charge") then bc = bc + 1 end; if t:find("Bash$") then bb = bb + 1 end end
L("bear: 12 fight presses, " .. bc .. " charges, " .. bb .. " Bash"); assert(bc >= 2 and bc <= 3 and bb >= 2 and bb <= 3, bc .. "/" .. bb)
state = { harm = true, ["form:1"] = true }
local oc = 0
for _ = 1, 8 do local t = press("MiddleButton"); assert(not t:find("Bash"), "no Bash out of a fight"); if t:find("Feral Charge") then oc = oc + 1 end end
assert(oc == 2, "charge opens a pull in Bear Form too")
SlashCmdList.TWIZDRUID("charge")
state = { harm = true, combat = true, ["form:1"] = true }
for _ = 1, 8 do assert(not press("MiddleButton"):find("Charge"), "off") end

-- stealthed out of range: the opener and Feral Charge take turns, so the charge goes out
SlashCmdList.TWIZDRUID("charge")
state = { harm = true, stealth = true, ["form:3"] = true }
local seen = {}
for _ = 1, 4 do local t = press("LeftButton"); seen[#seen + 1] = t:find("Charge") and "charge" or (t:find("Ravage") or t:find("Pounce")) and "opener" or t end
L("stealthed presses: " .. table.concat(seen, ", "))
assert(table.concat(seen, ","):find("charge") and table.concat(seen, ","):find("opener"))
-- press log
TwizDruidButton:GetScript("OnClick")(TwizDruidButton, "MiddleButton")
SIM.Fire("UI_ERROR_MESSAGE", 50, "Target too close")
assert(ns.db.log and ns.db.log[#ns.db.log]:find("game: Target too close") and ns.db.log[#ns.db.log - 1]:find("Bear press"), "logged")
SlashCmdList.TWIZDRUID("log")
