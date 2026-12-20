-- TwizQuest 1.27.4: right-click the Next card skips its quest (it used to set the waypoint)
local f = io.open(REPO .. "/tools/wowsim/quest.lua"); local src = f:read("*a"); f:close()
src = src:sub(1, src:find("%-%- 1%) fresh plan") - 1)
assert(loadstring(src))()
local L = function(s) SIM.log[#SIM.log + 1] = s end
local fr = TwizQuestFrame
local card = TwizQuestFrame.card
card.step = { q = { id = 2747, name = "Dark Council" }, role = 1, kind = "quest" }

assert(card and card.step and card.step.q, "found the Next card with a quest")
local q = card.step.q
local skipped
local real = TwizQuest.SkipQuest
TwizQuest.SkipQuest = function(id, why) skipped = { id, why } end
local wp = 0
local realWay = TomTom
card.__scripts.OnClick(card, "RightButton")
assert(skipped and skipped[1] == q.id and skipped[2] == "manual", "right-click skips " .. tostring(q.name))
L("skipped " .. tostring(q.name))
L("ok")
