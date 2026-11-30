-- TwizTranslate: what you type goes out in Spanish/French/German/Chinese, foreign chat gets an English line
local L = function(s) SIM.log[#SIM.log + 1] = s end
local sent = {}
-- newer clients (1.60+): the chat box calls C_ChatInfo.SendChatMessage; the old global passes through to it
C_ChatInfo = C_ChatInfo or {}
C_ChatInfo.SendChatMessage = function(msg, chatType, lang, target) sent[#sent + 1] = { msg = msg, ct = chatType } end
SendChatMessage = function(...) return C_ChatInfo.SendChatMessage(...) end
local editOpen = true
ChatEdit_GetActiveWindow = function() return editOpen and {} or nil end
local filters = {}
ChatFrame_AddMessageEventFilter = function(e, f) filters[e] = f end
seterrorhandler = seterrorhandler or function() end
geterrorhandler = geterrorhandler or function() return function(e) SIM.errors[#SIM.errors + 1] = tostring(e) end end
TwizTranslateDB = { custom = { ["need a tank"] = "falta tanque" } } -- a 1.0 save: Spanish fixes stored flat
ChatEdit_ParseText = function(editBox, send) end -- the chat box reads "/p", "/w name"... (Blizzard)
SIM.LoadAddon(REPO .. "/TwizTranslate", "TwizTranslate")
SIM.Fire("ADDON_LOADED", "TwizTranslate")
SIM.Fire("PLAYER_LOGIN")
assert(TwizTranslateDB.custom.es and TwizTranslateDB.custom.es["need a tank"] == "falta tanque", "old fixes moved under custom.es")
assert(TwizTranslateDB.custom["need a tank"] == nil)
assert(TwizTranslateDB and TwizTranslateDB.enabled, "on by default")

local function say(msg, ct) sent = {}; SendChatMessage(msg, ct or "SAY"); return sent end
-- 1.1.2: translated right in the chat box after the game parses it, then sent as is
local box = { text = "", ct = "PARTY" }
function box:GetText() return self.text end
function box:SetText(t) self.text = t end
function box:GetAttribute(k) if k == "chatType" then return self.ct end end
local function typeAndEnter(t, ct)
    box.text, box.ct = t, ct or "PARTY"
    ChatEdit_ParseText(box, 1)
    sent = {}
    C_ChatInfo.SendChatMessage(box.text, box.ct)
    return sent
end
local b1 = typeAndEnter("hello how are you")
L("chat box: " .. b1[1].msg)
assert(b1[1].msg == "hola cómo estás" and #b1 == 1, "translated in the box, sent once")
b1 = typeAndEnter("!hi there")
assert(b1[1].msg == "hi there", "! line from the box goes out as typed")
box.text = "/cast Fireball"; ChatEdit_ParseText(box, 1)
assert(box.text == "/cast Fireball", "slash commands untouched")
box.text = "hello"; ChatEdit_ParseText(box, 0)
assert(box.text == "hello", "only on Enter")
local long = {}
for k = 1, 30 do long[#long + 1] = "i need a healer and a tank for the dungeon" end
b1 = typeAndEnter(table.concat(long, ", "))
assert(#b1 >= 2, "long box line split when sent")
for _, p in ipairs(b1) do assert(#p.msg <= 255) end
SlashCmdList.TWIZTRANSLATE("debug")
assert(TwizTranslate.hits.parse > 0 and TwizTranslate.hookedParse)
-- what the chat box does on a new client
local function sayNew(msg, ct) sent = {}; C_ChatInfo.SendChatMessage(msg, ct or "SAY"); return sent end
local n1 = sayNew("hello how are you", "SAY")
L("new client chat box: " .. n1[1].msg)
assert(#n1 == 1 and n1[1].msg == "hola cómo estás", "C_ChatInfo.SendChatMessage is translated")
n1 = sayNew("!hi")
assert(n1[1].msg == "hi", "! is stripped on the new path too")
n1 = say("thanks for the group")
assert(#n1 == 1 and n1[1].msg == "gracias por el grupo", "old path: translated once, not twice")
local s = say("can you help me with this quest?", "PARTY")
L("party: " .. s[1].msg)
assert(s[1].msg == "¿puedes ayudarme con esta misión?" and s[1].ct == "PARTY")
s = say("where is the auction house")
L("say: " .. s[1].msg)
assert(s[1].msg == "¿dónde está la casa de subastas?")
s = say("!gg wp")
assert(s[1].msg == "gg wp", "! sends as typed")
s = say("hola, alguien quiere hacer la mazmorra?")
assert(s[1].msg == "hola, alguien quiere hacer la mazmorra?", "Spanish isn't translated again")
-- links survive untouched
local link = "|cffffffff|Hitem:2589::::::::20:::::::|h[Linen Cloth]|h|r"
s = say("wts " .. link .. " 5g a stack", "CHANNEL")
L("trade: " .. s[1].msg)
assert(s[1].msg == "vendo " .. link .. " 5g un montón")
-- messages sent by other addons (no chat box open) are left alone
editOpen = false
s = say("thanks for the group")
assert(s[1].msg == "thanks for the group")
editOpen = true
-- per channel switch
SlashCmdList.TWIZTRANSLATE("chan guild")
s = say("thanks for the group", "GUILD")
assert(s[1].msg == "thanks for the group", "guild off")
SlashCmdList.TWIZTRANSLATE("chan guild")
-- off switch
SlashCmdList.TWIZTRANSLATE("")
s = say("thanks")
assert(s[1].msg == "thanks")
SlashCmdList.TWIZTRANSLATE("on")
-- long lines split at 255 without cutting links
local long = {}
for k = 1, 30 do long[#long + 1] = "i need a healer and a tank for the dungeon" end
s = say(table.concat(long, ", "))
L("long message went out in " .. #s .. " parts")
assert(#s >= 2)
for _, p in ipairs(s) do assert(#p.msg <= 255, "part too long") end
local parts = TwizTranslate.splitChat(("x "):rep(100) .. link .. (" y"):rep(80), 255)
for _, p in ipairs(parts) do
    assert(#p <= 255)
    local open = select(2, p:gsub("|H", "")); local close = select(2, p:gsub("|h|r", ""))
    assert(open == close, "link kept whole")
end
-- incoming: Spanish gets an English line, English doesn't
local f = filters.CHAT_MSG_SAY
assert(f, "chat filter registered")
local _, out = f(nil, "CHAT_MSG_SAY", "necesito un tanque para la banda", "Pepe")
L("incoming: " .. tostring(out))
assert(out and out:find("%(I need a tank for the raid%)"))
local block, out2 = f(nil, "CHAT_MSG_SAY", "anyone want to group?", "Bob")
assert(block == false and out2 == nil, "English left alone")
-- your own translated line shows what you typed
s = say("thanks for the group", "PARTY")
local _, echo = filters.CHAT_MSG_PARTY(nil, "CHAT_MSG_PARTY", s[1].msg, "Twiz")
L("echo: " .. tostring(echo))
assert(echo and echo:find("thanks for the group", 1, true))
-- 1.1.0: pick the language
assert(TwizTranslateLangButton, "language button on the chat window")
L("button: " .. tostring(TwizTranslateLangButton.text:GetText()))
SlashCmdList.TWIZTRANSLATE("lang fr")
assert(TwizTranslateDB.lang == "fr")
s = say("can you help me with this quest?", "PARTY")
L("french: " .. s[1].msg)
assert(s[1].msg == "tu peux m'aider avec cette quête?")
SlashCmdList.TWIZTRANSLATE("lang de")
s = say("can you help me with this quest?", "PARTY")
L("german: " .. s[1].msg)
assert(s[1].msg == "kannst du mir mit dieser Quest helfen?")
SlashCmdList.TWIZTRANSLATE("lang zh")
s = say("where is the auction house?", "PARTY")
L("chinese: " .. s[1].msg)
assert(s[1].msg == "拍卖行在哪里？")
-- 1.2.0: Portuguese and Russian
SlashCmdList.TWIZTRANSLATE("lang pt")
s = say("can you help me with this quest?", "PARTY")
L("portuguese: " .. s[1].msg)
assert(s[1].msg == "você pode me ajudar com essa missão?")
SlashCmdList.TWIZTRANSLATE("russian")
s = say("can you help me with this quest?", "PARTY")
L("russian: " .. s[1].msg)
assert(s[1].msg == "можешь мне помочь с этим квестом?")
s = say("do you have a big sword?", "PARTY")
assert(s[1].msg == "у тебя есть большой меч?")
SlashCmdList.TWIZTRANSLATE("lang zh")
-- the button: menu picks a language, right-click turns it off/on
TwizTranslateLangButton:GetScript("OnClick")(TwizTranslateLangButton, "LeftButton")
assert(TwizTranslateLangMenu and TwizTranslateLangMenu:IsShown(), "menu opens")
TwizTranslateLangButton:GetScript("OnClick")(TwizTranslateLangButton, "RightButton")
assert(TwizTranslateDB.enabled == false, "right-click: off")
s = say("thanks")
assert(s[1].msg == "thanks")
TwizTranslateLangButton:GetScript("OnClick")(TwizTranslateLangButton, "RightButton")
assert(TwizTranslateDB.enabled == true)
SlashCmdList.TWIZTRANSLATE("lang off")
assert(TwizTranslateDB.enabled == false)
SlashCmdList.TWIZTRANSLATE("spanish")
assert(TwizTranslateDB.enabled and TwizTranslateDB.lang == "es")
-- incoming: French / German / Chinese get an English line too
local _, outFr = f(nil, "CHAT_MSG_SAY", "salut, quelqu'un veut grouper pour le donjon ?", "Pierre")
L("incoming fr: " .. tostring(outFr))
assert(outFr and outFr:find("anyone want to group", 1, true))
local _, outDe = f(nil, "CHAT_MSG_SAY", "ich brauche einen Heiler", "Hans")
assert(outDe and outDe:find("I need a healer", 1, true))
local _, outZh = f(nil, "CHAT_MSG_SAY", "谢谢组队", "Li")
assert(outZh and outZh:find("thanks for the group", 1, true))
local _, outPt = f(nil, "CHAT_MSG_SAY", "valeu pelo grupo galera", "Joao")
L("incoming pt: " .. tostring(outPt))
assert(outPt and outPt:find("thanks for the group", 1, true))
local _, outRu = f(nil, "CHAT_MSG_SAY", "привет, кто в группу?", "Ivan")
L("incoming ru: " .. tostring(outRu))
assert(outRu and outRu:find("anyone want to group", 1, true))
-- 1.3: Japanese, Korean and Swedish get an English line too (kana -> Japanese, Hangul -> Korean, not Chinese)
local b1, outJa = f(nil, "CHAT_MSG_SAY", "ありがとう、またね", "Kenji")
L("incoming ja: " .. tostring(outJa))
assert(outJa and outJa:find("thanks", 1, true) and outJa:find("see you", 1, true), "Japanese glossed")
local b2, outKo = f(nil, "CHAT_MSG_SAY", "안녕하세요 파티 구해요", "Minho")
L("incoming ko: " .. tostring(outKo))
assert(outKo and outKo:find("hello", 1, true) and outKo:find("looking for group", 1, true), "Korean glossed")
local _, outSv = f(nil, "CHAT_MSG_SAY", "tack för gruppen", "Sven")
L("incoming sv: " .. tostring(outSv))
assert(outSv and outSv:find("thanks for the group", 1, true), "Swedish glossed")
assert(TwizTranslate.T.Detect("谢谢组队") == "zh" and TwizTranslate.T.Detect("ありがとう") == "ja" and TwizTranslate.T.Detect("감사합니다") == "ko")
-- 1.3: outgoing Swedish / Japanese / Korean
SlashCmdList.TWIZTRANSLATE("lang sv")
s = say("can you help me with this quest?")
L("sv: " .. s[1].msg)
assert(s[1].msg == "kan du hjälpa mig med den här questen?", s[1].msg)
s = say("are you looking for a group?")
assert(s[1].msg == "letar du efter en grupp?", s[1].msg)
SlashCmdList.TWIZTRANSLATE("lang ja")
s = say("i want to buy linen cloth")
L("ja: " .. s[1].msg)
assert(s[1].msg == "私はリネン布を買いたいです", s[1].msg)
s = say("where is the auction house?")
assert(s[1].msg == "オークションハウスはどこですか？", s[1].msg)
s = say("can you help me with this quest?")
assert(s[1].msg == "このクエストを手伝ってくれますか？", s[1].msg)
SlashCmdList.TWIZTRANSLATE("lang ko")
s = say("i want to buy linen cloth")
L("ko: " .. s[1].msg)
assert(s[1].msg == "저는 리넨 천을 사고 싶어요", s[1].msg)
s = say("can you help me with this quest?")
assert(s[1].msg == "이 퀘스트를 도와줄 수 있어요?", s[1].msg)
s = say("we need a tank and a healer")
assert(s[1].msg == "우리는 탱커와 힐러가 필요해요", s[1].msg)
s = say("i think the cave is north")
assert(s[1].msg == "저는 동굴이 북쪽이라고 생각해요", s[1].msg)
SlashCmdList.TWIZTRANSLATE("lang es")
-- 1.3.1: every kind of chat - party/raid/guild through the chat box, Battle.net whispers, Communities
for _, ct in ipairs({ "PARTY", "RAID", "RAID_WARNING", "GUILD", "OFFICER", "WHISPER", "CHANNEL", "INSTANCE_CHAT", "BN_WHISPER" }) do
    local r = typeAndEnter("thank you", ct)
    assert(r[1].msg == "gracias", ct .. ": " .. tostring(r[1].msg))
end
assert(TwizTranslate.prepareFor, "prepareFor exported")
assert(TwizTranslate.prepareFor("thank you", "BN_WHISPER") == "gracias")
assert(TwizTranslate.prepareFor("thank you", "COMMUNITIES_CHANNEL") == "gracias")
assert(TwizTranslate.prepareFor("thank you", "SOME_NEW_KIND") == "gracias", "new chat kinds are on")
SlashCmdList.TWIZTRANSLATE("chan bnet")
assert(TwizTranslate.prepareFor("thank you", "BN_WHISPER") == "thank you", "bnet turned off")
SlashCmdList.TWIZTRANSLATE("chan bnet")
assert(filters.CHAT_MSG_BN_WHISPER and filters.CHAT_MSG_COMMUNITIES_CHANNEL and filters.CHAT_MSG_PARTY_LEADER, "filters on every chat event")
local _, outBn = filters.CHAT_MSG_BN_WHISPER(nil, "CHAT_MSG_BN_WHISPER", "gracias por el grupo", "Friend")
assert(outBn and outBn:find("thanks for the group", 1, true), "English line under Battle.net whispers")
local _, outLoco = filters.CHAT_MSG_WHISPER(nil, "CHAT_MSG_WHISPER", "estas loco lol", "Edward")
L("incoming whisper: " .. tostring(outLoco))
assert(outLoco and outLoco:find("(you're crazy lol)", 1, true), "estas loco lol")
-- 1.4.0: swearing both ways
s = say("this fucking boss is hard")
assert(s[1].msg == "este puto jefe es difícil", s[1].msg)
s = say("that motherfucker took my loot")
assert(s[1].msg == "ese hijo de puta tomó mi botín", s[1].msg)
local _, outSw = filters.CHAT_MSG_WHISPER(nil, "CHAT_MSG_WHISPER", "vete a la mierda cabron", "Edward")
assert(outSw and outSw:find("(fuck off bastard)", 1, true), tostring(outSw))
L("every chat kind ok")
-- a French line isn't translated again when you're set to Spanish
s = say("merci pour le groupe")
assert(s[1].msg == "merci pour le groupe")
-- Chinese lines over 255 bytes split between characters
local zh = TwizTranslate.splitChat(("谢谢组队"):rep(30), 255)
for _, p in ipairs(zh) do assert(#p <= 255 and #p % 3 == 0, "whole characters") end
-- custom phrase wins (for the current language)
SlashCmdList.TWIZTRANSLATE("add good morning guys = buenos días cracks")
s = say("good morning guys!")
L("custom: " .. s[1].msg)
assert(s[1].msg == "¡buenos días cracks!")
SlashCmdList.TWIZTRANSLATE("del good morning guys")
SlashCmdList.TWIZTRANSLATE("test i am out of mana")
SlashCmdList.TWIZTRANSLATE("en dónde está el buzón")
SlashCmdList.TWIZTRANSLATE("test de where is the inn")
SlashCmdList.TWIZTRANSLATE("status")
SlashCmdList.TWIZTRANSLATE("help")
-- a pile of everyday lines must translate without errors
local lines = { "lfg deadmines", "I'm level 20, anyone want to group?", "brb", "i killed the boss", "don't pull yet",
    "i have been leveling all day", "the mobs here are too strong for me", "i was looking for you", "ok thanks",
    "What's up guys? Need 1 more dps for SFK", "my bags are full lol", "can someone summon me?", "i'm sorry, my bad",
    "Selling [Thing] cheap, whisper me", "we wiped :(", "u ready?", "is it far from here", "", "?", "...", "123",
    "I've got 2 quests to turn in at the inn", "They're not here yet", "Could you open trade please" }
for _, code in ipairs({ "es", "fr", "de", "zh", "pt", "ru", "sv", "ja", "ko" }) do
    for _, l in ipairs(lines) do
        local r = TwizTranslate.T.To(l, code)
        assert(type(r) == "string", code .. " translated: " .. l)
    end
end
L("everyday lines ok")
