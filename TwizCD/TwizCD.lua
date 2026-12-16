-- TwizCD: big countdown numbers over your action buttons, so you see when an ability is coming back.
--
-- How: on this client the time left on a cooldown can be hidden from addons in a fight, so TwizCD
-- doesn't count it itself. It turns on the game's own countdown numbers (they keep working in a
-- fight) on every action button's cooldown, and makes them big and readable for the button's size.
-- It hooks the cooldown widget itself, so every bar addon that draws cooldowns the normal way gets
-- it: the game's bars, Bartender4, Dominos, ElvUI, EnhanceQoL... no per-addon setup.
--
-- 1.0.1: fixed an error from nameplate buff icons in a fight (a hidden on/off value was tested).
local ADDON, NS = ...
local db
local DEFAULTS = { on = true, scale = 100, gcd = false, all = false, color = { 1, 0.95, 0.4 } }

local function Print(m) DEFAULT_CHAT_FRAME:AddMessage("|cffffd100TwizCD|r: " .. tostring(m)) end
NS.Print = Print

------------------------------------------------------------------------
-- which cooldowns are action buttons
------------------------------------------------------------------------
local BUTTON_NAMES = { "^ActionButton", "^MultiBar", "^MultiAction", "^PetActionButton", "^StanceButton",
    "^BT4", "^Dominos", "^ElvUI_Bar", "^ElvUI_StanceBar", "^ElvUI_BarPet", "^EQOL", "^EnhanceQoL",
    "^OverrideActionBar", "^ExtraActionButton", "^LAB", "ActionButton%d" }
local function IsActionButton(btn)
    if not btn then return false end
    if btn.action ~= nil or btn._state_action ~= nil or btn.__LAB_Version ~= nil then return true end
    local name = btn.GetName and btn:GetName()
    if type(name) == "string" then
        for _, p in ipairs(BUTTON_NAMES) do if name:find(p) then return true end end
    end
    return false
end
NS.IsActionButton = IsActionButton

local known = setmetatable({}, { __mode = "k" })   -- [cooldown] = true once we've taken it on
local busy = false

local function Wanted(cd)
    if not db or not db.on then return false end
    local btn = cd.GetParent and cd:GetParent()
    if btn and (btn.chargeCooldown == cd or btn.lossOfControlCooldown == cd) then return false end
    if db.all then return true end
    return IsActionButton(btn)
end

local function Style(cd)
    local fs = cd.GetCountdownFontString and cd:GetCountdownFontString()
    if not fs then return end
    local btn = cd:GetParent()
    local w = btn and btn.GetWidth and btn:GetWidth()
    if type(w) ~= "number" or w <= 0 then w = 36 end
    local size = math.floor(w * 0.5 * (db.scale or 100) / 100 + 0.5)
    if size < 8 then size = 8 elseif size > 40 then size = 40 end
    if fs.SetFont then fs:SetFont(STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF", size, "THICKOUTLINE") end
    if fs.SetTextColor then fs:SetTextColor(db.color[1], db.color[2], db.color[3]) end
    if fs.ClearAllPoints then fs:ClearAllPoints(); fs:SetPoint("CENTER", cd, "CENTER", 0, 0) end
end

local function Apply(cd)
    if busy or not cd then return end
    if not Wanted(cd) then
        if known[cd] then
            known[cd] = nil
            busy = true; pcall(cd.SetHideCountdownNumbers, cd, true); busy = false
        end
        return
    end
    busy = true
    pcall(cd.SetHideCountdownNumbers, cd, false)
    -- no number for the global cooldown unless you ask for it
    if cd.SetMinimumCountdownDuration then pcall(cd.SetMinimumCountdownDuration, cd, db.gcd and 0 or 1600) end
    busy = false
    if not known[cd] or known[cd] ~= db.styleGen then
        known[cd] = db.styleGen
        pcall(Style, cd)
    end
end
NS.Apply = Apply

------------------------------------------------------------------------
-- hook the cooldown widget: every SetCooldown on any bar addon's button comes through here
------------------------------------------------------------------------
local hooked = false
local SETTERS = { "SetCooldown", "SetCooldownDuration", "SetCooldownFromDurationObject",
    "SetCooldownFromExpirationTime", "SetCooldownUNIX" }
local function Hook()
    if hooked then return end
    local probe = CreateFrame("Cooldown", nil, UIParent, "CooldownFrameTemplate")
    local mt = getmetatable(probe)
    local methods = mt and mt.__index
    if type(methods) ~= "table" then Print("couldn't reach the cooldown widget - numbers off"); return end
    hooked = true
    for _, m in ipairs(SETTERS) do
        if type(methods[m]) == "function" then hooksecurefunc(methods, m, Apply) end
    end
    -- a bar addon that turns the numbers back off (its own "hide numbers" option): turn them on again
    if type(methods.SetHideCountdownNumbers) == "function" then
        hooksecurefunc(methods, "SetHideCountdownNumbers", function(cd, hide)
            -- 1.0.1: only look at our own buttons' cooldowns, and never test a hidden-in-combat value
            -- (nameplate buff icons pass one - testing it is blocked and threw an error)
            if busy or not known[cd] then return end
            if issecretvalue and issecretvalue(hide) then return end
            if hide and Wanted(cd) then Apply(cd) end
        end)
    end
    NS.methods = methods
end

-- buttons that already have a cooldown running when you log in or reload
local PREFIXES = { "ActionButton", "MultiBarBottomLeftButton", "MultiBarBottomRightButton", "MultiBarRightButton",
    "MultiBarLeftButton", "MultiBar5Button", "MultiBar6Button", "MultiBar7Button", "PetActionButton",
    "StanceButton", "BT4Button", "BT4PetButton", "BT4StanceButton", "DominosActionButton" }
local function Sweep()
    for _, p in ipairs(PREFIXES) do
        for i = 1, (p == "BT4Button" and 180 or (p == "DominosActionButton" and 168 or 12)) do
            local b = _G[p .. i]
            local cd = b and (b.cooldown or _G[p .. i .. "Cooldown"])
            if cd then Apply(cd) end
        end
    end
    for cd in pairs(known) do Apply(cd) end
end
NS.Sweep = Sweep

local function Restyle()
    db.styleGen = (db.styleGen or 0) + 1
    Sweep()
end

------------------------------------------------------------------------
-- the game's "show cooldown numbers" setting has to be on for any number to show
------------------------------------------------------------------------
local function CVarOn(on)
    if not (GetCVar and SetCVar) then return end
    if on then
        if GetCVar("countdownForCooldowns") ~= "1" then
            db.cvarWas = db.cvarWas or GetCVar("countdownForCooldowns") or "0"
            SetCVar("countdownForCooldowns", "1")
        end
    elseif db.cvarWas then
        SetCVar("countdownForCooldowns", db.cvarWas)
        db.cvarWas = nil
    end
end

------------------------------------------------------------------------
-- events
------------------------------------------------------------------------
local ev = CreateFrame("Frame")
ev:RegisterEvent("ADDON_LOADED")
ev:RegisterEvent("PLAYER_LOGIN")
ev:RegisterEvent("PLAYER_ENTERING_WORLD")
ev:SetScript("OnEvent", function(_, event, a1)
    if event == "ADDON_LOADED" then
        if a1 ~= ADDON then return end
        TwizCDDB = TwizCDDB or {}
        db = TwizCDDB
        for k, v in pairs(DEFAULTS) do if db[k] == nil then db[k] = v end end
        db.styleGen = (db.styleGen or 0) + 1
        NS.db = db
    elseif event == "PLAYER_LOGIN" then
        Hook()
        if db.on then CVarOn(true) end
    elseif event == "PLAYER_ENTERING_WORLD" then
        C_Timer.After(1, Sweep)
    end
end)

------------------------------------------------------------------------
-- /tcd
------------------------------------------------------------------------
local HELP = "/tcd on | off | size 50-200 (text size %%, now %d) | gcd (numbers for the global cooldown too) | all (every cooldown, not just action buttons) | reset"
SLASH_TWIZCD1 = "/tcd"
SLASH_TWIZCD2 = "/twizcd"
SlashCmdList["TWIZCD"] = function(msg)
    local cmd, rest = (msg or ""):lower():match("^%s*(%S*)%s*(.-)%s*$")
    if cmd == "on" or cmd == "off" then
        db.on = cmd == "on"
        CVarOn(db.on)
        Sweep()
        Print("countdown numbers " .. cmd)
    elseif cmd == "size" then
        local n = tonumber(rest)
        if not n then Print("size is " .. db.scale .. "% - e.g. /tcd size 120"); return end
        db.scale = math.max(50, math.min(200, math.floor(n)))
        Restyle()
        Print("text size " .. db.scale .. "%")
    elseif cmd == "gcd" then
        db.gcd = not db.gcd; Sweep()
        Print("numbers for the global cooldown " .. (db.gcd and "on" or "off"))
    elseif cmd == "all" then
        db.all = not db.all; Sweep()
        Print(db.all and "numbers on every cooldown (bags, buffs, frames too)" or "numbers on action buttons only")
    elseif cmd == "reset" then
        for k, v in pairs(DEFAULTS) do db[k] = v end
        CVarOn(true); Restyle()
        Print("settings reset")
    else
        local n = 0
        for _ in pairs(known) do n = n + 1 end
        Print(("numbers %s, size %d%%, global cooldown %s, %s - %d buttons so far"):format(db.on and "on" or "off",
            db.scale, db.gcd and "on" or "off", db.all and "every cooldown" or "action buttons", n))
        Print(HELP:format(db.scale))
    end
end
TwizCD = NS
