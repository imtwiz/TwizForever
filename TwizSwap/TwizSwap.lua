-- TwizSwap: layer swaps for WoW: Forever, written for the Twiz addons.
--
-- How a layer swap works in this game: you join a group led by someone on another layer and the
-- game moves you to theirs. TwizSwap does that with one click (or key):
--   1. You're in a group? It leaves it first, in the same click.
--   2. It asks for an invite in the public "layer" channel ("inv layer pls") - the channel other
--      layer addons' hosts listen to, so their hosts answer too - and, if you like, in General
--      and your guild.
--   3. A host's invite for your ask is accepted for you. An invite the game itself marks as
--      coming from your own layer is declined (joining wouldn't move you) and the ask goes on.
--   4. Once you've moved, it leaves the host's group (3 seconds after joining - /ts leave - because
--      leaving the moment you join can drop you back on your old layer).
-- No cooldowns, timers or swap limits of its own: it asks in a fight, while dead, as often as you
-- click. Whatever the game itself refuses, it refuses.
--
-- 1.2.0: with LayerSwap installed, TwizSwap is its face instead: a click is LayerSwap's own Swap (its
-- hosts answer it), right-click is LayerSwap's Host on/off, and LayerSwap's windows stay hidden.
-- /ts own switches back to TwizSwap's own engine below; /ts lsui lets LayerSwap's window show again.
--
-- 1.3.0: a rare that's already dead (seen on your target, mouseover, a nameplate or the minimap's rare
-- marker) makes the bar flash "Rare dead - swap" with a sound and a warning: one click swaps you to
-- another layer, where it may still be up. /ts rares turns it off.
--
-- Hosting: with Host on, TwizSwap invites players who ask for a layer in the layer channel or by
-- whisper ("inv layer"), so others can swap through you.
--
-- The game wants a real click or key press behind a chat line, a channel join and leaving
-- a group together with asking - so all of that happens inside the click, never on a timer.
local ADDON, NS = ...
local db

local CHANNEL = "layer"
local ASK_LINE = "inv layer pls"
local ASK_WAIT = 90          -- how long an ask is kept waiting for an invite (only so a late invite isn't taken for an old ask)
local DEFAULTS = { host = true, leaveAfter = 3, general = false, guild = false, shown = true, chat = true, rares = true }

local function Print(m) DEFAULT_CHAT_FRAME:AddMessage("|cff33ccffTwizSwap|r: " .. tostring(m)) end
NS.Print = Print

local function Log(...)
    if not db then return end
    db.log = db.log or {}
    local parts = {}
    for i = 1, select("#", ...) do parts[#parts + 1] = tostring((select(i, ...))) end
    db.log[#db.log + 1] = date("%H:%M:%S") .. " " .. table.concat(parts, " ")
    while #db.log > 150 do table.remove(db.log, 1) end
end
NS.Log = Log

local function IsStr(v) return type(v) == "string" and not (issecretvalue and issecretvalue(v)) end
local function Me() return UnitName("player") end
local function SameName(a, b)
    if not (IsStr(a) and IsStr(b)) then return false end
    local function base(n) return (n:match("^([^%-]+)") or n):lower() end
    return base(a) == base(b)
end
local function InInstance()
    local inInst, kind = IsInInstance()
    return inInst and kind ~= "none"
end

------------------------------------------------------------------------
-- the state of your own ask
------------------------------------------------------------------------
local ask          -- { at, inviter, joinedAt, moved }
local status, statusAt = "Ready.", 0
local function SetStatus(s) status, statusAt = s, GetTime(); if NS.Refresh then NS.Refresh() end end
NS.Status = function() return status end
NS.Ask = function() return ask end

local function LeaveGroup()
    local f = (C_PartyInfo and C_PartyInfo.LeaveParty) or LeaveParty
    if f then pcall(f) end
end

local function ChannelIndex()
    local id = GetChannelName(CHANNEL)
    return (type(id) == "number" and id > 0) and id or nil
end

------------------------------------------------------------------------
-- 1.2.0: LayerSwap as the engine, TwizSwap as the face. With LayerSwap installed (and /ts own off),
-- a click is LayerSwap's own Swap - its hosts answer it - and LayerSwap's windows (panel, mini bar,
-- minimap button) are kept hidden. Right-click turns LayerSwap's hosting on/off; TwizSwap doesn't
-- host itself then (no double invites).
------------------------------------------------------------------------
local HIDE = { "LayerSwapPanel", "LayerSwapMini", "LayerSwapMiniLogo", "LibDBIcon10_LayerSwap" }
local hooked = {}
function NS.UseLayerSwap()
    return db and not db.own and type(_G.LayerSwap_SwapKey) == "function"
end
local function KeepHidden()
    if not NS.UseLayerSwap() or db.showLayerSwap then return end
    for _, name in ipairs(HIDE) do
        local f = _G[name]
        if f and f.Hide then
            if f:IsShown() then f:Hide() end
            if not hooked[f] then
                hooked[f] = true
                hooksecurefunc(f, "Show", function(self)
                    if NS.UseLayerSwap() and not db.showLayerSwap then self:Hide() end
                end)
            end
        end
    end
end
NS.KeepHidden = KeepHidden
local function LSButton(name)
    local b = _G[name]
    return b and b.GetText and b or nil
end
-- LayerSwap's Swap button text, as its panel would show it ("Swap layer", "Leave group & swap", "Stop"...)
function NS.LayerSwapLabel()
    local b = LSButton("LayerSwapPanelSwapButton")
    local t = b and b:GetText()
    return (type(t) == "string" and t ~= "") and t or "Swap layer"
end
function NS.LayerSwapHosting()
    return type(LayerSwapDB) == "table" and LayerSwapDB.hosting and true or false
end
function NS.LayerSwapToggleHost()
    local b = LSButton("LayerSwapPanelHostButton")
    if b and b:GetScript("OnClick") then b:GetScript("OnClick")(b)
    elseif SlashCmdList and SlashCmdList.LAYERSWAP then SlashCmdList.LAYERSWAP("host") end
    KeepHidden()
end

-- 1. the click: leave a group, ask
function NS.Swap(via)
    if not db then return end
    if NS.ClearRare then NS.ClearRare() end
    if NS.UseLayerSwap() then
        Log("LayerSwap swap", via or "?")
        _G.LayerSwap_SwapKey()   -- LayerSwap's own key: asks, accepts, leaves (with your edits to it)
        KeepHidden()
        if NS.Refresh then NS.Refresh() end
        return
    end
    if InInstance() then SetStatus("No layers in an instance - swap in the open world."); return end
    local now = GetTime()
    if IsInGroup() then
        LeaveGroup()
        Log("left the group to ask")
    end
    ask = { at = now }
    local id = ChannelIndex()
    if not id then
        pcall(JoinChannelByName, CHANNEL)
        id = ChannelIndex()
    end
    local sent = {}
    if id then
        local ok = pcall(SendChatMessage, ASK_LINE, "CHANNEL", nil, id)
        if ok then sent[#sent + 1] = "the layer channel" end
    end
    if db.general then
        local ok = pcall(SendChatMessage, ASK_LINE, "CHANNEL", nil, 1)
        if ok then sent[#sent + 1] = "General" end
    end
    if db.guild and IsInGuild() then
        local ok = pcall(SendChatMessage, ASK_LINE, "GUILD")
        if ok then sent[#sent + 1] = "your guild" end
    end
    Log("ask", via or "?", #sent > 0 and table.concat(sent, ", ") or "nowhere yet")
    if #sent == 0 then
        SetStatus("Joining the layer channel - press Swap again.")
        ask = nil
        return
    end
    SetStatus("Asking for a swap (" .. table.concat(sent, ", ") .. ")...")
end

function TwizSwap_Swap() NS.Swap("key") end

-- 4. leaving the host's group once you've moved
local function LeaveAfterSwap(why)
    if not ask or not ask.joinedAt then return end
    if IsInGroup() then LeaveGroup() end
    Log("left the host's group", why)
    SetStatus(ask.moved and "Swapped to a new layer. Left the group." or "Left the host's group (" .. why .. ").")
    if db.chat then Print(ask.moved and "swapped to a new layer." or "left the host's group.") end
    ask = nil
end
NS.LeaveAfterSwap = LeaveAfterSwap

local function ScheduleLeave(delay)
    if not ask or db.leaveAfter == false then return end
    local token = ask
    if delay <= 0 then return LeaveAfterSwap("joined") end
    C_Timer.After(delay, function() if ask == token then LeaveAfterSwap("after " .. delay .. " s") end end)
end

------------------------------------------------------------------------
-- hosting: invite players who ask
------------------------------------------------------------------------
local QUESTION = { what = true, which = true, how = true, who = true, why = true }
local TRADE = { wts = true, wtb = true, lfm = true, lfg = true, selling = true, buying = true, recruiting = true }
-- a line asking for a layer invite (our own rule: a layer word or an invite word, not a question or trade)
function NS.IsAsk(text, where)
    if not IsStr(text) then return false end
    local lower = text:lower()
    local w = {}
    for word in lower:gmatch("%a+") do w[word] = true end
    for word in pairs(w) do if QUESTION[word] or TRADE[word] then return false end end
    local layer = w.layer or w.layers
    local wants = w.inv or w.invite or w.swap or w.hop or w.pls or w.please or w.need
    if where == "general" then return layer and wants and #lower <= 60 end
    return layer or w.inv or w.invite
end

local lastInvite = {}   -- [name] = the ask line's time - one invite per ask, not per echo
local function CanHost()
    if not db or not db.host then return false end
    if NS.UseLayerSwap() then return false end            -- LayerSwap hosts instead
    if ask then return false end                          -- you're asking yourself
    if InInstance() then return false end
    if IsInGroup() then
        if not UnitIsGroupLeader("player") then return false end
        if (GetNumGroupMembers() or 0) >= 5 then return false end
        if IsInRaid() then return false end
    end
    return true
end
NS.CanHost = CanHost

function NS.Invite(name, where)
    if not CanHost() or SameName(name, Me()) then return false end
    local now = GetTime()
    if lastInvite[name] and now - lastInvite[name] < 2 then return false end   -- the same line heard twice
    lastInvite[name] = now
    local f = (C_PartyInfo and C_PartyInfo.InviteUnit) or InviteUnit
    if not f then return false end
    local ok = pcall(f, name)
    Log("invited", name, where, ok and "" or "(refused)")
    if ok and db.chat then Print("invited " .. name .. " for a layer swap (" .. where .. ")") end
    return ok
end

------------------------------------------------------------------------
-- events
------------------------------------------------------------------------
local ev = CreateFrame("Frame")
for _, e in ipairs({ "ADDON_LOADED", "PLAYER_LOGIN", "CHAT_MSG_CHANNEL", "CHAT_MSG_WHISPER", "PARTY_INVITE_REQUEST",
    "GROUP_JOINED", "GROUP_ROSTER_UPDATE", "GROUP_LEFT", "SHARD_TRANSFER_IMMINENT", "SHARD_TRANSFER" }) do
    pcall(ev.RegisterEvent, ev, e)
end

local function HidePopup()
    if StaticPopup_Hide then pcall(StaticPopup_Hide, "PARTY_INVITE") end
end

ev:SetScript("OnEvent", function(_, event, a1, a2, a3, a4, a5, a6, a7, a8, a9)
    if event == "ADDON_LOADED" then
        if a1 ~= ADDON then return end
        TwizSwapDB = TwizSwapDB or {}
        db = TwizSwapDB
        -- 1.1.1: 3 s (was 6) - an old default of 6 moves along; a time you set yourself stays
        if db.leaveAfter == 6 and not db.leaveSet then db.leaveAfter = 3 end
        for k, v in pairs(DEFAULTS) do if db[k] == nil then db[k] = v end end
        NS.db = db
        return
    end
    if not db then return end
    if event == "PLAYER_LOGIN" then
        if NS.BuildUI then NS.BuildUI() end
        -- LayerSwap builds its windows as it goes: keep catching them (cheap - a few name lookups a second)
        if C_Timer and C_Timer.NewTicker then C_Timer.NewTicker(1, function() pcall(NS.KeepHidden) end) end
        return
    end
    local now = GetTime()
    if ask and not ask.joinedAt and now - ask.at > ASK_WAIT then
        ask = nil
        SetStatus("No host answered - press Swap to ask again.")
    end

    if event == "CHAT_MSG_CHANNEL" then
        -- a1 text, a2 sender, a9 channel base name
        local base = IsStr(a9) and a9:lower() or nil
        if base == CHANNEL and NS.IsAsk(a1, "layer") then NS.Invite(a2, "layer channel") end
    elseif event == "CHAT_MSG_WHISPER" then
        if NS.IsAsk(a1, "whisper") then NS.Invite(a2, "whisper") end

    elseif event == "PARTY_INVITE_REQUEST" then
        -- 3. a host's invite for our ask: accepted; one the game marks as from our own layer: declined
        if not ask or ask.joinedAt then return end
        local name = IsStr(a1) and a1 or "?"
        local sameLayer = (a6 == false) and not (issecretvalue and issecretvalue(a6))
        if sameLayer then
            pcall(DeclineGroup); HidePopup(); C_Timer.After(0, HidePopup)
            Log("declined", name, "same layer")
            SetStatus(name .. " is on your layer - declined, still asking.")
            return
        end
        local ok = pcall(AcceptGroup)
        HidePopup(); C_Timer.After(0, HidePopup)
        ask.inviter = name
        Log("accepted", name, ok and "" or "(refused)")
        SetStatus("Joining " .. name .. "'s group...")

    elseif event == "GROUP_JOINED" or event == "GROUP_ROSTER_UPDATE" then
        if ask and ask.inviter and not ask.joinedAt and IsInGroup() then
            ask.joinedAt = now
            Log("joined", ask.inviter)
            SetStatus("In " .. ask.inviter .. "'s group - moving you to their layer...")
            if type(db.leaveAfter) == "number" then ScheduleLeave(db.leaveAfter) end
        end

    elseif event == "SHARD_TRANSFER_IMMINENT" or event == "SHARD_TRANSFER" then
        if ask and ask.joinedAt then
            ask.moved = true
            Log("moved", event)
            SetStatus("Moving to " .. (ask.inviter or "the host") .. "'s layer...")
        end

    elseif event == "GROUP_LEFT" then
        if ask and ask.joinedAt then
            Log("group gone")
            SetStatus("Swapped - the group is gone.")
            ask = nil
        end
    end
    if NS.Refresh then NS.Refresh() end
end)

------------------------------------------------------------------------
-- the bar (1.1.0: a small bar, like other layer addons' mini bars)
--   left-click: swap (or leave the host's group once you're in it)
--   right-click: hosting on/off      shift-drag: move it
--   hover: what's going on
------------------------------------------------------------------------
local frame
local Short0
local function Short()
    local label, r, g, b = Short0()
    -- 1.3.0: a dead rare takes over the bar while nothing else is going on
    if NS.RareAlert and NS.RareAlert() and r == 0.4 and g == 0.9 then return "Rare dead - swap", 1, 0.35, 1 end
    return label, r, g, b
end
Short0 = function()
    if NS.UseLayerSwap() then
        local t = NS.LayerSwapLabel()
        local lower = t:lower()
        if lower:find("stop") or lower:find("ask") then return t, 1, 0.82, 0 end
        if lower:find("leave") then return t, 1, 0.5, 0.2 end
        if lower:find("combat") or lower:find("wait") or lower:find("reading") then return t, 0.7, 0.7, 0.7 end
        return t, 0.4, 0.9, 0.4
    end
    if ask and ask.joinedAt and IsInGroup() then return "Leave group", 0.3, 0.6, 1 end
    if ask then return "Asking...", 1, 0.82, 0 end
    if IsInGroup() then return "Leave & swap", 1, 0.5, 0.2 end
    return "Swap layer", 0.4, 0.9, 0.4
end

function NS.BuildUI()
    if frame then return end
    frame = CreateFrame("Button", "TwizSwapFrame", UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
    frame:SetSize(112, 20)
    frame:SetFrameStrata("MEDIUM")
    if frame.SetBackdrop then
        frame:SetBackdrop({ bgFile = "Interface\\Tooltips\\UI-Tooltip-Background", edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
            tile = true, tileSize = 8, edgeSize = 8, insets = { left = 2, right = 2, top = 2, bottom = 2 } })
        frame:SetBackdropColor(0.04, 0.05, 0.08, 0.8)
        frame:SetBackdropBorderColor(0.25, 0.25, 0.3, 0.9)
    end
    local p = db.pos
    if p then frame:SetPoint(p[1], UIParent, p[2], p[3], p[4]) else frame:SetPoint("TOP", UIParent, "TOP", 0, -120) end
    frame:SetMovable(true); frame:SetClampedToScreen(true)
    frame:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", function(self) if IsShiftKeyDown() then self.moving = true; self:StartMoving() end end)
    frame:SetScript("OnDragStop", function(self)
        if not self.moving then return end
        self.moving = nil
        self:StopMovingOrSizing()
        local a, _, b, x, y = self:GetPoint()
        db.pos = { a, b, x, y }
    end)

    -- host dot on the left: green = hosting, grey = not
    frame.dot = frame:CreateTexture(nil, "OVERLAY")
    frame.dot:SetSize(8, 8)
    frame.dot:SetPoint("LEFT", 7, 0)
    frame.dot:SetTexture("Interface\\Buttons\\WHITE8X8")
    frame.text = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    frame.text:SetPoint("LEFT", frame.dot, "RIGHT", 6, 0)
    frame.text:SetPoint("RIGHT", -6, 0)
    frame.text:SetJustifyH("CENTER")
    frame:SetHighlightTexture("Interface\\Buttons\\UI-Listbox-Highlight2", "ADD")
    local hl = frame:GetHighlightTexture()
    if hl then hl:SetAlpha(0.25); hl:ClearAllPoints(); hl:SetPoint("TOPLEFT", 3, -3); hl:SetPoint("BOTTOMRIGHT", -3, 3) end

    frame:SetScript("OnClick", function(_, button)
        if button == "RightButton" and NS.UseLayerSwap() then
            NS.LayerSwapToggleHost()
            NS.Refresh()
            if GameTooltip:IsOwned(frame) then frame:GetScript("OnEnter")(frame) end
            return
        end
        if button == "LeftButton" and NS.UseLayerSwap() then NS.Swap("button"); return end
        if button == "RightButton" then
            db.host = not db.host
            Print("hosting " .. (db.host and "on" or "off"))
            NS.Refresh()
            if GameTooltip:IsOwned(frame) then frame:GetScript("OnEnter")(frame) end
            return
        end
        if ask and ask.joinedAt and IsInGroup() then LeaveAfterSwap("by hand") else NS.Swap("button") end
    end)
    frame:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
        GameTooltip:SetText("TwizSwap")
        local rare = NS.RareAlert and NS.RareAlert()
        if rare then GameTooltip:AddLine(rare .. " is dead on this layer - click to swap and look for it on another.", 1, 0.5, 1, true) end
        if NS.UseLayerSwap() then
            GameTooltip:AddLine("Asking through LayerSwap (its window hidden).", 0.6, 0.8, 1, true)
            GameTooltip:AddLine(NS.LayerSwapLabel(), 1, 1, 1, true)
            GameTooltip:AddLine(" ")
            GameTooltip:AddDoubleLine("LayerSwap hosting", NS.LayerSwapHosting() and "|cff40ff40on|r" or "|cff999999off|r")
            GameTooltip:AddLine(" ")
            GameTooltip:AddLine("Left-click: swap   Right-click: hosting   Shift-drag: move", 0.6, 0.6, 0.6, true)
            GameTooltip:Show()
            return
        end
        GameTooltip:AddLine(status, 1, 1, 1, true)
        GameTooltip:AddLine(" ")
        GameTooltip:AddDoubleLine("Hosting", db.host and "|cff40ff40on|r" or "|cff999999off|r")
        GameTooltip:AddDoubleLine("Leave host's group", db.leaveAfter == false and "off" or (db.leaveAfter .. " s after joining"))
        GameTooltip:AddLine(" ")
        GameTooltip:AddLine("Left-click: swap   Right-click: hosting   Shift-drag: move", 0.6, 0.6, 0.6, true)
        GameTooltip:Show()
    end)
    frame:SetScript("OnLeave", function() GameTooltip:Hide() end)

    local t = 0
    frame:SetScript("OnUpdate", function(_, el)
        t = t + el
        if t < 0.5 then return end
        t = 0
        NS.Refresh()
    end)
    frame:SetShown(db.shown ~= false)
    NS.Refresh()
end

-- 1.1.2: an ask nobody answered ends after ASK_WAIT even with nothing else happening (it used to wait for the
-- next game event, so the bar could sit on "Asking..." for good)
local function Expire()
    if ask and not ask.joinedAt and GetTime() - ask.at > ASK_WAIT then
        ask = nil
        Log("no host answered")
        status, statusAt = "No host answered - click to ask again.", GetTime()
    end
end
NS.Expire = Expire

function NS.Refresh()
    Expire()
    if not frame then return end
    local label, r, g, b = Short()
    frame.text:SetText(label)
    frame.text:SetTextColor(r, g, b)
    KeepHidden()
    local hosting = NS.UseLayerSwap() and NS.LayerSwapHosting() or (not NS.UseLayerSwap() and db.host)
    if hosting then frame.dot:SetVertexColor(0.25, 1, 0.25) else frame.dot:SetVertexColor(0.4, 0.4, 0.4) end
end
NS.Short = Short

function TwizSwap_Toggle()
    if not frame then NS.BuildUI() end
    db.shown = not frame:IsShown()
    frame:SetShown(db.shown)
end

------------------------------------------------------------------------
-- /ts
------------------------------------------------------------------------
_G["BINDING_HEADER_TWIZSWAP"] = "TwizSwap"
_G["BINDING_NAME_TWIZSWAP_SWAP"] = "Swap layer (leaves a group first)"
_G["BINDING_NAME_TWIZSWAP_TOGGLE"] = "Show or hide the TwizSwap window"

local function onoff(v) return v and "on" or "off" end
local HELP = "/ts swap | show | host on|off | leave <seconds>|off | general on|off | guild on|off | rares | own | lsui | chat | log | status"
SLASH_TWIZSWAP1 = "/ts"
SLASH_TWIZSWAP2 = "/twizswap"
SlashCmdList["TWIZSWAP"] = function(msg)
    local cmd, rest = (msg or ""):lower():match("^%s*(%S*)%s*(.-)%s*$")
    if cmd == "swap" then NS.Swap("slash")
    elseif cmd == "" or cmd == "show" or cmd == "hide" then TwizSwap_Toggle()
    elseif cmd == "host" then
        db.host = rest == "" and not db.host or rest == "on"
        Print("hosting " .. onoff(db.host) .. (db.host and " - you invite players who ask for a layer" or "")); NS.Refresh()
    elseif cmd == "leave" then
        if rest == "off" then db.leaveAfter = false
        elseif tonumber(rest) then db.leaveAfter = math.max(0, tonumber(rest)) end
        db.leaveSet = true
        Print(db.leaveAfter == false and "you stay in the host's group after a swap (leave it yourself)"
            or ("you leave the host's group " .. db.leaveAfter .. " s after joining"))
    elseif cmd == "general" or cmd == "guild" then
        db[cmd] = rest == "" and not db[cmd] or rest == "on"
        Print("also ask in " .. (cmd == "general" and "General" or "your guild") .. ": " .. onoff(db[cmd]))
    elseif cmd == "chat" then
        db.chat = not db.chat; Print("chat lines " .. onoff(db.chat))
    elseif cmd == "own" then
        db.own = not db.own
        Print(db.own and "asking and hosting with TwizSwap's own engine (LayerSwap's hosts won't answer it)"
            or "asking through LayerSwap again (its window hidden)")
        NS.Refresh()
    elseif cmd == "lsui" then
        db.showLayerSwap = not db.showLayerSwap
        Print("LayerSwap's own window " .. (db.showLayerSwap and "allowed (/ls to open it)" or "hidden"))
        NS.Refresh()
    elseif cmd == "log" then
        local l = db.log or {}
        Print(#l == 0 and "the log is empty" or ("last " .. math.min(20, #l) .. " lines:"))
        for i = math.max(1, #l - 19), #l do DEFAULT_CHAT_FRAME:AddMessage("  " .. l[i]) end
    elseif cmd == "rares" then
        db.rares = not db.rares
        Print("dead-rare alerts " .. onoff(db.rares) .. (db.rares and " - the bar flashes when a rare you see is already dead" or ""))
        if not db.rares then NS.ClearRare() end
    elseif cmd == "status" then
        Print(status)
        Print(("host %s, leave after %s, General %s, guild %s"):format(onoff(db.host),
            db.leaveAfter == false and "off" or (db.leaveAfter .. " s"), onoff(db.general), onoff(db.guild)))
    else
        Print(HELP)
    end
end
TwizSwap = NS
