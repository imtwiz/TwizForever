-- TwizSwap 1.3.0: dead-rare alert. A rare you can see that's already dead (target, mouseover, a nameplate,
-- or the minimap's rare marker when the game says it's dead) makes the bar flash "Rare dead - swap" for
-- a minute, with a sound and a warning on screen. One click on the bar swaps layers; the rare may still
-- be up on the next one. Works with or without RareScanner. Each rare alerts once per 5 minutes.
local ADDON, NS = ...

local ALERT_FOR = 60       -- seconds the bar flashes
local REPEAT_AFTER = 300   -- the same rare alerts again after this
local RARE = { rare = true, rareelite = true, worldboss = true }

local alert          -- { name =, at = }
local told = {}      -- [name] = time
local shownForAlert = false

local function Secret(v) return issecretvalue and issecretvalue(v) end
local function Str(v) return type(v) == "string" and not Secret(v) and v ~= "" end

function NS.RareAlert()
    if alert and GetTime() - alert.at > ALERT_FOR then NS.ClearRare() end
    return alert and alert.name
end

function NS.ClearRare()
    alert = nil
    local f = _G.TwizSwapFrame
    if f then
        f:SetAlpha(1)
        if shownForAlert then shownForAlert = false; if NS.db and NS.db.shown == false then f:Hide() end end
    end
    if NS.Refresh then NS.Refresh() end
end

local function InInstance()
    local inInst = IsInInstance and IsInInstance()
    return inInst and not Secret(inInst)
end

local function Alert(name, how)
    local db = NS.db
    if not db or db.rares == false or not Str(name) or InInstance() then return end
    local now = GetTime()
    if told[name] and now - told[name] < REPEAT_AFTER then return end
    told[name] = now
    alert = { name = name, at = now }
    if db.chat ~= false then
        DEFAULT_CHAT_FRAME:AddMessage(("|cff33ccffTwizSwap|r: |cffff66ff%s is dead on this layer|r (%s) - click the TwizSwap bar to swap and look for it on another layer."):format(name, how))
    end
    if RaidNotice_AddMessage and RaidWarningFrame and ChatTypeInfo then
        pcall(RaidNotice_AddMessage, RaidWarningFrame, name .. " is dead - click TwizSwap to change layer", ChatTypeInfo["RAID_WARNING"])
    end
    if PlaySound and SOUNDKIT then pcall(PlaySound, SOUNDKIT.RAID_WARNING or 8959, "Master") end
    local f = _G.TwizSwapFrame
    if f and not f:IsShown() then shownForAlert = true; f:Show() end
    if NS.Refresh then NS.Refresh() end
end
NS.RareSeen = Alert

-- a unit: rare and dead?
local function CheckUnit(unit)
    if not unit or not (UnitExists and UnitExists(unit)) then return end
    local c = UnitClassification and UnitClassification(unit)
    if Secret(c) or not RARE[c] then return end
    local dead = UnitIsDead and UnitIsDead(unit)
    if Secret(dead) or not dead then return end
    if UnitIsPlayer and UnitIsPlayer(unit) then return end
    Alert(UnitName(unit), unit == "target" and "your target" or (unit == "mouseover" and "under your mouse" or "nameplate"))
end
NS.CheckRareUnit = CheckUnit

-- the minimap's rare markers (vignettes): some say when the rare is dead
local function CheckVignettes()
    local V = C_VignetteInfo
    if not (V and V.GetVignettes and V.GetVignetteInfo) then return end
    for _, guid in ipairs(V.GetVignettes() or {}) do
        local ok, info = pcall(V.GetVignetteInfo, guid)
        if ok and type(info) == "table" and info.isDead == true and not Secret(info.isDead) then
            Alert(info.name, "map marker")
        end
    end
end
NS.CheckRareVignettes = CheckVignettes

local ev = CreateFrame("Frame")
for _, e in ipairs({ "PLAYER_TARGET_CHANGED", "UPDATE_MOUSEOVER_UNIT", "NAME_PLATE_UNIT_ADDED", "UNIT_HEALTH",
    "VIGNETTE_MINIMAP_UPDATED", "VIGNETTES_UPDATED", "ZONE_CHANGED_NEW_AREA", "SHARD_TRANSFER" }) do
    pcall(ev.RegisterEvent, ev, e)
end
ev:SetScript("OnEvent", function(_, event, a1)
    if not NS.db or NS.db.rares == false then return end
    if event == "PLAYER_TARGET_CHANGED" then CheckUnit("target")
    elseif event == "UPDATE_MOUSEOVER_UNIT" then CheckUnit("mouseover")
    elseif event == "NAME_PLATE_UNIT_ADDED" then CheckUnit(a1)
    elseif event == "UNIT_HEALTH" then
        -- a rare dying in front of you (target or a nameplate)
        if a1 == "target" or (type(a1) == "string" and not Secret(a1) and a1:find("^nameplate")) then CheckUnit(a1) end
    elseif event == "VIGNETTE_MINIMAP_UPDATED" or event == "VIGNETTES_UPDATED" then CheckVignettes()
    elseif event == "ZONE_CHANGED_NEW_AREA" or event == "SHARD_TRANSFER" then
        told = {}   -- a new layer or zone: the same rare may be up here
        if alert then NS.ClearRare() end
    end
end)

-- the bar pulses while the alert is on
local pulse = CreateFrame("Frame")
local t = 0
pulse:SetScript("OnUpdate", function(_, el)
    if not alert then return end
    t = t + el
    local f = _G.TwizSwapFrame
    if not f then return end
    if not NS.RareAlert() then return end
    f:SetAlpha(0.55 + 0.45 * math.abs(math.sin(t * 4)))
end)
