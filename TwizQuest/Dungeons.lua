-- TwizQuest dungeon guide (1.23.0): pick a dungeon and see every quest for it - where each one
-- starts, the quests that lead up to it, the follow-ups after it - and what to do next, kept up
-- to date as you pick up, progress and turn in quests. /tq dungeon, or "more" > Dungeon quests.
local ADDON, NS = ...
local S = NS.Skin

local G = {}            -- module state
NS.DungeonGuide = G
local index             -- [dungeonAreaId] = { questId, ... }
local names             -- [dungeonAreaId] = name
local wayUID

------------------------------------------------------------------------
-- Quest data (Questie) and your progress (the game)
------------------------------------------------------------------------
local function ZoneName(area)
    local n = C_Map and C_Map.GetAreaInfo and C_Map.GetAreaInfo(area)
    if (not n or n == "") and names and names[area] then n = names[area] end
    if (not n or n == "") then
        local B = NS.Bridge()
        local ok, dn = pcall(B.ZoneDB.GetLocalizedDungeonName, B.ZoneDB, area)
        n = ok and dn or nil
    end
    return n or ("zone " .. tostring(area))
end
G.ZoneName = ZoneName

local function DungeonOf(area)
    local B = NS.Bridge()
    if type(area) ~= "number" or area <= 0 then return nil end
    local ok, isD = pcall(B.ZoneDB.IsDungeonZone, area)
    if not (ok and isD) then return nil end
    local dungeons = B.ZoneDB:GetDungeons() or {}
    if dungeons[area] then return area end
    local okP, parent = pcall(B.ZoneDB.GetParentZoneId, B.ZoneDB, area)
    if okP and parent and dungeons[parent] then return parent end
    return area
end

-- quests for your race and class (Questie's bit masks; nil/0 = everyone)
local function ForMe(id)
    local band = bit and bit.band
    if not band then return true end
    local races = NS.Q(id, "requiredRaces")
    if type(races) == "number" and races > 0 then
        local _, _, raceID = UnitRace("player")
        if raceID and band(races, 2 ^ (raceID - 1)) == 0 then return false end
    end
    local classes = NS.Q(id, "requiredClasses")
    if type(classes) == "number" and classes > 0 then
        local _, _, classID = UnitClass("player")
        if classID and band(classes, 2 ^ (classID - 1)) == 0 then return false end
    end
    return true
end
G.ForMe = ForMe

-- which dungeon each quest belongs to (built once, the first time the guide opens)
function G.BuildIndex()
    if index then return index end
    local B = NS.Bridge()
    if not B then return nil end
    index, names = {}, {}
    for area, d in pairs(B.ZoneDB:GetDungeons() or {}) do
        names[area] = (type(d) == "table" and d[1]) or nil
    end
    for id in pairs(B.DB.QuestPointers or {}) do
        local area = DungeonOf(NS.Q(id, "zoneOrSort"))
        if area and ForMe(id) then
            index[area] = index[area] or {}
            table.insert(index[area], id)
        end
    end
    return index
end

local function Done(id)
    return C_QuestLog.IsQuestFlaggedCompleted and C_QuestLog.IsQuestFlaggedCompleted(id) and true or false
end
local function InLog(id)
    return C_QuestLog.GetLogIndexForQuestID and C_QuestLog.GetLogIndexForQuestID(id) and true or false
end
local function Complete(id) return C_QuestLog.IsComplete and C_QuestLog.IsComplete(id) and true or false end

-- done / turnin / doing / pickup / level / later
function G.Status(id)
    if Done(id) then return "done" end
    if InLog(id) then return Complete(id) and "turnin" or "doing" end
    local need = NS.Q(id, "requiredLevel") or 0
    if need > (UnitLevel("player") or 1) then return "level" end
    local B = NS.Bridge()
    local ok, doable = pcall(B.DB.IsDoable, id)
    if ok and doable then return "pickup" end
    return "later"
end

------------------------------------------------------------------------
-- Chains: the quests before (prerequisites) and after (follow-ups)
------------------------------------------------------------------------
local function Prereqs(id, out, seen, depth)
    if depth > 8 then return end
    local group = NS.Q(id, "preQuestGroup")        -- all of these
    for _, p in ipairs(type(group) == "table" and group or {}) do
        p = math.abs(p)
        if not seen[p] and ForMe(p) then
            seen[p] = true
            Prereqs(p, out, seen, depth + 1)
            out[#out + 1] = p
        end
    end
    local single = NS.Q(id, "preQuestSingle")      -- any one of these
    if type(single) == "table" and #single > 0 then
        local pick
        for _, p in ipairs(single) do if Done(p) or InLog(p) then pick = p; break end end
        if not pick then for _, p in ipairs(single) do if ForMe(p) then pick = p; break end end end
        if pick and not seen[pick] then
            seen[pick] = true
            Prereqs(pick, out, seen, depth + 1)
            out[#out + 1] = pick
        end
    end
end

function G.Chain(id)
    local list, seen = {}, { [id] = true }
    Prereqs(id, list, seen, 0)
    list[#list + 1] = id
    local nxt, guard = NS.Q(id, "nextQuestInChain"), 0
    while type(nxt) == "number" and nxt > 0 and not seen[nxt] and guard < 10 do
        seen[nxt] = true
        if ForMe(nxt) then list[#list + 1] = nxt end
        nxt, guard = NS.Q(nxt, "nextQuestInChain"), guard + 1
    end
    return list
end

-- the dungeon's quests as chains, without showing a quest twice
function G.Chains(area)
    G.BuildIndex()
    local ids = index and index[area] or {}
    local chains, shownIn = {}, {}
    table.sort(ids, function(a, b) return (NS.Q(a, "questLevel") or 0) < (NS.Q(b, "questLevel") or 0) end)
    for _, id in ipairs(ids) do
        local c = G.Chain(id)
        chains[#chains + 1] = { root = id, steps = c }
    end
    -- drop a chain whose dungeon quest already appears inside a longer one
    table.sort(chains, function(a, b) return #a.steps > #b.steps end)
    local keep = {}
    for _, c in ipairs(chains) do
        if not shownIn[c.root] then
            keep[#keep + 1] = c
            for _, s in ipairs(c.steps) do shownIn[s] = true end
        end
    end
    table.sort(keep, function(a, b) return (NS.Q(a.root, "questLevel") or 0) < (NS.Q(b.root, "questLevel") or 0) end)
    return keep
end

------------------------------------------------------------------------
-- Where: the nearest spawn of whoever starts / ends a quest
------------------------------------------------------------------------
local function Nearest(spawns, who)
    if type(spawns) ~= "table" then return nil end
    local px, py, pinst = NS.PlayerPos()
    local best
    for area, list in pairs(spawns) do
        for _, c in ipairs(type(list) == "table" and list or {}) do
            local x, y = c[1], c[2]
            if type(x) == "number" and type(y) == "number" and x > 0 and y > 0 then
                local wx, wy, inst, map = NS.World(area, x, y)
                local d = (wx and px and inst == pinst) and NS.Dist(px, py, wx, wy) or nil
                local p = { who = who, area = area, zone = ZoneName(area), mx = x, my = y, map = map, dist = d,
                            inDungeon = DungeonOf(area) ~= nil, x = wx, y = wy, inst = inst }
                if not best or (d and (not best.dist or d < best.dist)) then best = p end
            end
        end
    end
    return best
end

local function Who(by)
    if type(by) ~= "table" then return nil end
    local best
    for _, npc in ipairs(by[1] or {}) do
        local p = Nearest(NS.N(npc, "spawns"), NS.N(npc, "name"))
        if p and (not best or (p.dist and (not best.dist or p.dist < best.dist))) then best = p end
    end
    for _, o in ipairs(by[2] or {}) do
        local p = Nearest(NS.O(o, "spawns"), NS.O(o, "name"))
        if p and (not best or (p.dist and (not best.dist or p.dist < best.dist))) then best = p end
    end
    if not best then
        for _, item in ipairs(by[3] or {}) do
            return { who = NS.I(item, "name") or ("#" .. item), item = true }
        end
    end
    return best
end
function G.Starter(id) return Who(NS.Q(id, "startedBy")) end
function G.Finisher(id) return Who(NS.Q(id, "finishedBy")) end

------------------------------------------------------------------------
-- One line per step
------------------------------------------------------------------------
local function Place(p)
    if not p then return S.Color("faint", "location unknown") end
    if p.item then return S.Color("muted", "the item ") .. S.Color("text", p.who) end
    local where = p.who and (S.Color("text", p.who) .. S.Color("muted", ", ")) or ""
    where = where .. S.Color("muted", p.zone .. (p.mx and (" %.0f,%.0f"):format(p.mx, p.my) or ""))
    if p.dist then where = where .. S.Color("faint", (" · %d yd"):format(p.dist)) end
    return where
end

local function Objectives(id)
    local ok, objs = pcall(C_QuestLog.GetQuestObjectives, id)
    local parts = {}
    for _, o in ipairs(ok and type(objs) == "table" and objs or {}) do
        local t = NS.safe(o.text)
        if t and t ~= "" then parts[#parts + 1] = NS.safe(o.finished) and S.Color("green", t) or S.Color("text", t) end
    end
    return table.concat(parts, S.Color("faint", "; "))
end

local ICON = {
    done = "|TInterface\\RaidFrame\\ReadyCheck-Ready:12|t",
    turnin = "|TInterface\\GossipFrame\\ActiveQuestIcon:12|t",
    pickup = "|TInterface\\GossipFrame\\AvailableQuestIcon:12|t",
    doing = "|TInterface\\RaidFrame\\ReadyCheck-Waiting:12|t",
    level = "|TInterface\\RaidFrame\\ReadyCheck-NotReady:12|t",
    later = "|TInterface\\RaidFrame\\ReadyCheck-Waiting:12|t",
}

-- returns text, where (for the waypoint), status
function G.StepLine(id, dungeonArea)
    local st = G.Status(id)
    local name = NS.Q(id, "name") or ("quest " .. id)
    local lvl = NS.Q(id, "questLevel")
    local nm = S.Color(st == "done" and "faint" or "gold", name) .. (lvl and lvl > 0 and S.Color("faint", " [" .. lvl .. "]") or "")
    local icon = ICON[st] .. " "
    if st == "done" then return icon .. nm .. S.Color("faint", " - done"), nil, st end
    if st == "turnin" then
        local p = G.Finisher(id)
        return icon .. S.Color("green", "Turn in ") .. nm .. S.Color("muted", " at ") .. Place(p), p, st
    end
    if st == "doing" then
        local inD = NS.Q(id, "zoneOrSort") == dungeonArea
        local obj = Objectives(id)
        return icon .. S.Color("blue", "Do ") .. nm .. (obj ~= "" and (S.Color("muted", ": ") .. obj) or "")
            .. (inD and S.Color("faint", " (in " .. ZoneName(dungeonArea) .. ")") or ""), nil, st
    end
    local p = G.Starter(id)
    if st == "pickup" then
        return icon .. S.Color("gold", "Pick up ") .. nm .. S.Color("muted", " from ") .. Place(p), p, st
    end
    if st == "level" then
        return icon .. S.Color("orange", ("At level %d: "):format(NS.Q(id, "requiredLevel") or 0)) .. nm
            .. S.Color("muted", " from ") .. Place(p), p, st
    end
    return icon .. S.Color("faint", "Then: ") .. nm .. S.Color("muted", " from ") .. Place(p), p, st
end

-- the next thing to do for this dungeon: a turn-in first, then a pick-up (nearest), then the dungeon
function G.Next(area, chains)
    local best = {}
    for _, c in ipairs(chains) do
        for _, id in ipairs(c.steps) do
            local st = G.Status(id)
            if st == "turnin" or st == "pickup" then
                local p = (st == "turnin") and G.Finisher(id) or G.Starter(id)
                local cur = best[st]
                if not cur or (p and p.dist and (not cur.p or not cur.p.dist or p.dist < cur.p.dist)) then
                    best[st] = { id = id, p = p, st = st }
                end
            elseif st == "doing" and not best.doing then
                best.doing = { id = id, st = st }
            end
        end
    end
    local n = best.turnin or best.pickup or best.doing
    if n and n.st == "doing" then
        -- head for the dungeon's entrance
        local B = NS.Bridge()
        local ok, loc = pcall(B.ZoneDB.GetDungeonLocation, B.ZoneDB, area)
        if ok and type(loc) == "table" then
            for zone, pts in pairs(loc) do
                local c = type(pts) == "table" and (type(pts[1]) == "table" and pts[1] or pts) or nil
                if c and type(c[1]) == "number" then
                    local p = Nearest({ [zone] = { { c[1], c[2] } } }, ZoneName(area) .. " entrance")
                    if p then n.p = p end
                    break
                end
            end
        end
    end
    return n
end

------------------------------------------------------------------------
-- Waypoints
------------------------------------------------------------------------
function G.Way(p, title, silent)
    if not p or not p.map or not p.mx then return false end
    if NS.ClearRouteWaypoint then NS.ClearRouteWaypoint() end
    G.wayP = p
    local placed = false
    if TomTom and TomTom.AddWaypoint then
        if wayUID and TomTom.RemoveWaypoint then pcall(TomTom.RemoveWaypoint, TomTom, wayUID) end
        local ok, uid = pcall(TomTom.AddWaypoint, TomTom, p.map, p.mx / 100, p.my / 100,
            { title = title, from = "TwizQuest", persistent = false, crazy = true })
        if ok and uid then wayUID, placed = uid, true end
    end
    if not placed and C_Map and C_Map.SetUserWaypoint and UiMapPoint then
        placed = pcall(C_Map.SetUserWaypoint, UiMapPoint.CreateFromCoordinates(p.map, p.mx / 100, p.my / 100))
        if C_SuperTrack and C_SuperTrack.SetSuperTrackedUserWaypoint then pcall(C_SuperTrack.SetSuperTrackedUserWaypoint, true) end
    end
    if placed and not silent then NS.Print("waypoint set: " .. title) end
    return placed
end

------------------------------------------------------------------------
-- The list of dungeons (yours: the ones with quests for you that aren't all done)
------------------------------------------------------------------------
function G.List(all)
    G.BuildIndex()
    local out, me = {}, UnitLevel("player") or 1
    for area, ids in pairs(index or {}) do
        local lo, hi, open = nil, nil, 0
        for _, id in ipairs(ids) do
            local l = NS.Q(id, "questLevel") or 0
            if l > 0 then lo = math.min(lo or l, l); hi = math.max(hi or l, l) end
            if not Done(id) then open = open + 1 end
        end
        if all or (open > 0 and (lo or 0) <= me + 10) then
            out[#out + 1] = { area = area, name = ZoneName(area), lo = lo or 0, hi = hi or 0, open = open, total = #ids }
        end
    end
    table.sort(out, function(a, b) if a.lo ~= b.lo then return a.lo < b.lo end return a.name < b.name end)
    return out
end

function G.Find(text)
    text = (text or ""):lower()
    if text == "" then return nil end
    for _, d in ipairs(G.List(true)) do
        if d.name:lower() == text then return d.area end
    end
    for _, d in ipairs(G.List(true)) do
        if d.name:lower():find(text, 1, true) then return d.area end
    end
end

------------------------------------------------------------------------
-- The window
------------------------------------------------------------------------
local frame, rows = nil, {}
local ROWH = 18
function G.Rows() return rows end

local function Build()
    frame = CreateFrame("Frame", "TwizQuestDungeonFrame", UIParent, "BackdropTemplate")
    frame:SetSize(560, 440)
    frame:SetPoint("CENTER", 120, 40)
    frame:SetFrameStrata("MEDIUM")
    frame:SetMovable(true); frame:EnableMouse(true); frame:SetClampedToScreen(true)
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", frame.StartMoving)
    frame:SetScript("OnDragStop", frame.StopMovingOrSizing)
    S.Panel(frame)
    if UISpecialFrames then table.insert(UISpecialFrames, "TwizQuestDungeonFrame") end

    frame.title = S.Text(frame, "title")
    frame.title:SetPoint("TOPLEFT", 12, -10)
    frame.title:SetText("Dungeon quests")
    local close = S.IconButton(frame, "x", "Close", function() frame:Hide() end)
    close:SetPoint("TOPRIGHT", -6, -6)

    frame.pick = S.Button(frame, "Choose a dungeon", "secondary", 260, 24)
    frame.pick:SetPoint("TOPLEFT", 12, -32)
    frame.pick.menuBelow = true
    S.Menu(frame.pick, function()
        local items = {}
        for _, d in ipairs(G.List(NS.db.dungeonAll)) do
            local label = ("%s  (%d-%d) · %d quest%s left"):format(d.name, d.lo, d.hi, d.open, d.open == 1 and "" or "s")
            items[#items + 1] = { label, function() G.Show(d.area) end }
        end
        if #items == 0 then items[1] = { "No dungeon quests for you right now", nil, nil, disabled = true } end
        items[#items + 1] = { NS.db.dungeonAll and "Show only dungeons for my level" or "Show every dungeon",
            function() NS.db.dungeonAll = not NS.db.dungeonAll; C_Timer.After(0, function() frame.pick:Click() end) end }
        return items
    end)
    frame.way = S.Button(frame, "Waypoint to next", "primary", 140, 24, function() G.WayNext(false) end)
    frame.way:SetPoint("LEFT", frame.pick, "RIGHT", 8, 0)
    frame.auto = S.Button(frame, "", "secondary", 110, 24, function()
        NS.db.dungeonAutoWay = not NS.db.dungeonAutoWay; G.Refresh()
    end)
    frame.auto:SetPoint("LEFT", frame.way, "RIGHT", 6, 0)
    S.Tip(frame.auto, "Auto waypoint", "Keep the waypoint on the next step as you go")

    frame.next = S.Text(frame, "body")
    frame.next:SetPoint("TOPLEFT", 12, -66); frame.next:SetPoint("RIGHT", -12, 0)
    frame.next:SetWordWrap(true)

    local sf = CreateFrame("ScrollFrame", "TwizQuestDungeonScroll", frame, "UIPanelScrollFrameTemplate")
    sf:SetPoint("TOPLEFT", 10, -100); sf:SetPoint("BOTTOMRIGHT", -30, 10)
    frame.content = CreateFrame("Frame", nil, sf)
    frame.content:SetSize(510, 10)
    sf:SetScrollChild(frame.content)
    frame.scroll = sf

    frame:SetScript("OnShow", function() G.Refresh() end)
    frame:SetScript("OnHide", function()
        G.wayP = nil
        if wayUID and TomTom and TomTom.RemoveWaypoint and NS.db.dungeonAutoWay ~= false then
            pcall(TomTom.RemoveWaypoint, TomTom, wayUID); wayUID = nil
        end
        if NS.RestoreRouteWaypoint then NS.RestoreRouteWaypoint() end
        if NS.DrawMiniLine then pcall(NS.DrawMiniLine) end
    end)
    local acc = 0
    frame:SetScript("OnUpdate", function(_, el)    -- distances change as you move
        acc = acc + el
        if acc > 2 then acc = 0; G.Refresh() end
    end)
    frame:Hide()
end

local function Row(i)
    local r = rows[i]
    if r then return r end
    r = CreateFrame("Button", nil, frame.content)
    r:SetHeight(ROWH)
    r.text = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    r.text:SetPoint("LEFT", 4, 0); r.text:SetPoint("RIGHT", -4, 0)
    r.text:SetJustifyH("LEFT"); r.text:SetWordWrap(false)
    local hl = r:CreateTexture(nil, "HIGHLIGHT"); hl:SetAllPoints(); hl:SetColorTexture(1, 1, 1, 0.06)
    r:SetScript("OnClick", function(self)
        if self.where then G.Way(self.where, self.title)
        elseif self.qid then NS.Print("no location for that step yet.") end
    end)
    r:SetScript("OnEnter", function(self)
        if not self.qid then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:AddLine(NS.Q(self.qid, "name") or "", S.C.gold[1], S.C.gold[2], S.C.gold[3])
        GameTooltip:AddLine((self.text:GetText() or ""):gsub("|T.-|t", ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""), 1, 1, 1, true)
        if self.where then GameTooltip:AddLine("Click: waypoint here", 0.5, 0.8, 1) end
        GameTooltip:Show()
    end)
    r:SetScript("OnLeave", function() GameTooltip:Hide() end)
    rows[i] = r
    return r
end

local lastNext
function G.Refresh()
    if not frame or not frame:IsShown() then return end
    frame.auto:SetText("Auto: " .. (NS.db.dungeonAutoWay ~= false and "on" or "off"))
    local B = NS.Bridge()
    if not B then frame.next:SetText(S.Color("muted", "Questie is still loading...")); return end
    local area = NS.db.dungeonPick
    if not area then
        frame.pick:SetText("Choose a dungeon")
        frame.next:SetText(S.Color("muted", "Choose a dungeon to see all of its quests: where they start, what leads up to them, and what to do next."))
        for _, r in ipairs(rows) do r:Hide() end
        return
    end
    frame.pick:SetText(ZoneName(area))
    local chains = G.Chains(area)
    local n = 0
    local function add(text, where, qid, title, indent)
        n = n + 1
        local r = Row(n)
        r:ClearAllPoints()
        r:SetPoint("TOPLEFT", indent or 0, -(n - 1) * ROWH); r:SetPoint("RIGHT", frame.content, "RIGHT")
        r.text:SetText(text); r.where, r.qid, r.title = where, qid, title
        r:Show()
    end
    local open = 0
    for _, c in ipairs(chains) do
        local allDone = true
        for _, id in ipairs(c.steps) do if G.Status(id) ~= "done" then allDone = false end end
        if not allDone then open = open + 1 end
        add(S.Color(allDone and "faint" or "text", (NS.Q(c.root, "name") or "?") .. (allDone and "  - all done" or "")), nil, nil, nil, 0)
        for _, id in ipairs(c.steps) do
            local text, where, st = G.StepLine(id, area)
            add(text, where, id, (st == "turnin" and "Turn in: " or "Pick up: ") .. (NS.Q(id, "name") or ""), 14)
        end
    end
    if #chains == 0 then add(S.Color("muted", "No quests for your race and class in this dungeon."), nil, nil, nil, 0) end
    for i = n + 1, #rows do rows[i]:Hide() end
    frame.content:SetHeight(math.max(10, n * ROWH))

    local nx = G.Next(area, chains)
    G.next = nx
    if G.OwnsWaypoint() and NS.ClearRouteWaypoint then NS.ClearRouteWaypoint() end
    if not nx then
        frame.next:SetText(open == 0 and #chains > 0 and S.Color("green", "Every quest here is done.")
            or S.Color("muted", "Nothing to do for this dungeon right now (check the levels below)."))
    else
        local nm = NS.Q(nx.id, "name") or "?"
        local verb = nx.st == "turnin" and S.Color("green", "Turn in ") or nx.st == "pickup" and S.Color("gold", "Pick up ")
            or S.Color("blue", "Go do ")
        local where = nx.p and (S.Color("muted", nx.st == "doing" and " - head to " or " at ") .. Place(nx.p)) or ""
        frame.next:SetText(S.Color("muted", "NEXT: ") .. verb .. S.Color("gold", nm) .. where)
        local key = nx.st .. ":" .. nx.id
        if NS.db.dungeonAutoWay ~= false and key ~= lastNext and nx.p then
            G.Way(nx.p, (nx.st == "turnin" and "Turn in: " or nx.st == "pickup" and "Pick up: " or "Dungeon: ") .. nm, true)
        end
        lastNext = key
    end
end

-- the main route leaves the waypoint alone while the guide is open and steering it
function G.OwnsWaypoint()
    return frame and frame:IsShown() and NS.db.dungeonPick and NS.db.dungeonAutoWay ~= false and true or false
end
-- where the minimap line should point while the guide steers (nil: follow the route)
function G.LineTarget()
    if not G.OwnsWaypoint() then return nil end
    local p = G.next and G.next.p
    if p and p.x and p.y then return p end
    return false   -- the guide owns it but has no spot on this map: no line
end

function G.WayNext(silent)
    local nx = G.next
    if not nx or not nx.p then NS.Print("no next step with a location right now."); return end
    local nm = NS.Q(nx.id, "name") or "?"
    if not G.Way(nx.p, (nx.st == "turnin" and "Turn in: " or nx.st == "pickup" and "Pick up: " or "Dungeon: ") .. nm, silent) then
        NS.Print("couldn't place a waypoint there.")
    end
end

function G.Show(area)
    if not NS.Bridge() then NS.Print("Questie is still loading - try again in a moment."); return end
    if not frame then Build() end
    if area then NS.db.dungeonPick = area; lastNext = nil end
    frame:Show()
    G.Refresh()
end

function G.Toggle()
    if frame and frame:IsShown() then frame:Hide() else G.Show() end
end

-- keep it current while it's open
local ev = CreateFrame("Frame")
for _, e in ipairs({ "QUEST_LOG_UPDATE", "QUEST_ACCEPTED", "QUEST_TURNED_IN", "QUEST_REMOVED", "PLAYER_LEVEL_UP", "ZONE_CHANGED_NEW_AREA" }) do
    pcall(ev.RegisterEvent, ev, e)
end
local queued
ev:SetScript("OnEvent", function()
    if not frame or not frame:IsShown() or queued then return end
    queued = true
    C_Timer.After(0.5, function() queued = false; G.Refresh() end)
end)

-- /tq dungeon [name]
function NS.DungeonCmd(rest)
    rest = rest and rest:gsub("^%s+", ""):gsub("%s+$", "") or ""
    if rest == "" then G.Toggle(); return end
    if not NS.Bridge() then NS.Print("Questie is still loading - try again in a moment."); return end
    local area = G.Find(rest)
    if not area then NS.Print("no dungeon called \"" .. rest .. "\" with quests for you."); return end
    G.Show(area)
end
