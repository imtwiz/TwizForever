-- TwizTranslate: type in English, your chat goes out in Spanish, French, German, Chinese, Portuguese or Russian.
-- Chat in those languages from other players gets a rough English line next to it.
-- Pick the language with the button on the chat window, or /tt lang es|fr|de|zh|pt|ru|sv|ja|ko|off.
-- Everything happens inside the game (addons can't reach the internet).
local ADDON, NS = ...
local T = NS.T

local LANGS = { "es", "fr", "de", "zh", "pt", "ru", "sv", "ja", "ko" }
local DEFAULTS = {
    enabled = true,       -- translate what you type
    lang = "es",          -- into this language
    incoming = true,      -- English line next to foreign chat
    showOriginal = true,  -- show what you typed next to your own translated line
    button = true,        -- language button on the chat window
    channels = { SAY = true, YELL = true, PARTY = true, RAID = true, RAID_WARNING = true, GUILD = true, OFFICER = true,
        WHISPER = true, CHANNEL = true, EMOTE = true, INSTANCE_CHAT = true, BN_WHISPER = true, COMMUNITY = true },
    custom = {},          -- your own phrases per language: custom.fr["english"] = "français"
}
local CHAN_NAMES = { "SAY", "YELL", "PARTY", "RAID", "RAID_WARNING", "GUILD", "OFFICER", "WHISPER", "CHANNEL", "EMOTE", "INSTANCE_CHAT",
    "BN_WHISPER", "COMMUNITY" }
-- chat types the game uses that count as one of ours (/tt chan turns them on/off together)
local CHAN_SAME = { PARTY_LEADER = "PARTY", RAID_LEADER = "RAID", INSTANCE_CHAT_LEADER = "INSTANCE_CHAT", BN_CONVERSATION = "BN_WHISPER",
    BN_INLINE_TOAST_BROADCAST = "BN_WHISPER", COMMUNITIES_CHANNEL = "COMMUNITY", CLUB = "COMMUNITY" }
local CHAN_ALIAS = { s = "SAY", say = "SAY", y = "YELL", yell = "YELL", p = "PARTY", party = "PARTY", r = "RAID", raid = "RAID",
    rw = "RAID_WARNING", g = "GUILD", guild = "GUILD", o = "OFFICER", officer = "OFFICER", w = "WHISPER", whisper = "WHISPER",
    tell = "WHISPER", c = "CHANNEL", channel = "CHANNEL", trade = "CHANNEL", general = "CHANNEL", e = "EMOTE", emote = "EMOTE",
    i = "INSTANCE_CHAT", instance = "INSTANCE_CHAT", bg = "INSTANCE_CHAT",
    bn = "BN_WHISPER", bnet = "BN_WHISPER", battlenet = "BN_WHISPER", blizzard = "BN_WHISPER", realid = "BN_WHISPER",
    community = "COMMUNITY", communities = "COMMUNITY", club = "COMMUNITY" }
local LANG_ALIAS = { es = "es", spanish = "es", ["español"] = "es", espanol = "es", sp = "es",
    fr = "fr", french = "fr", ["français"] = "fr", francais = "fr",
    de = "de", german = "de", deutsch = "de", ger = "de",
    zh = "zh", cn = "zh", chinese = "zh", mandarin = "zh",
    pt = "pt", br = "pt", portuguese = "pt", ["português"] = "pt", portugues = "pt", brazilian = "pt",
    ru = "ru", russian = "ru", ["русский"] = "ru",
    sv = "sv", se = "sv", swedish = "sv", svenska = "sv",
    ja = "ja", jp = "ja", japanese = "ja", ["日本語"] = "ja",
    ko = "ko", kr = "ko", korean = "ko", ["한국어"] = "ko" }
-- the game's chat font may not draw these scripts on an English client: show Latin letters instead
local LATIN_TAG = { zh = "ZH", ja = "JA", ko = "KO" }
local NATIVE_OK = { es = true, fr = true, de = true, pt = true, sv = true }

local DB
local function Print(msg) DEFAULT_CHAT_FRAME:AddMessage("|cff8fe08fTwizTranslate|r: " .. tostring(msg)) end
local function now() return GetTime and GetTime() or 0 end
local function langName(code) local L = NS.LANGS[code]; return L and L.english or "?" end
NS.Print = Print

-- ------------------------------------------------------------------ your messages -> the language you picked
local recent = {}   -- translated text -> { orig = english, t = time } (to show what you typed on the echo)
local recentN = 0
local function remember(x, en)
    recentN = recentN + 1
    if recentN > 60 then recent = {}; recentN = 0 end
    recent[x] = { orig = en, t = now() }
end

-- chat lines are capped at 255 bytes: split on spaces, never inside a link or a character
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
            elseif c:byte() >= 0xE0 then -- one Chinese character (no spaces to split on)
                pieces[#pieces + 1] = msg:sub(i, i + 2); i = i + 3
            else
                local s2, e2 = msg:find("^[^ |\224-\239]+", i)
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

local origSend, origCSend
local function typedByPlayer()
    -- only translate what you type, not messages other addons send
    local getActive = ChatEdit_GetActiveWindow or (ChatFrameUtil and ChatFrameUtil.GetActiveWindow)
    if getActive and getActive() then return true end
    -- any focused text box (the Communities window, a Battle.net whisper box...)
    if GetCurrentKeyBoardFocus and GetCurrentKeyBoardFocus() then return true end
    for n = 1, (NUM_CHAT_WINDOWS or 10) do
        local eb = _G["ChatFrame" .. n .. "EditBox"]
        if eb and eb.HasFocus and eb:HasFocus() then return true end
    end
    return not getActive
end

function NS.Translate(msg, code)
    local ok, res = pcall(T.To, msg, code or (DB and DB.lang) or "es")
    if ok then return res end
    -- never block your message: send it as typed and let the error handler (TwizErrors) see the bug
    local eh = geterrorhandler and geterrorhandler()
    if eh then pcall(eh, res) end
    return nil
end

-- returns the text to send (translated or as typed); sends any extra parts of a long line with `send`
local sending = false
local asTyped = {} -- "!lines" already unwrapped in the chat box: send them untouched
local function prepare(send, msg, chatType, language, target, ...)
    if sending then return msg end -- the old SendChatMessage may call the new one: translate once
    if type(msg) == "string" and asTyped[msg] then
        if now() - asTyped[msg] < 5 then return msg end
        asTyped[msg] = nil
    end
    if DB and DB.enabled and type(msg) == "string" and msg ~= "" then
        local ct = tostring(chatType or "SAY"):upper()
        ct = CHAN_SAME[ct] or ct
        -- every kind of chat is on unless you turned it off with /tt chan (new kinds the game adds too)
        if DB.channels[ct] ~= false and typedByPlayer() then
            local raw = msg:match("^!(.+)$")
            if raw then
                msg = raw -- "!text" goes out exactly as typed
            elseif recent[msg] then
                -- already translated in the chat box: split if it's too long, otherwise leave it
                if send and #msg > 255 then
                    local parts = splitChat(msg, 255)
                    for k = 1, #parts - 1 do sending = true; pcall(send, parts[k], chatType, language, target, ...); sending = false; remember(parts[k], "...") end
                    msg = parts[#parts]
                end
            elseif not T.LooksForeign(msg) then
                local x = NS.Translate(msg)
                if x and x ~= "" and x ~= msg then
                    local parts = splitChat(x, send and 255 or 100000)
                    for k, p in ipairs(parts) do
                        remember(p, k == 1 and msg or "...")
                        if k < #parts then sending = true; pcall(send, p, chatType, language, target, ...); sending = false end
                    end
                    msg = parts[#parts]
                end
            end
        end
    end
    return msg
end
function NS.prepareFor(msg, chatType) return prepare(nil, msg, chatType) end
local hits = { parse = 0, send = 0, csend = 0, bn = 0, club = 0 } -- for /tt debug: which way your client sends chat
NS.hits = hits

-- 1.4.2: works again on this client: it stopped translating what you type because the chat box no longer
-- calls ChatEdit_ParseText; it now hooks each chat box's OnPreSendText (see hookBox below).
-- 1.1.2: translate right in the chat box, after the game has read "/p", "/w name" etc. and just before it
-- sends. Works however the client sends the line (SendChatMessage, C_ChatInfo.SendChatMessage...).
local function preSend(editBox)
    if not DB or not DB.enabled or not editBox or not editBox.GetText then return end
    hits.parse = hits.parse + 1
    local text = editBox:GetText()
    if type(text) ~= "string" or (issecretvalue and issecretvalue(text)) then return end
    if text == "" or text:find("^/") then return end
    local ct = (editBox.GetChatType and editBox:GetChatType())
        or (editBox.GetAttribute and editBox:GetAttribute("chatType")) or "SAY"
    local raw = text:match("^!(.+)$")
    if raw then
        asTyped[raw] = now()
        editBox:SetText(raw)
        return
    end
    local out = prepare(nil, text, ct)
    -- 1.4.1: a line the game sends goes out in one piece of at most 255 characters (links kept whole)
    if out and #out > 255 and NS.splitChat then out = NS.splitChat(out, 255)[1] end
    if out and out ~= text then editBox:SetText(out) end
end
-- older clients: a global ParseText(editBox, send) - only the Enter call (send = 1) counts
local function afterParse(editBox, send)
    if send ~= 1 then return end
    preSend(editBox)
end

-- 1.4.2: this client's chat box is a mixin. On Enter it runs self:ParseText(1) (reads "/w name" etc.),
-- then self:OnPreSendText() - placed there by Blizzard "after ParseText and before GetText" - then sends
-- whatever is in the box. Hooking OnPreSendText on every chat box translates the line right before it
-- goes out, the game's own way (say, whispers, party, guild, channels, Battle.net).
local hookedBoxes = setmetatable({}, { __mode = "k" })
local function hookBox(eb)
    if not eb or hookedBoxes[eb] or type(eb) ~= "table" or type(eb.OnPreSendText) ~= "function" then return end
    hookedBoxes[eb] = true
    hooksecurefunc(eb, "OnPreSendText", preSend)
    NS.boxesHooked = (NS.boxesHooked or 0) + 1
end
NS.hookBox = hookBox
local function hookAllBoxes()
    for n = 1, (NUM_CHAT_WINDOWS or 10) do hookBox(_G["ChatFrame" .. n .. "EditBox"]) end
    if ChatFrameUtil and ChatFrameUtil.GetActiveWindow then hookBox(ChatFrameUtil.GetActiveWindow()) end
end
NS.hookAllBoxes = hookAllBoxes

-- the old SendChatMessage and (newer game clients) C_ChatInfo.SendChatMessage, which the chat box uses
local function hookedSend(msg, ...)
    hits.send = hits.send + 1
    msg = prepare(origSend, msg, ...)
    sending = true
    local r = { pcall(origSend, msg, ...) }
    sending = false
    if not r[1] then error(r[2], 2) end
    return unpack(r, 2)
end
local function hookedCSend(msg, ...)
    hits.csend = hits.csend + 1
    msg = prepare(origCSend, msg, ...)
    sending = true
    local r = { pcall(origCSend, msg, ...) }
    sending = false
    if not r[1] then error(r[2], 2) end
    return unpack(r, 2)
end

-- Battle.net whispers (BNSendWhisper(id, text)) and Communities (C_Club.SendMessage(club, stream, text))
local origBN, origClub
local function hookedBN(id, msg, ...)
    hits.bn = hits.bn + 1
    msg = prepare(nil, msg, "BN_WHISPER")
    return origBN(id, msg, ...)
end
local function hookedClub(club, stream, msg, ...)
    hits.club = hits.club + 1
    msg = prepare(nil, msg, "COMMUNITY")
    return origClub(club, stream, msg, ...)
end

-- ------------------------------------------------------------------ chat from others -> English line
local cache, cacheN = {}, 0
local function gloss(msg)
    local g = cache[msg]
    if g ~= nil then return g end
    g = false
    local code = T.Detect(msg)
    if code then
        local ok, en = pcall(T.ToEnglish, msg, code)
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
        if g then return false, msg .. "  |cff8fd0ff(" .. g .. ")|r", author, ... end
    end
    return false
end
NS.chatFilter = chatFilter

local EVENTS = { "CHAT_MSG_SAY", "CHAT_MSG_YELL", "CHAT_MSG_PARTY", "CHAT_MSG_PARTY_LEADER", "CHAT_MSG_RAID",
    "CHAT_MSG_RAID_LEADER", "CHAT_MSG_RAID_WARNING", "CHAT_MSG_GUILD", "CHAT_MSG_OFFICER", "CHAT_MSG_WHISPER",
    "CHAT_MSG_WHISPER_INFORM", "CHAT_MSG_CHANNEL", "CHAT_MSG_EMOTE", "CHAT_MSG_INSTANCE_CHAT", "CHAT_MSG_INSTANCE_CHAT_LEADER",
    "CHAT_MSG_BN_WHISPER", "CHAT_MSG_BN_WHISPER_INFORM", "CHAT_MSG_BN_CONVERSATION", "CHAT_MSG_COMMUNITIES_CHANNEL",
    "CHAT_MSG_GUILD_ACHIEVEMENT", "CHAT_MSG_AFK", "CHAT_MSG_DND", "CHAT_MSG_TEXT_EMOTE" }

-- ------------------------------------------------------------------ custom phrases (per language)
local function norm(s) return (s or ""):lower():gsub("[%p]", function(c) return c == "'" and "'" or " " end):gsub("%s+", " "):gsub("^ ", ""):gsub(" $", "") end
local function loadCustom()
    for _, code in ipairs(LANGS) do
        local tab = {}
        for en, x in pairs(DB.custom[code] or {}) do
            tab[norm(en)] = x
            pcall(T.AddRev, code, x, en)
        end
        T.SetCustom(code, tab)
    end
end

-- ------------------------------------------------------------------ language button on the chat window
local button, menu, tags = nil, nil, {}
local function shortLabel()
    if not DB.enabled then return "|cff9aa0a6Off|r" end
    local L = NS.LANGS[DB.lang]
    return L and (LATIN_TAG[L.code] or L.short) or "?"
end
local function refreshUI()
    if button then
        button.text:SetText(shortLabel())
        if DB.button then button:Show() else button:Hide() end
    end
    for _, t in ipairs(tags) do
        t:SetText(DB.enabled and ("|cff8fe08f-> " .. langName(DB.lang) .. "|r") or "")
    end
    if menu and menu:IsShown() then menu.Refresh() end
end
NS.RefreshUI = refreshUI

function NS.SetLang(code)
    if code == "off" then DB.enabled = false
    else
        DB.lang = code
        DB.enabled = true
    end
    refreshUI()
    if DB.enabled then Print("your chat now goes out in " .. langName(DB.lang) .. ".  Start a line with ! to send it as typed.")
    else Print("translating what you type: |cffff6060off|r (you chat in English)") end
end

local function makeMenu()
    menu = CreateFrame("Frame", "TwizTranslateLangMenu", UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
    menu:SetSize(190, 30 + 22 * (#LANGS + 1))
    menu:SetFrameStrata("DIALOG")
    if menu.SetBackdrop then
        menu:SetBackdrop({ bgFile = "Interface\\Tooltips\\UI-Tooltip-Background", edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
            tile = true, tileSize = 16, edgeSize = 14, insets = { left = 3, right = 3, top = 3, bottom = 3 } })
        menu:SetBackdropColor(0.05, 0.05, 0.08, 0.95)
    end
    local title = menu:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    title:SetPoint("TOP", 0, -8)
    title:SetText("My chat goes out in")
    local rows = {}
    local opts = { { "off", "English (off)" } }
    for _, code in ipairs(LANGS) do
        local L = NS.LANGS[code]
        local label = L.english .. (NATIVE_OK[code] and ("  |cff9aa0a6" .. L.name .. "|r") or "")
        opts[#opts + 1] = { code, label }
    end
    for idx, o in ipairs(opts) do
        local b = CreateFrame("Button", nil, menu)
        b:SetSize(170, 20)
        b:SetPoint("TOP", 0, -8 - 22 * idx)
        b:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")
        b.check = b:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        b.check:SetPoint("LEFT", 4, 0)
        b.label = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        b.label:SetPoint("LEFT", 22, 0)
        b.label:SetText(o[2])
        b.code = o[1]
        b:SetScript("OnClick", function() NS.SetLang(o[1]); menu:Hide() end)
        rows[#rows + 1] = b
    end
    function menu.Refresh()
        for _, b in ipairs(rows) do
            local on = (b.code == "off" and not DB.enabled) or (DB.enabled and b.code == DB.lang)
            b.check:SetText(on and "|cff8fe08f>|r" or "")
        end
    end
    menu:SetScript("OnShow", menu.Refresh)
    if UISpecialFrames then table.insert(UISpecialFrames, "TwizTranslateLangMenu") end -- Esc closes it
    menu:Hide()
end

local function makeButton()
    local parent = ChatFrame1 or UIParent
    button = CreateFrame("Button", "TwizTranslateLangButton", UIParent, "UIPanelButtonTemplate")
    button:SetSize(38, 20)
    button:SetFrameStrata("MEDIUM")
    button:SetMovable(true)
    button:SetClampedToScreen(true)
    button:RegisterForDrag("LeftButton")
    button:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    button.text = button:GetFontString() or button:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    if not button:GetFontString() then button.text:SetPoint("CENTER") end
    if DB.btnPos then
        button:SetPoint(DB.btnPos[1], UIParent, DB.btnPos[2], DB.btnPos[3], DB.btnPos[4])
    else
        button:SetPoint("BOTTOMRIGHT", parent, "TOPRIGHT", 2, 28)
    end
    button:SetScript("OnClick", function(self, which)
        if which == "RightButton" then
            DB.enabled = not DB.enabled
            refreshUI()
            Print("translating what you type: " .. (DB.enabled and ("|cff8fe08fon|r (" .. langName(DB.lang) .. ")") or "|cffff6060off|r"))
            return
        end
        if not menu then makeMenu() end
        if menu:IsShown() then menu:Hide() return end
        menu:ClearAllPoints()
        menu:SetPoint("BOTTOMRIGHT", self, "TOPRIGHT", 0, 2)
        menu:Show()
    end)
    button:SetScript("OnDragStart", function(self) if IsShiftKeyDown() then self:StartMoving() end end)
    button:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        local p, _, rp, x, y = self:GetPoint()
        DB.btnPos = { p, rp, x, y }
    end)
    button:SetScript("OnEnter", function(self)
        if not GameTooltip then return end
        GameTooltip:SetOwner(self, "ANCHOR_TOPLEFT")
        GameTooltip:AddLine("TwizTranslate")
        GameTooltip:AddLine(DB.enabled and ("You type English, it goes out in " .. langName(DB.lang) .. ".") or "Off: you chat in English.", 1, 1, 1, true)
        GameTooltip:AddLine("Click: pick the language.  Right-click: on/off.  Shift-drag: move.", 0.6, 0.8, 1, true)
        GameTooltip:Show()
    end)
    button:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
    -- a small "-> Spanish" note inside the chat box while you type
    for n = 1, (NUM_CHAT_WINDOWS or 1) do
        local eb = _G["ChatFrame" .. n .. "EditBox"]
        if eb and eb.CreateFontString then
            local t = eb:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
            t:SetPoint("RIGHT", eb, "RIGHT", -12, 0)
            tags[#tags + 1] = t
        end
    end
    refreshUI()
end

-- ------------------------------------------------------------------ slash command
local function onoff(v) return v and "|cff8fe08fon|r" or "|cffff6060off|r" end
local function status()
    Print("translate what you type: " .. onoff(DB.enabled) .. " into " .. langName(DB.lang) .. "   English line under foreign chat: "
        .. onoff(DB.incoming) .. "   show what you typed: " .. onoff(DB.showOriginal))
    local on = {}
    for _, c in ipairs(CHAN_NAMES) do if DB.channels[c] then on[#on + 1] = c:lower() end end
    Print("channels: " .. (#on > 0 and table.concat(on, ", ") or "none"))
end
local function help()
    Print("type in English as usual - it goes out in the language you picked. Start a line with ! to send it exactly as typed.")
    Print("The button on your chat window picks the language (right-click: on/off, shift-drag: move).")
    Print("/tt lang es|fr|de|zh|pt|ru|sv|ja|ko|off  - Spanish, French, German, Chinese, Portuguese, Russian, Swedish, Japanese, Korean, or off   -   /tt  on/off")
    Print("/tt in  English line under foreign chat   -   /tt orig  show what you typed   -   /tt button  show/hide the button")
    Print("/tt test <english>  preview (/tt test fr <english> for another language)   -   /tt en <foreign text>  what it means")
    Print("/tt add <english> = <translation>  your own fix for the current language   -   /tt del <english>   -   /tt list")
    Print("/tt chan <say/party/raid/guild/whisper/trade/bnet/community...>  turn one chat type on/off (all on by default)   -   /tt status")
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
        refreshUI()
        Print("translate what you type: " .. onoff(DB.enabled) .. (DB.enabled and (" (" .. langName(DB.lang) .. ")") or ""))
    elseif cmd == "on" or cmd == "off" then
        DB.enabled = (cmd == "on")
        refreshUI()
        Print("translate what you type: " .. onoff(DB.enabled) .. (DB.enabled and (" (" .. langName(DB.lang) .. ")") or ""))
    elseif cmd == "lang" or cmd == "language" or LANG_ALIAS[cmd] then
        local want = LANG_ALIAS[cmd] and cmd or rest:lower()
        if want == "off" or want == "en" or want == "english" then NS.SetLang("off") return end
        local code = LANG_ALIAS[want]
        if not code then Print("usage: /tt lang es|fr|de|zh|pt|ru|sv|ja|ko|off  (now: " .. (DB.enabled and langName(DB.lang) or "off") .. ")") return end
        NS.SetLang(code)
    elseif cmd == "in" or cmd == "incoming" then
        DB.incoming = not DB.incoming
        Print("English line under foreign chat: " .. onoff(DB.incoming))
    elseif cmd == "orig" or cmd == "original" then
        DB.showOriginal = not DB.showOriginal
        Print("show what you typed next to your line: " .. onoff(DB.showOriginal))
    elseif cmd == "button" then
        DB.button = not DB.button
        refreshUI()
        Print("language button on the chat window: " .. onoff(DB.button))
    elseif cmd == "test" or cmd == "t" then
        local code = DB.lang
        local first, more = rest:match("^(%S+)%s+(.+)$")
        if first and LANG_ALIAS[first:lower()] then code, rest = LANG_ALIAS[first:lower()], more end
        if rest == "" then Print("usage: /tt test where is the auction house") return end
        Print("|cff9aa0a6" .. rest .. "|r  ->  " .. tostring(NS.Translate(rest, code)) .. "  |cff9aa0a6(" .. langName(code) .. ")|r")
    elseif cmd == "es" and rest ~= "" or cmd == "en" or cmd == "what" then
        if rest == "" then Print("usage: /tt en dónde está el buzón") return end
        local code = T.Detect(rest)
        local ok, en = pcall(T.ToEnglish, rest, code)
        Print("|cff9aa0a6" .. rest .. "|r  ->  " .. tostring(ok and en or "?") .. (code and ("  |cff9aa0a6(" .. langName(code) .. ")|r") or ""))
    elseif cmd == "add" then
        local en, x = rest:match("^(.-)%s*=%s*(.+)$")
        if not en or en == "" then Print("usage: /tt add good morning guys = buenos días chicos  (for " .. langName(DB.lang) .. ")") return end
        DB.custom[DB.lang] = DB.custom[DB.lang] or {}
        DB.custom[DB.lang][norm(en)] = x
        loadCustom()
        Print("saved for " .. langName(DB.lang) .. ": |cff9aa0a6" .. norm(en) .. "|r -> " .. x)
    elseif cmd == "del" or cmd == "remove" then
        local key = norm(rest)
        local tab = DB.custom[DB.lang] or {}
        if tab[key] then tab[key] = nil; loadCustom(); Print("removed (" .. langName(DB.lang) .. "): " .. key)
        else Print("no custom " .. langName(DB.lang) .. " phrase '" .. key .. "' (see /tt list)") end
    elseif cmd == "list" then
        local n = 0
        for _, code in ipairs(LANGS) do
            for en, x in pairs(DB.custom[code] or {}) do Print("  [" .. langName(code) .. "] " .. en .. " = " .. x); n = n + 1 end
        end
        if n == 0 then Print("no custom phrases yet - /tt add english = translation") end
    elseif cmd == "chan" or cmd == "channel" then
        local c = CHAN_ALIAS[rest:lower()] or (DB.channels[rest:upper()] ~= nil and rest:upper())
        if not c then status(); Print("usage: /tt chan party") return end
        DB.channels[c] = not DB.channels[c]
        Print(c:lower() .. ": " .. onoff(DB.channels[c]))
    elseif cmd == "status" then
        status()
    elseif cmd == "debug" then
        status()
        Print(("hooks: chat box %s, SendChatMessage %s, C_ChatInfo.SendChatMessage %s"):format(
            NS.hookedParse or "|cffff6060none|r", origSend and "yes" or "no", origCSend and "yes" or "no"))
        Print(("lines seen since login: chat box %d, SendChatMessage %d, C_ChatInfo %d, Battle.net %d, Communities %d   (type a line, then /tt debug again)"):format(hits.parse, hits.send, hits.csend, hits.bn, hits.club))
    else
        help()
    end
end

-- ------------------------------------------------------------------ start up
local f = CreateFrame("Frame")
f:RegisterEvent("ADDON_LOADED")
f:RegisterEvent("PLAYER_LOGIN")
f:SetScript("OnEvent", function(self, event, name)
    if event == "PLAYER_LOGIN" then
        if DB and not button then makeButton() end
        if hooksecurefunc then hookAllBoxes() end
        if NS.reEnabled and DB then
            NS.reEnabled = nil
            Print("translation is back on: what you type goes out in " .. langName(DB.lang) .. ". /tt off to stop, start a line with ! to send it as typed.")
        end
        -- build the "foreign -> English" word lists a few seconds after login instead of on the first foreign line
        if C_Timer and C_Timer.After then
            for idx, code in ipairs(LANGS) do C_Timer.After(2 + idx, function() pcall(T.buildReverse, code) end) end
        end
        return
    end
    if name ~= ADDON then return end
    TwizTranslateDB = TwizTranslateDB or {}
    DB = TwizTranslateDB
    for k, v in pairs(DEFAULTS) do
        if DB[k] == nil then
            if type(v) == "table" then local c = {}; for a, b in pairs(v) do c[a] = b end; DB[k] = c else DB[k] = v end
        end
    end
    for c, v in pairs(DEFAULTS.channels) do if DB.channels[c] == nil then DB.channels[c] = v end end
    -- 1.0.x kept Spanish fixes directly in custom: move them under custom.es
    local old = {}
    for k, v in pairs(DB.custom) do if type(v) == "string" then old[k] = v end end
    if next(old) then
        DB.custom.es = DB.custom.es or {}
        for k, v in pairs(old) do DB.custom.es[k] = v; DB.custom[k] = nil end
    end
    if not NS.LANGS[DB.lang] then DB.lang = "es" end
    loadCustom()
    -- 1.4.1: the game's own send functions are no longer replaced. Replacing SendChatMessage,
    -- C_ChatInfo.SendChatMessage and C_BattleNet.SendWhisper made every chat line an addon's, and this
    -- client then blocked lines to channels ("TwizTranslate was blocked from calling UNKNOWN()") and broke
    -- Battle.net whispers (a secret account ID handed through our wrapper). Translation happens in the chat
    -- box itself (the ParseText hook below), just before the game sends the line its own way - that
    -- covers say, party, guild, whispers, channels and Battle.net alike.
    if hooksecurefunc then
        if ChatEdit_ParseText then hooksecurefunc("ChatEdit_ParseText", afterParse); NS.hookedParse = "ChatEdit_ParseText" end
        if ChatFrameUtil and ChatFrameUtil.ParseText then hooksecurefunc(ChatFrameUtil, "ParseText", afterParse); NS.hookedParse = (NS.hookedParse or "") .. " ChatFrameUtil.ParseText" end
        -- 1.4.2: this client - every chat box, plus any box opened later (whisper windows, new tabs)
        hookAllBoxes()
        if ChatFrameUtil and ChatFrameUtil.ActivateChat then hooksecurefunc(ChatFrameUtil, "ActivateChat", hookBox) end
        if NS.boxesHooked then NS.hookedParse = (NS.hookedParse and (NS.hookedParse .. " +") or "") .. " chat box OnPreSendText (" .. NS.boxesHooked .. ")" end
    end
    -- 1.4.2: translation was switched off (it went quiet after the 1.4.x client change); turn it back on once
    if not DB.on142 then
        DB.on142 = true
        if DB.enabled == false then DB.enabled = true; NS.reEnabled = true end
    end
    if ChatFrame_AddMessageEventFilter then
        for _, e in ipairs(EVENTS) do ChatFrame_AddMessageEventFilter(e, chatFilter) end
    end
    if IsLoggedIn and IsLoggedIn() and not button then makeButton() end
end)

TwizTranslate = NS
