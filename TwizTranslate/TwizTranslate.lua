-- TwizTranslate: type in English, your chat goes out in Spanish. Spanish chat from others gets a
-- rough English line under it. Everything happens inside the game (addons can't reach the internet).
-- /tt
local ADDON, NS = ...
local T = NS.T

local DEFAULTS = {
    enabled = true,       -- translate what you type
    incoming = true,      -- English gloss under Spanish chat
    showOriginal = true,  -- show what you typed next to your own translated line
    channels = { SAY = true, YELL = true, PARTY = true, RAID = true, RAID_WARNING = true, GUILD = true, OFFICER = true,
        WHISPER = true, CHANNEL = true, EMOTE = true, INSTANCE_CHAT = true },
    custom = {},          -- your own phrases: english = spanish
}
local CHAN_NAMES = { "SAY", "YELL", "PARTY", "RAID", "RAID_WARNING", "GUILD", "OFFICER", "WHISPER", "CHANNEL", "EMOTE", "INSTANCE_CHAT" }
local CHAN_ALIAS = { s = "SAY", say = "SAY", y = "YELL", yell = "YELL", p = "PARTY", party = "PARTY", r = "RAID", raid = "RAID",
    rw = "RAID_WARNING", g = "GUILD", guild = "GUILD", o = "OFFICER", officer = "OFFICER", w = "WHISPER", whisper = "WHISPER",
    tell = "WHISPER", c = "CHANNEL", channel = "CHANNEL", trade = "CHANNEL", general = "CHANNEL", e = "EMOTE", emote = "EMOTE",
    i = "INSTANCE_CHAT", instance = "INSTANCE_CHAT", bg = "INSTANCE_CHAT" }

local DB
local function Print(msg) DEFAULT_CHAT_FRAME:AddMessage("|cff8fe08fTwizTranslate|r: " .. tostring(msg)) end
local function now() return GetTime and GetTime() or 0 end

-- ------------------------------------------------------------------ your messages -> Spanish
local recent = {}   -- translated text -> { orig = english, t = time } (to show what you typed on the echo)
local recentN = 0
local function remember(es, en)
    recentN = recentN + 1
    if recentN > 60 then recent = {}; recentN = 0 end
    recent[es] = { orig = en, t = now() }
end

-- chat lines are capped at 255 bytes: split on spaces, never inside a link
local function splitChat(msg, limit)
    if #msg <= limit then return { msg } end
    local parts, cur = {}, ""
    local i, n = 1, #msg
    local pieces = {}
    while i <= n do
        local s, e = msg:find("^|c%x%x%x%x%x%x%x%x|H.-|h.-|h|r", i)
        if s then
            pieces[#pieces + 1] = msg:sub(s, e); i = e + 1
        else
            local c = msg:sub(i, i)
            if c == " " then pieces[#pieces + 1] = " "; i = i + 1
            else
                local s2, e2 = msg:find("^[^ |]+", i)
                if not s2 then s2, e2 = i, i end
                pieces[#pieces + 1] = msg:sub(s2, e2); i = e2 + 1
            end
        end
    end
    for _, p in ipairs(pieces) do
        if #cur + #p > limit and cur ~= "" then
            parts[#parts + 1] = (cur:gsub("%s+$", ""))
            cur = (p == " ") and "" or p
        else
            cur = cur .. p
        end
    end
    if cur:find("%S") then parts[#parts + 1] = (cur:gsub("^%s+", ""):gsub("%s+$", "")) end
    return parts
end
NS.splitChat = splitChat

local origSend
local function typedByPlayer()
    -- only translate what you type, not messages other addons send
    if not ChatEdit_GetActiveWindow then return true end
    return ChatEdit_GetActiveWindow() ~= nil
end

function NS.Translate(msg)
    local ok, res = pcall(T.ToSpanish, msg)
    if ok then return res end
    -- never block your message: send it as typed and let the error handler (TwizErrors) see the bug
    local eh = geterrorhandler and geterrorhandler()
    if eh then pcall(eh, res) end
    return nil
end

local function hookedSend(msg, chatType, language, target, ...)
    if DB and DB.enabled and type(msg) == "string" and msg ~= "" then
        local ct = (chatType or "SAY"):upper()
        if ct == "PARTY_LEADER" then ct = "PARTY" elseif ct == "RAID_LEADER" then ct = "RAID" elseif ct == "INSTANCE_CHAT_LEADER" then ct = "INSTANCE_CHAT" end
        if DB.channels[ct] and typedByPlayer() then
            local raw = msg:match("^!(.+)$")
            if raw then
                msg = raw -- "!text" goes out exactly as typed
            elseif not T.LooksSpanish(msg) then
                local es = NS.Translate(msg)
                if es and es ~= "" and es ~= msg then
                    local parts = splitChat(es, 255)
                    for k, p in ipairs(parts) do
                        remember(p, k == 1 and msg or "...")
                        if k < #parts then origSend(p, chatType, language, target, ...) end
                    end
                    msg = parts[#parts]
                end
            end
        end
    end
    return origSend(msg, chatType, language, target, ...)
end

-- ------------------------------------------------------------------ Spanish from others -> English line
local cache, cacheN = {}, 0
local function gloss(msg)
    local g = cache[msg]
    if g ~= nil then return g end
    g = false
    if T.LooksSpanish(msg) then
        local ok, en = pcall(T.ToEnglish, msg)
        if ok and en and en ~= "" and en:lower() ~= msg:lower() then g = en end
    end
    cacheN = cacheN + 1
    if cacheN > 200 then cache, cacheN = {}, 0 end
    cache[msg] = g
    return g
end
NS.gloss = gloss

local function chatFilter(self, event, msg, author, ...)
    if not DB or type(msg) ~= "string" then return false end
    local mine = recent[msg]
    if mine and now() - mine.t < 60 then
        if DB.showOriginal and mine.orig ~= "..." then
            return false, msg .. "  |cff9aa0a6(" .. mine.orig .. ")|r", author, ...
        end
        return false
    end
    if DB.incoming then
        local g = gloss(msg)
        if g then return false, msg .. "  |cff8fd0ff[EN: " .. g .. "]|r", author, ... end
    end
    return false
end
NS.chatFilter = chatFilter

local EVENTS = { "CHAT_MSG_SAY", "CHAT_MSG_YELL", "CHAT_MSG_PARTY", "CHAT_MSG_PARTY_LEADER", "CHAT_MSG_RAID",
    "CHAT_MSG_RAID_LEADER", "CHAT_MSG_RAID_WARNING", "CHAT_MSG_GUILD", "CHAT_MSG_OFFICER", "CHAT_MSG_WHISPER",
    "CHAT_MSG_WHISPER_INFORM", "CHAT_MSG_CHANNEL", "CHAT_MSG_EMOTE", "CHAT_MSG_INSTANCE_CHAT", "CHAT_MSG_INSTANCE_CHAT_LEADER" }

-- ------------------------------------------------------------------ custom phrases
local function norm(s) return (s or ""):lower():gsub("[%p]", function(c) return c == "'" and "'" or " " end):gsub("%s+", " "):gsub("^ ", ""):gsub(" $", "") end
local function loadCustom()
    T.custom = {}
    for en, es in pairs(DB.custom) do
        T.custom[norm(en)] = es
        T.addRev(es, en, "phrase", true)
    end
end

-- ------------------------------------------------------------------ slash command
local function onoff(v) return v and "|cff8fe08fon|r" or "|cffff6060off|r" end
local function status()
    Print("translate what you type: " .. onoff(DB.enabled) .. "   English under Spanish chat: " .. onoff(DB.incoming)
        .. "   show what you typed: " .. onoff(DB.showOriginal))
    local on = {}
    for _, c in ipairs(CHAN_NAMES) do if DB.channels[c] then on[#on + 1] = c:lower() end end
    Print("channels: " .. (#on > 0 and table.concat(on, ", ") or "none"))
end
local function help()
    Print("type in English as usual - it goes out in Spanish. Start a line with ! to send it exactly as typed.")
    Print("/tt  on/off   -   /tt in  English line under Spanish chat   -   /tt orig  show what you typed")
    Print("/tt test <english>  preview   -   /tt es <spanish>  what it means")
    Print("/tt add <english> = <spanish>  your own fix   -   /tt del <english>   -   /tt list")
    Print("/tt chan <say/party/guild/whisper/raid/trade...>  turn one chat type on/off   -   /tt status")
    Print("It's a built-in dictionary with grammar rules, not Google: short, simple sentences work best.")
end

SLASH_TWIZTRANSLATE1 = "/tt"
SLASH_TWIZTRANSLATE2 = "/translate"
SlashCmdList["TWIZTRANSLATE"] = function(input)
    if not DB then return end
    input = (input or ""):gsub("^%s+", ""):gsub("%s+$", "")
    local cmd, rest = input:match("^(%S*)%s*(.-)$")
    cmd = (cmd or ""):lower()
    if cmd == "" then
        DB.enabled = not DB.enabled
        Print("translate what you type: " .. onoff(DB.enabled))
    elseif cmd == "on" or cmd == "off" then
        DB.enabled = (cmd == "on")
        Print("translate what you type: " .. onoff(DB.enabled))
    elseif cmd == "in" or cmd == "incoming" then
        DB.incoming = not DB.incoming
        Print("English line under Spanish chat: " .. onoff(DB.incoming))
    elseif cmd == "orig" or cmd == "original" then
        DB.showOriginal = not DB.showOriginal
        Print("show what you typed next to your line: " .. onoff(DB.showOriginal))
    elseif cmd == "test" or cmd == "t" then
        if rest == "" then Print("usage: /tt test where is the auction house") return end
        Print("|cff9aa0a6" .. rest .. "|r  ->  " .. tostring(NS.Translate(rest)))
    elseif cmd == "es" or cmd == "en" then
        if rest == "" then Print("usage: /tt es dónde está el buzón") return end
        local ok, en = pcall(T.ToEnglish, rest)
        Print("|cff9aa0a6" .. rest .. "|r  ->  " .. tostring(ok and en or "?"))
    elseif cmd == "add" then
        local en, es = rest:match("^(.-)%s*=%s*(.+)$")
        if not en or en == "" then Print("usage: /tt add good morning guys = buenos días chicos") return end
        DB.custom[norm(en)] = es
        loadCustom()
        Print("saved: |cff9aa0a6" .. norm(en) .. "|r -> " .. es)
    elseif cmd == "del" or cmd == "remove" then
        local key = norm(rest)
        if DB.custom[key] then DB.custom[key] = nil; loadCustom(); Print("removed: " .. key)
        else Print("no custom phrase '" .. key .. "' (see /tt list)") end
    elseif cmd == "list" then
        local n = 0
        for en, es in pairs(DB.custom) do Print("  " .. en .. " = " .. es); n = n + 1 end
        if n == 0 then Print("no custom phrases yet - /tt add english = español") end
    elseif cmd == "chan" or cmd == "channel" then
        local c = CHAN_ALIAS[rest:lower()] or (DB.channels[rest:upper()] ~= nil and rest:upper())
        if not c then status(); Print("usage: /tt chan party") return end
        DB.channels[c] = not DB.channels[c]
        Print(c:lower() .. ": " .. onoff(DB.channels[c]))
    elseif cmd == "status" then
        status()
    else
        help()
    end
end

-- ------------------------------------------------------------------ start up
local f = CreateFrame("Frame")
f:RegisterEvent("ADDON_LOADED")
f:SetScript("OnEvent", function(self, event, name)
    if name ~= ADDON then return end
    self:UnregisterEvent("ADDON_LOADED")
    TwizTranslateDB = TwizTranslateDB or {}
    DB = TwizTranslateDB
    for k, v in pairs(DEFAULTS) do
        if DB[k] == nil then
            if type(v) == "table" then local c = {}; for a, b in pairs(v) do c[a] = b end; DB[k] = c else DB[k] = v end
        end
    end
    for c, v in pairs(DEFAULTS.channels) do if DB.channels[c] == nil then DB.channels[c] = v end end
    T.buildReverse()
    loadCustom()
    origSend = SendChatMessage
    SendChatMessage = hookedSend
    if ChatFrame_AddMessageEventFilter then
        for _, e in ipairs(EVENTS) do ChatFrame_AddMessageEventFilter(e, chatFilter) end
    end
end)

TwizTranslate = NS
