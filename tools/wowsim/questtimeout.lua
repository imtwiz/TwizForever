-- TwizQuest 1.22.2: a plan that never finishes is stopped after 60 s and reported
local f = io.open(REPO .. "/tools/wowsim/quest.lua"); local src = f:read("*a"); f:close()
src = src:sub(1, src:find("%-%- 1%) fresh plan") - 1)
assert(loadstring(src))()
local ns = TwizQuest
local L = function(s) SIM.log[#SIM.log + 1] = s end
SIM.Advance(5)
local realPos = ns.PlayerPos
ns.PlayerPos = function(...) if not coroutine.running() then return realPos(...) end while true do ns.planStage = "test loop"; coroutine.yield() end end
local got
local realOnPlan = ns.OnPlan
ns.OnPlan = function(r, why) got = why or "result"; realOnPlan(r, why) end
while ns.IsPlanning() do SIM.Advance(1) end -- let any plan already running finish
got = nil
ns.Plan(true)
assert(ns.IsPlanning()); L("planning started")
SIM.Advance(30); assert(ns.IsPlanning()); L("30 s: still planning (" .. tostring(ns.planStage) .. ")")
SIM.Advance(35)
L("65 s: planning=" .. tostring(ns.IsPlanning()) .. " why=" .. tostring(got) .. " | " .. tostring(ns.db.lastError and ns.db.lastError.msg))
assert(not ns.IsPlanning() and got and got:find("too long") and ns.db.lastError.msg:find("test loop"))
ns.PlayerPos = realPos
SIM.Advance(15) -- the retry 10 s later plans normally
while ns.IsPlanning() do SIM.Advance(1) end
L("retry: " .. tostring(got)); assert(got == "result")
