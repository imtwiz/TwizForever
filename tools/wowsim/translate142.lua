-- TwizTranslate 1.4.2: this client's chat box (mixin: SendText -> ParseText(1) -> OnPreSendText -> GetText -> send)
local L = function(s) SIM.log[#SIM.log + 1] = s end
local sent = {}
C_ChatInfo = C_ChatInfo or {}
C_ChatInfo.SendChatMessage = function(msg, chatType, lang, target) sent[#sent + 1] = { msg = msg, ct = chatType, target = target } end
C_BattleNet = { SendWhisper = function(id, msg) sent[#sent + 1] = { msg = msg, ct = "BN", target = id } end }
ChatEdit_ParseText = nil
local filters = {}
ChatFrame_AddMessageEventFilter = function(e, f) filters[e] = f end
geterrorhandler = function() return function(e) SIM.errors[#SIM.errors + 1] = tostring(e) end end
-- Blizzard's mixin, trimmed to what matters
local Base = {}
function Base:GetText() return self.text end
function Base:SetText(t) self.text = t end
function Base:GetChatType() return self.ct end
function Base:ParseText(send)
  local w, rest = self.text:match("^/w (%S+) (.*)$")
  if w then self.ct, self.target, self.text = "WHISPER", w, rest end
end
function Base:OnPreSendText() end
function Base:SendText()
  self:ParseText(1)
  self:OnPreSendText()
  local text = self:GetText()
  if self.ct == "BN_WHISPER" then C_BattleNet.SendWhisper(42, text) else C_ChatInfo.SendChatMessage(text, self.ct, nil, self.target) end
end
local function NewBox(name)
  local b = { text = "", ct = "SAY" }
  for k, v in pairs(Base) do b[k] = v end      -- Mixin() copies the functions
  if name then _G[name] = b end
  return b
end
NUM_CHAT_WINDOWS = 2
local box1 = NewBox("ChatFrame1EditBox"); NewBox("ChatFrame2EditBox")
local active
ChatFrameUtil = { GetActiveWindow = function() return active end, ActivateChat = function(eb) active = eb end }
TwizTranslateDB = { enabled = false, lang = "es" }     -- switched off, like on the PC
SIM.LoadAddon(REPO .. "/TwizTranslate", "TwizTranslate")
SIM.Fire("ADDON_LOADED", "TwizTranslate"); SIM.Fire("PLAYER_LOGIN")
assert(TwizTranslateDB.enabled == true and TwizTranslateDB.on142, "turned back on once")
local function enter(box, text, ct)
  ChatFrameUtil.ActivateChat(box)
  box.text, box.ct, box.target = text, ct or "SAY", nil
  sent = {}
  box:SendText()
  return sent[1]
end
local s = enter(box1, "hello how are you")
L("say: " .. s.msg); assert(s.msg == "hola cómo estás" and s.ct == "SAY", "say translated")
s = enter(box1, "/w Pedro hello how are you")
L("tell: " .. s.msg .. " -> " .. tostring(s.target)); assert(s.msg == "hola cómo estás" and s.ct == "WHISPER" and s.target == "Pedro", "whisper translated")
s = enter(box1, "!hello how are you"); assert(s.msg == "hello how are you", "! as typed")
-- a whisper window opened later (its own box), activated when you click it
local later = NewBox(nil)
s = enter(later, "thank you", "WHISPER")
L("new window: " .. s.msg); assert(s.msg ~= "thank you", "box opened later is translated too")
s = enter(later, "hello", "BN_WHISPER"); assert(s.msg ~= "hello" and s.ct == "BN", "Battle.net whisper translated")
-- once only, not twice (after the 5 s "!" window)
SIM.Advance(6)
s = enter(box1, "hello how are you"); assert(s.msg == "hola cómo estás", "not translated twice")
-- you turn it off afterwards: it stays off next login
SlashCmdList.TWIZTRANSLATE("off"); assert(TwizTranslateDB.enabled == false)
s = enter(box1, "hello how are you"); assert(s.msg == "hello how are you", "off: as typed")
SIM.Fire("ADDON_LOADED", "TwizTranslate"); assert(TwizTranslateDB.enabled == false, "your off stays off")
L("ok")
