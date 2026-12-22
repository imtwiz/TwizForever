-- TwizDruid: feral druid keys (Options > Keybindings > AddOns > TwizDruid).
--   Cat key: Cat Form if you're not in it; in Cat Form out of a fight, Prowl; in
--     stealth, the opener (Pounce, or Ravage with /druid opener ravage); then auto attack and a
--     Rake -> Claw sequence (Mangle instead of Claw once you know it).
--   Finisher key: Cat Form, auto attack, Rip then Ferocious Bite.
--   Bear key: Dire Bear Form (Bear Form before you have it), auto attack, Lacerate stacks then
--     Maul, and Maul queued on every press (it waits for your next swing).
--   Cat and Bear keys, in a fight: Faerie Fire first, once per target (1.1.0; /druid faerie), and
--     Feral Charge on one press of each round, also to open a pull (1.4.0; /druid charge); the Bear key also Bash
--     whenever it's ready (1.3.1; /druid bash).
--
-- How a press works (1.0.0, the method of the YEMS Macro Sequencer): one secure button, bound
-- straight to the key - no /click from a macro, which this game ignores for a button whose text
-- is set at the press. It fires once per key press, on release, so a press can't run twice (key
-- down + key up). Each key has a short list of steps; a secure snippet picks the next step whose
-- condition fits right now (stealth, combat, an enemy targeted) and puts that step's macro on the
-- button for this press. Sequences that have to wait for a cast to land (energy, rage) stay
-- /castsequence lines inside a step: the game moves those on only when the spell goes off.
-- Never "null" or "!" in a sequence - this game's sequence code errors on both.
local ADDON, NS = ...
local db
local DEFAULTS = { prowl = true, opener = "pounce", rake = true, maul = true, faerie = true, shifting = true, charge = true, bash = true }

local function Print(m) DEFAULT_CHAT_FRAME:AddMessage("|cffff7d0aTwizDruid|r: " .. tostring(m)) end

local function SpellID(name)
    if C_Spell and C_Spell.GetSpellInfo then
        local ok, info = pcall(C_Spell.GetSpellInfo, name)
        return ok and info and info.spellID or nil
    elseif GetSpellInfo then
        return select(7, GetSpellInfo(name))
    end
end
local function Known(name)
    local id = name and SpellID(name)
    if not id then return false end
    if IsPlayerSpell and IsPlayerSpell(id) then return true end
    if IsSpellKnown and IsSpellKnown(id) then return true end
    return false
end
NS.Known = Known
local function First(...)
    for i = 1, select("#", ...) do local n = select(i, ...) if Known(n) then return n end end
end

-- the form bar position of a form (macro conditions count forms by their place on the bar,
-- which moves as you learn forms)
local function FormIndex(...)
    local want = {}
    for i = 1, select("#", ...) do local id = SpellID(select(i, ...)) if id then want[id] = true end end
    for i = 1, (GetNumShapeshiftForms and GetNumShapeshiftForms() or 0) do
        local id = select(4, GetShapeshiftFormInfo(i))
        if id and want[id] then return i end
    end
end

------------------------------------------------------------------------
-- the button and its snippet
------------------------------------------------------------------------
local btn = CreateFrame("Button", "TwizDruidButton", UIParent, "SecureActionButtonTemplate")
btn:RegisterForClicks("AnyUp")
btn:SetAttribute("useOnKeyDown", false)
btn:SetAttribute("type", "macro")
btn:Hide()

-- attributes per key (k = LeftButton, RightButton, ...):
--   k_n step count, k_t<i> step macro, k_c<i> optional "skip when" condition ("[combat]" etc.),
--   k_i the step the next press starts looking from
NS.SNIPPET = [[
    local k = button or "LeftButton"
    local n = self:GetAttribute(k .. "_n") or 0
    if n < 1 then self:SetAttribute("macrotext", ""); return end
    local i = self:GetAttribute(k .. "_i") or 1
    if i > n then i = 1 end
    local tries = 0
    while tries < n do
        local c = self:GetAttribute(k .. "_c" .. i)
        if not (c and SecureCmdOptionParse(c .. " 1")) then break end
        i, tries = i % n + 1, tries + 1
    end
    if tries >= n then self:SetAttribute("macrotext", ""); return end
    self:SetAttribute("macrotext", self:GetAttribute(k .. "_t" .. i) or "")
    self:SetAttribute(k .. "_i", i % n + 1)
]]
local wrapped = SecureHandlerWrapScript and pcall(function()
    local header = CreateFrame("Frame", nil, UIParent, "SecureHandlerBaseTemplate")
    SecureHandlerWrapScript(btn, "OnClick", header, NS.SNIPPET)
end)
NS.wrapped = wrapped

-- (no "@target": it's the default, and every character counts - the game cuts a button's macro
-- at 255 characters, measured by the YEMS author)
local T = "[harm,nodead]"
local MAXLEN = 255

-- 1.1.0: Faerie Fire once per target, as soon as you're in Cat or Bear Form in a fight. The game
-- hides debuffs from addons in a fight, so the game's own sequence keeps the count: "Faerie Fire,
-- null1" casts it, then parks on "null1" (no such spell - it does nothing and doesn't stop the
-- press; plain "null" makes this game's sequence code error) until the target changes
-- (reset=target). Cat and Bear use the very same line, so they share it: one Faerie Fire per
-- target whichever form you're in. A refused cast (cooldown, range) stays first in line and goes
-- out on the next press.
local function FaerieLine()
    if not db.faerie then return nil end
    local ff = First("Faerie Fire (Feral)", "Faerie Fire")
    return ff and ("/castsequence [combat,harm,nodead] reset=target " .. ff .. ", null1") or nil
end

-- a step's lines joined, sequences shortened from the end if the whole would pass MAXLEN
local function Build(lines, seq, seqAt)
    local function join()
        local out = {}
        for i, l in ipairs(lines) do
            if i == seqAt and seq and #seq > 1 then out[#out + 1] = "/castsequence " .. T .. " reset=target " .. table.concat(seq, ", ")
            elseif i == seqAt and seq and #seq == 1 then out[#out + 1] = "/cast " .. T .. " " .. seq[1]
            elseif i ~= seqAt then out[#out + 1] = l end
        end
        return table.concat(out, "\n")
    end
    local text = join()
    while #text > MAXLEN and seq and #seq > 1 do table.remove(seq); text = join() end
    return text
end
NS.MAXLEN = MAXLEN

-- 1.3.0: Feral Charge for the form you're in, as one line ("" when you have none)
local function ChargeLine()
    local cat, bear = FormIndex("Cat Form"), FormIndex("Dire Bear Form", "Bear Form")
    -- 1.3.1: WoW Forever has one "Feral Charge" (a talent, spell 1238122) for both forms - 1.3.0
    -- only looked for the old "Feral Charge (Cat)", so in Cat Form the charge never went out
    local catC = First("Feral Charge", "Feral Charge (Cat)", "Feral Charge - Cat")
    local bearC = First("Feral Charge", "Feral Charge (Bear)", "Feral Charge - Bear")
    local parts = {}
    if catC and cat then parts[#parts + 1] = { "[form:" .. cat .. ",harm,nodead]", catC } end
    if bearC and bear then parts[#parts + 1] = { "[form:" .. bear .. ",harm,nodead]", bearC } end
    if #parts == 0 then return nil end
    if #parts == 2 and parts[1][2] == parts[2][2] then   -- one spell for both forms
        return "/cast " .. parts[1][1] .. parts[2][1] .. " " .. parts[1][2]
    end
    local out = {}
    for _, p in ipairs(parts) do out[#out + 1] = p[1] .. " " .. p[2] end
    return "/cast " .. table.concat(out, "; ")
end
-- 1.3.0: the Cat and Bear keys try Feral Charge on one press of their round. It has its own press
-- because the game refuses it often (too close, cooldown) and a refused spell would stop whatever
-- came after it; refused, the next press carries on with the rotation.
-- 1.4.0: in and out of a fight and in stealth too - so the key opens a pull with it - whenever an
-- enemy is targeted; it comes early in the round (right after Prowl on the Cat key, first on the
-- Bear key). The separate Feral Charge key is gone.
local function ChargeStep(notForm)
    if not db.charge then return nil end
    local line = ChargeLine()
    if not line then return nil end
    return { line .. "\n/startattack [combat]", "[noharm][dead]" .. (notForm or "") }
end

-- steps: { text, skipWhen } ; returns the list for one key
local function CatSteps()
    local cat = FormIndex("Cat Form")
    if not Known("Cat Form") then return {} end
    local head = cat and ("/cast [noform:" .. cat .. "] Cat Form\n") or "/cast Cat Form\n"
    local inCat = cat and ("form:" .. cat .. ",") or ""
    local steps = {}
    -- the steps take turns, each skipped when its condition says so: shift into Cat Form (its own
    -- press - the form's global cooldown would make anything after it fail), Prowl, the opener,
    -- the fight. A Prowl the game refuses (its cooldown) doesn't hold you up: the next press,
    -- still out of stealth, skips the opener and attacks.
    local notCat = cat and ("[noform:" .. cat .. "]") or ""
    if cat then steps[#steps + 1] = { "/cast Cat Form", "[form:" .. cat .. "]" } end
    if db.prowl and Known("Prowl") then
        -- 1.2.1: in Cat Form out of a fight, with or without an enemy targeted
        steps[#steps + 1] = { "/cast [" .. inCat .. "nocombat,nostealth] Prowl", "[combat][stealth]" .. notCat }
    end
    local ch = ChargeStep(notCat)
    if ch then steps[#steps + 1] = ch end
    local opener = db.opener == "ravage" and First("Ravage") or First("Pounce", "Ravage")
    if opener then
        steps[#steps + 1] = { "/cast [stealth,@target,harm,nodead] " .. opener, "[nostealth]" .. notCat }
    end
    local builder = First("Mangle (Cat)", "Mangle") or First("Claw")
    local seq = {}
    if db.rake and Known("Rake") then seq[#seq + 1] = "Rake" end
    if builder then
        seq[#seq + 1] = builder; seq[#seq + 1] = builder; seq[#seq + 1] = builder
    end
    local lines = { (head:gsub("\n$", "")), "/startattack " .. T }
    local ff = FaerieLine()
    if ff then lines[#lines + 1] = ff end
    lines[#lines + 1] = "SEQ"
    local fight = Build(lines, #seq > 0 and seq or nil, #lines)
    -- in stealth the opener's step runs instead (Claw would waste it)
    local skip = opener and "[stealth]" or nil
    steps[#steps + 1] = { fight, skip }
    -- 1.2.0: Shifting Power (the Forever spell your own macro had in the rotation) is no longer in
    -- the sequence: a sequence waits on a spell until it goes off, so without the mana for it the
    -- whole rotation stood still. It gets every fourth press of its own instead - with no mana the
    -- game just refuses it and the next press is back on Rake / Claw, right where it was.
    if db.shifting and Known("Shifting Power") then
        steps[#steps + 1] = { fight, skip }; steps[#steps + 1] = { fight, skip }
        local sp = { (head:gsub("\n$", "")), "/startattack " .. T }
        if ff then sp[#sp + 1] = ff end
        sp[#sp + 1] = "/cast " .. T .. " Shifting Power"
        steps[#steps + 1] = { table.concat(sp, "\n"), skip }
    end
    return steps
end

local function FinisherSteps()
    if not Known("Cat Form") then return {} end
    local cat = FormIndex("Cat Form")
    local text = (cat and ("/cast [noform:" .. cat .. "] Cat Form\n") or "") .. "/startattack " .. T
    local seq = {}
    if Known("Rip") then seq[#seq + 1] = "Rip" end
    if Known("Ferocious Bite") then seq[#seq + 1] = "Ferocious Bite" end
    if #seq > 1 then text = text .. "\n/castsequence " .. T .. " reset=target " .. table.concat(seq, ", ")
    elseif #seq == 1 then text = text .. "\n/cast " .. T .. " " .. seq[1] end
    return { { text } }
end

local function BearSteps()
    local form = First("Dire Bear Form", "Bear Form")
    if not form then return {} end
    local bear = FormIndex("Dire Bear Form", "Bear Form")
    local lines = {}
    if bear then lines[#lines + 1] = "/cast [noform:" .. bear .. "] " .. form end
    lines[#lines + 1] = "/startattack " .. T
    local ff = FaerieLine()
    if ff then lines[#lines + 1] = ff end
    local seq = {}
    if Known("Lacerate") then for _ = 1, 5 do seq[#seq + 1] = "Lacerate" end end
    if Known("Maul") and #seq > 0 then for _ = 1, 4 do seq[#seq + 1] = "Maul" end end
    lines[#lines + 1] = "SEQ"
    local at = #lines
    -- last, so a refused Maul (not enough rage) can't stop the rest of the press
    if db.maul and Known("Maul") then lines[#lines + 1] = "/cast " .. T .. " Maul" end
    local text = Build(lines, #seq > 0 and seq or nil, at)
    local notBear = bear and ("[noform:" .. bear .. "]") or ""
    local steps = {}
    -- a press for Feral Charge (an enemy targeted, in Bear Form), then three Lacerate / Maul presses
    local ch = ChargeStep(notBear)
    if ch then steps[#steps + 1] = ch end
    for _ = 1, 3 do steps[#steps + 1] = { text } end
    -- 1.3.1: and a press for Bash (a stun: it stops a cast). The game doesn't let a key see in a
    -- fight whether the enemy is casting, so it goes out whenever it's off cooldown - refused on
    -- cooldown, the next press is back on Lacerate / Maul. /druid bash turns it off to keep it
    -- for your own timing (TwizInterrupt's key and cast alert).
    if db.bash and Known("Bash") then
        steps[#steps + 1] = { "/startattack " .. T .. "\n/cast " .. T .. " Bash", "[nocombat]" .. notBear }
    end
    if #steps == 3 then return { { text } } end
    return steps
end

-- 1.4.0: press log (/druid log, on by default, the last 200 lines; /druid log clear): which step
-- each press ran and what the game said back (cast, refusal, error text), kept in TwizDruidDB.log
-- so a fight can be looked at afterwards (written to disk at /reload or logout)
local NAMES = { LeftButton = "Cat", RightButton = "Finisher", MiddleButton = "Bear" }
local function Log(msg)
    if not (db and db.debug ~= false) then return end
    db.log = db.log or {}
    local l = db.log
    l[#l + 1] = date("%H:%M:%S") .. string.format(".%02d ", math.floor((GetTime() % 1) * 100)) .. msg
    while #l > 200 do table.remove(l, 1) end
end
NS.Log = Log
btn:HookScript("OnClick", function(self, button)
    local t = self:GetAttribute("macrotext") or ""
    local last = t:match("([^\n]+)$") or ""
    Log((NAMES[button] or tostring(button)) .. " press: " .. (t == "" and "(nothing fits)" or last))
end)
local logEv = CreateFrame("Frame")
for _, e in ipairs({ "UNIT_SPELLCAST_SUCCEEDED", "UNIT_SPELLCAST_FAILED", "UI_ERROR_MESSAGE" }) do
    if not (e:find("^UNIT_SPELLCAST") and logEv.RegisterUnitEvent and pcall(logEv.RegisterUnitEvent, logEv, e, "player")) then pcall(logEv.RegisterEvent, logEv, e) end
end
logEv:SetScript("OnEvent", function(_, event, a1, a2, a3)
    if not db or select(2, UnitClass("player")) ~= "DRUID" then return end
    if event == "UI_ERROR_MESSAGE" then Log("  game: " .. tostring(a2)); return end
    if a1 ~= "player" then return end
    local name = a3 and C_Spell and C_Spell.GetSpellName and C_Spell.GetSpellName(a3) or tostring(a3)
    Log("  " .. (event == "UNIT_SPELLCAST_SUCCEEDED" and "cast " or "failed ") .. tostring(name))
end)

local KEYS = {
    { "LeftButton", CatSteps }, { "RightButton", FinisherSteps },
    { "MiddleButton", BearSteps },
}
NS.KEYS = KEYS

function NS.Update()
    if not db or InCombatLockdown() then return end
    for _, kv in ipairs(KEYS) do
        local k, steps = kv[1], kv[2]()
        local sig = {}
        for _, s in ipairs(steps) do sig[#sig + 1] = (s[2] or "") .. "|" .. s[1] end
        sig = table.concat(sig, "\n")
        if btn:GetAttribute(k .. "_sig") ~= sig then
            local old = btn:GetAttribute(k .. "_n") or 0
            for i, s in ipairs(steps) do
                btn:SetAttribute(k .. "_t" .. i, s[1])
                btn:SetAttribute(k .. "_c" .. i, s[2])
            end
            for i = #steps + 1, old do btn:SetAttribute(k .. "_t" .. i, nil); btn:SetAttribute(k .. "_c" .. i, nil) end
            btn:SetAttribute(k .. "_n", #steps)
            btn:SetAttribute(k .. "_i", 1)
            btn:SetAttribute(k .. "_sig", sig)
        end
    end
end

local ev = CreateFrame("Frame")
for _, e in ipairs({ "ADDON_LOADED", "PLAYER_ENTERING_WORLD", "SPELLS_CHANGED", "UPDATE_SHAPESHIFT_FORMS",
    "PLAYER_REGEN_ENABLED", "LEARNED_SPELL_IN_TAB" }) do
    pcall(ev.RegisterEvent, ev, e)
end
local queued
ev:SetScript("OnEvent", function(_, event, a1)
    if event == "ADDON_LOADED" then
        if a1 ~= ADDON then return end
        TwizDruidDB = TwizDruidDB or {}
        db = TwizDruidDB
        for k, v in pairs(DEFAULTS) do if db[k] == nil then db[k] = v end end
        NS.db = db
        return
    end
    if not db or select(2, UnitClass("player")) ~= "DRUID" then return end
    if event == "PLAYER_ENTERING_WORLD" and not db.told then
        db.told = true
        Print("bind your keys in Options > Keybindings > AddOns > TwizDruid: Cat, Finisher, Bear, Feral Charge. /druid for settings.")
    end
    if not wrapped and not NS.warned then
        NS.warned = true
        Print("this game build won't let addons pick the step at the press - the keys won't work.")
    end
    if queued then return end
    queued = true
    C_Timer.After(0.1, function() queued = false; NS.Update() end)
end)

_G["BINDING_HEADER_TWIZDRUID"] = "TwizDruid"
_G["BINDING_NAME_CLICK TwizDruidButton:LeftButton"] = "Cat (Prowl, opener from stealth, Rake, Claw)"
_G["BINDING_NAME_CLICK TwizDruidButton:RightButton"] = "Cat finisher (Rip, Ferocious Bite)"
_G["BINDING_NAME_CLICK TwizDruidButton:MiddleButton"] = "Bear (Lacerate, Maul)"

local function onoff(v) return v and "on" or "off" end
local HELP = "/druid prowl | opener pounce|ravage | rake | maul | faerie | shifting | charge | bash | log [clear|off|on] | status"
SLASH_TWIZDRUID1 = "/druid"
SLASH_TWIZDRUID2 = "/twizdruid"
SlashCmdList["TWIZDRUID"] = function(msg)
    local cmd, rest = (msg or ""):lower():match("^%s*(%S*)%s*(.-)%s*$")
    local function flip(key, label) db[key] = not db[key]; Print(label .. " " .. onoff(db[key])); NS.Update() end
    if cmd == "prowl" then flip("prowl", "Prowl before a pull")
    elseif cmd == "rake" then flip("rake", "Rake in the cat sequence")
    elseif cmd == "maul" then flip("maul", "Maul on every bear press")
    elseif cmd == "log" then
        if rest == "clear" then db.log = {}; Print("press log cleared"); return end
        if rest == "off" or rest == "on" then db.debug = rest == "on"; Print("press log " .. rest); return end
        local l = db.log or {}
        Print(#l == 0 and "press log is empty" or ("last " .. math.min(20, #l) .. " of " .. #l .. " lines:"))
        for i = math.max(1, #l - 19), #l do DEFAULT_CHAT_FRAME:AddMessage("  " .. l[i]) end
    elseif cmd == "bash" then flip("bash", "Bash on the Bear key in a fight (whenever it's ready)")
    elseif cmd == "charge" then flip("charge", "Feral Charge on the Cat and Bear keys in a fight")
    elseif cmd == "shifting" or cmd == "sp" then flip("shifting", "Shifting Power every fourth cat press")
    elseif cmd == "faerie" or cmd == "ff" then flip("faerie", "Faerie Fire once per target in a fight")
    elseif cmd == "opener" then
        if rest == "ravage" or rest == "pounce" then db.opener = rest end
        Print("stealth opener: " .. (db.opener == "ravage" and "Ravage (from behind)" or "Pounce"))
        NS.Update()
    elseif cmd == "status" or cmd == "" then
        Print(("Prowl %s, opener %s, Rake %s, Maul %s, Faerie Fire %s, Shifting Power %s, Charge on the keys %s, Bash %s."):format(onoff(db.prowl), db.opener, onoff(db.rake), onoff(db.maul), onoff(db.faerie), onoff(db.shifting), onoff(db.charge), onoff(db.bash)))
        local line = ChargeLine()
        Print("Feral Charge: " .. (line and line:gsub("^/cast ", "") or "not learned yet"))
        if InCombatLockdown() then Print("(keys update after the fight)") end
        if cmd == "" then Print(HELP) end
    else
        Print(HELP)
    end
end
TwizDruid = NS
