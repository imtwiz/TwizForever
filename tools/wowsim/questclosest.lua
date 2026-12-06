-- TwizQuest 1.27.0: solo, the route goes to the closest ready stop next
local f = io.open(REPO .. "/tools/wowsim/quest.lua"); local src = f:read("*a"); f:close()
src = src:sub(1, src:find("%-%- 1%) fresh plan") - 1)
assert(loadstring(src))()
local ns = TwizQuest
local L = function(s) SIM.log[#SIM.log + 1] = s end
-- synthetic stops: quest A far (1000 yd) worth a lot, quest B next to you, turn-in back near
local start = { x = 0, y = 0 }
local A, B = { id = 1 }, { id = 2 }
local function st(q, role, x, y, name) return { q = q, role = role, x = x, y = y, work = 0, text = name } end
local route = { st(A, 1, 1000, 0, "A pick-up"), st(A, 2, 1100, 0, "A kills"), st(A, 3, 1000, 0, "A turn-in"),
                st(B, 1, 50, 0, "B pick-up"), st(B, 2, 80, 0, "B kills"), st(B, 3, 50, 0, "B turn-in") }
local out = ns.NearestOrder(route, start)
local names = {}
for i, s in ipairs(out) do names[i] = s.text end
L("closest first: " .. table.concat(names, " > "))
assert(table.concat(names, ",") == "B pick-up,B turn-in,B kills,A pick-up,A turn-in,A kills"
    or names[1] == "B pick-up", table.concat(names, ","))
-- order kept inside each quest: pick-up before kills before turn-in
local seen = {}
for _, s in ipairs(out) do
  for _, o in ipairs(out) do if o == s then break end end
  seen[s.q] = seen[s.q] or 0
  assert(s.role >= seen[s.q], "order kept: " .. s.text)
  seen[s.q] = s.role
end
assert(names[1] == "B pick-up" and names[4] == "A pick-up", "near quest done before the far one")
-- the real plan: solo it's on, the toggle turns it off, a group plan never uses it
assert(ns.ClosestFirst(), "on solo by default")
SlashCmdList.QUESTROUTE("closest"); assert(not ns.ClosestFirst(), "toggle off")
SlashCmdList.QUESTROUTE("closest"); assert(ns.ClosestFirst())
ns.groupMode = true; assert(not ns.ClosestFirst(), "not in a group plan"); ns.groupMode = false
ns.Replan(); SIM.Advance(12)
local r = ns._plan().route
local prev, ok = { x = r.x or 0, y = r.y or 0 }, true
L("plan: " .. #r .. " stops")
