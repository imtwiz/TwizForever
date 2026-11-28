-- TwizTranslate: what you type goes out in Spanish, Spanish chat gets an English line
local L = function(s) SIM.log[#SIM.log + 1] = s end
local sent = {}
SendChatMessage = function(msg, chatType, lang, target) sent[#sent + 1] = { msg = msg, ct = chatType } end
local editOpen = true
ChatEdit_GetActiveWindow = function() return editOpen and {} or nil end
local filters = {}
ChatFrame_AddMessageEventFilter = function(e, f) filters[e] = f end
seterrorhandler = seterrorhandler or function() end
geterrorhandler = geterrorhandler or function() return function(e) SIM.errors[#SIM.errors + 1] = tostring(e) end end
SIM.LoadAddon(REPO .. "/TwizTranslate", "TwizTranslate")
SIM.Fire("ADDON_LOADED", "TwizTranslate")
assert(TwizTranslateDB and TwizTranslateDB.enabled, "on by default")

local function say(msg, ct) sent = {}; SendChatMessage(msg, ct or "SAY"); return sent end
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
assert(out and out:find("%[EN: I need a tank for the raid%]"))
local block, out2 = f(nil, "CHAT_MSG_SAY", "anyone want to group?", "Bob")
assert(block == false and out2 == nil, "English left alone")
-- your own translated line shows what you typed
s = say("thanks for the group", "PARTY")
local _, echo = filters.CHAT_MSG_PARTY(nil, "CHAT_MSG_PARTY", s[1].msg, "Twiz")
L("echo: " .. tostring(echo))
assert(echo and echo:find("thanks for the group", 1, true))
-- custom phrase wins
SlashCmdList.TWIZTRANSLATE("add good morning guys = buenos días cracks")
s = say("good morning guys!")
L("custom: " .. s[1].msg)
assert(s[1].msg == "¡buenos días cracks!")
SlashCmdList.TWIZTRANSLATE("del good morning guys")
SlashCmdList.TWIZTRANSLATE("test i am out of mana")
SlashCmdList.TWIZTRANSLATE("es dónde está el buzón")
SlashCmdList.TWIZTRANSLATE("status")
SlashCmdList.TWIZTRANSLATE("help")
-- a pile of everyday lines must translate without errors
local lines = { "lfg deadmines", "I'm level 20, anyone want to group?", "brb", "i killed the boss", "don't pull yet",
    "i have been leveling all day", "the mobs here are too strong for me", "i was looking for you", "ok thanks",
    "What's up guys? Need 1 more dps for SFK", "my bags are full lol", "can someone summon me?", "i'm sorry, my bad",
    "Selling [Thing] cheap, whisper me", "we wiped :(", "u ready?", "is it far from here", "", "?", "...", "123",
    "I've got 2 quests to turn in at the inn", "They're not here yet", "Could you open trade please" }
for _, l in ipairs(lines) do
    local r = TwizTranslate.T.ToSpanish(l)
    assert(type(r) == "string", "translated: " .. l)
end
L("everyday lines ok")
