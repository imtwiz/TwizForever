-- TwizCD 1.0.0: countdown numbers on action buttons (game bars, Bartender4), not elsewhere
local L = function(s) SIM.log[#SIM.log + 1] = s end
-- a real-ish Cooldown widget: methods live in one shared table, like the game
local CD = {}
local CDmt = { __index = CD }
function CD:SetCooldown(start, dur) self.start, self.dur = start, dur end
function CD:SetHideCountdownNumbers(h) self.hide = h and true or false end
function CD:SetMinimumCountdownDuration(ms) self.minms = ms end
function CD:GetParent() return self.parent end
function CD:GetCountdownFontString()
  self.fs = self.fs or { SetFont = function(s, f, size, fl) s.size = size end, SetTextColor = function() end,
    ClearAllPoints = function() end, SetPoint = function() end }
  return self.fs
end
local realCF = CreateFrame
CreateFrame = function(kind, name, parent, template)
  if kind == "Cooldown" then
    local c = setmetatable({ parent = parent, hide = true }, CDmt)
    if name then _G[name] = c end
    return c
  end
  return realCF(kind, name, parent, template)
end
local cvars = { countdownForCooldowns = "0" }
GetCVar = function(k) return cvars[k] end
SetCVar = function(k, v) cvars[k] = tostring(v) end
STANDARD_TEXT_FONT = "Fonts\\FRIZQT__.TTF"
-- buttons
local function Button(name, w, extra)
  local b = CreateFrame("CheckButton", name)
  b:SetSize(w, w)
  for k, v in pairs(extra or {}) do b[k] = v end
  b.cooldown = CreateFrame("Cooldown", name and (name .. "Cooldown"), b, "CooldownFrameTemplate")
  return b
end
local blizz = Button("ActionButton1", 45, { action = 1 })
local bt4 = Button("BT4Button13", 36, { _state_action = 13 })
local lab = Button(nil, 40, { __LAB_Version = 120 })            -- unnamed LibActionButton button
local buff = Button("BuffFrameAura1", 30)                       -- not an action button
blizz.chargeCooldown = CreateFrame("Cooldown", nil, blizz)
-- a cooldown already running before login
bt4.cooldown.hide = true
local ns = SIM.LoadAddon(REPO .. "/TwizCD", "TwizCD")
SIM.Fire("ADDON_LOADED", "TwizCD"); SIM.Fire("PLAYER_LOGIN"); SIM.Fire("PLAYER_ENTERING_WORLD"); SIM.Advance(2)
assert(cvars.countdownForCooldowns == "1", "game setting on")
assert(bt4.cooldown.hide == false, "sweep picked up the Bartender button")
-- cooldowns start
for _, b in ipairs({ blizz, bt4, lab, buff }) do b.cooldown:SetCooldown(100, 30) end
blizz.chargeCooldown:SetCooldown(100, 30)
assert(blizz.cooldown.hide == false and lab.cooldown.hide == false, "numbers on")
assert(buff.cooldown.hide == true, "buff left alone")
assert(blizz.chargeCooldown.hide ~= false, "charge cooldown left alone")
assert(blizz.cooldown.minms == 1600, "no number for the GCD")
L(("sizes: blizz %d bt4 %d lab %d"):format(blizz.cooldown.fs.size, bt4.cooldown.fs.size, lab.cooldown.fs.size))
assert(blizz.cooldown.fs.size == 23 and bt4.cooldown.fs.size == 18, "size from the button")
-- a bar addon hides numbers again: they come back
bt4.cooldown:SetHideCountdownNumbers(true)
assert(bt4.cooldown.hide == false, "kept on against the bar addon")
-- size
SlashCmdList.TWIZCD("size 150")
assert(bt4.cooldown.fs.size == 27, "size 150%")
-- gcd
SlashCmdList.TWIZCD("gcd"); assert(blizz.cooldown.minms == 0, "gcd numbers")
-- all
SlashCmdList.TWIZCD("all"); buff.cooldown:SetCooldown(1, 5); assert(buff.cooldown.hide == false, "all: buff too")
SlashCmdList.TWIZCD("all"); assert(buff.cooldown.hide == true, "all off: buff hidden again")
-- off: numbers hidden, game setting put back
SlashCmdList.TWIZCD("off")
assert(blizz.cooldown.hide == true and cvars.countdownForCooldowns == "0", "off restores")
SlashCmdList.TWIZCD("on"); assert(blizz.cooldown.hide == false and cvars.countdownForCooldowns == "1", "on again")
SlashCmdList.TWIZCD("")
L("ok")
-- 1.0.1: a nameplate aura icon hides its numbers with a value addons can't test in a fight
local SECRET = setmetatable({}, { __index = function() error("secret boolean tested") end })
issecretvalue = function(v) return v == SECRET end
local plate = CreateFrame("Frame", "NamePlate1Aura1")
local pcd = CreateFrame("Cooldown", nil, plate, "CooldownFrameTemplate")
pcd:SetCooldown(1, 10)
local ok = pcall(pcd.SetHideCountdownNumbers, pcd, SECRET)
assert(ok, "nameplate aura with a secret value: no error")
-- one of our buttons gets a secret value too: no error, left alone until the next update
ok = pcall(bt4.cooldown.SetHideCountdownNumbers, bt4.cooldown, SECRET)
assert(ok, "our button with a secret value: no error")
issecretvalue = nil
L("secret ok")
