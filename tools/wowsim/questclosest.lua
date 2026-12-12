-- TwizQuest 1.27.0 / 1.27.1: solo, the route goes to the closest ready stop next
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

-- 1.27.1: built nearest-first from every candidate, not only the XP-rate pick
do
  local C = { id = 3, xp = 100, stops = {} }   -- low XP, right next to you
  local D = { id = 4, xp = 9000, stops = {} }  -- huge XP, far
  local E = { id = 5, xp = 500, active = true, stops = {} }  -- in your log, objective unknown
  local function add(q, role, x, y, kind) local t = { q = q, role = role, x = x, y = y, work = 10, kind = kind }; q.stops[#q.stops + 1] = t; return t end
  add(C, 1, 20, 0); add(C, 2, 40, 0); add(C, 3, 20, 0)
  add(D, 1, 2000, 0); add(D, 2, 2100, 0); add(D, 3, 2000, 0)
  add(E, 2, 0, 0, "todo"); add(E, 3, 60, 0)
  local r = ns.BuildNearest({ D, C, E }, 5, { x = 0, y = 0, isStart = true }, 3600)
  local ids = {}
  for i, st in ipairs(r) do ids[i] = st.q.id .. ":" .. st.role end
  L("nearest build: " .. table.concat(ids, " "))
  assert(r[1].q == C, "the low-XP quest next to you comes first")
  assert(ids[#ids - 2] ~= nil)
  -- the unplaced objective isn't first and comes before its turn-in
  local todoAt, turnAt
  for i, st in ipairs(r) do if st.q == E and st.role == 2 then todoAt = i end; if st.q == E and st.role == 3 then turnAt = i end end
  assert(todoAt and turnAt and todoAt > 1 and todoAt < turnAt, "todo not first, before its turn-in")
  -- log full: no new quests picked up, only the one in your log
  local r2 = ns.BuildNearest({ D, C, E }, 0, { x = 0, y = 0, isStart = true }, 3600)
  for _, st in ipairs(r2) do assert(st.q == E, "log full: only quests already in it") end
  -- the plan's time runs out: no new quests after it
  local r3 = ns.BuildNearest({ D, C, E }, 5, { x = 0, y = 0, isStart = true }, 30)
  for _, st in ipairs(r3) do assert(st.q ~= D, "the far quest doesn't fit 30 s") end
end
