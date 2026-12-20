-- TwizQuest 1.27.3: closing/opening the window in a fight waits for the fight to end (it holds a secure button)
local f = io.open(REPO .. "/tools/wowsim/quest.lua"); local src = f:read("*a"); f:close()
src = src:sub(1, src:find("%-%- 1%) fresh plan") - 1)
assert(loadstring(src))()
local L = function(s) SIM.log[#SIM.log + 1] = s end
local fr = TwizQuestFrame
fr:Show()
local hides = 0
local realHide = fr.Hide
fr.Hide = function(self) assert(not InCombatLockdown(), "Hide in combat would be blocked"); hides = hides + 1; return realHide(self) end
fr.SetShown = function(self, on) if on then self:Show() else self:Hide() end end
local combat = true
InCombatLockdown = function() return combat end
SlashCmdList.QUESTROUTE("")      -- /tq toggles: in a fight
assert(fr:IsShown() and hides == 0, "still shown during the fight")
combat = false
SIM.Fire("PLAYER_REGEN_ENABLED")
assert(not fr:IsShown() and hides == 1, "closed after the fight")
SlashCmdList.QUESTROUTE(""); assert(fr:IsShown(), "opens out of combat")
L("ok")
