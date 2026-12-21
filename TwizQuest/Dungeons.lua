-- TwizQuest dungeon guide (1.23.0) and zone guide (1.24.0): pick a dungeon - or a zone - and see
-- every quest for it: where each one starts, the quests that lead up to it, the follow-ups after
-- it, what's left of it, and what to do next, kept up to date as you pick up, progress and turn in
-- quests. /tq dungeon and /tq zone, or the "more" menu.
local ADDON, NS = ...
local S = NS.Skin

local G = {}            -- module state
NS.DungeonGuide = G
local index             -- [dungeonAreaId] = { questId, ... }
local zindex            -- [zoneAreaId] = { questId, ... } (1.24.0: every other zone)
local names             -- [dungeonAreaId] = name
local wayUID

------------------------------------------------------------------------
-- Quest data (Questie) and your progress (the game)
------------------------------------------------------------------------
local function ZoneName(area)
    if NS.DungeonGuide.NAMES and NS.DungeonGuide.NAMES[area] then return NS.DungeonGuide.NAMES[area] end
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

-- 1.26.0: WoW Forever's nine new dungeons (area IDs from QuestieDB's Forever zone data), so the
-- guide lists them even with an older Questie that doesn't know them as dungeons yet
G.FOREVER_DUNGEONS = {
    [16919] = "The Hall of Thanes",          -- 13-18, beneath Ironforge
    [16611] = "Ruins of Lordaeron",          -- 15-20, Tirisfal Glades
    [16732] = "Excavation Site: Wetlands",   -- 24-29
    [16544] = "City of Dalaran",             -- 28-33, Alterac Mountains
    [16550] = "The Drowned City",            -- off the coast of Stranglethorn Vale
    [16842] = "Krol'dok Stronghold",         -- 40-45, the Riverglades
    [16620] = "Alcaz Prison",                -- 48-53, Dustwallow Marsh
    [16554] = "Blackmaw Hold",               -- 55-60, Azshara
    [16667] = "The Shaper's Terrace",        -- 58-60, Un'Goro Crater
}
-- areas Questie files a dungeon's quests under that aren't that dungeon's own ID: Questie has the
-- six Shaper's Terrace quests (Panic at the Digsite, Mapping the Way Forward, Digestible Research,
-- The Dark Crystal, Crystalline Elements, Essence of Seeping Slimes) under 16985, an Un'Goro
-- sub-area, so the guide never showed them
G.DUNGEON_ALIAS = {
    [16985] = 16667,
    -- 1.29.0: every Ruins of Lordaeron quest is filed under the outdoor Ruins of Lordaeron (153), so
    -- the dungeon listed none of its ten quests
    [153] = 16611,
    -- Questie lists Dire Maul's wings as dungeons of their own, all named "Dire Maul"
    [10022] = 2557, [10023] = 2557, [10024] = 2557, [10025] = 2557, [10026] = 2557, [10027] = 2557,
}

-- 1.28.0: Blackrock Mountain as three dungeons. Questie files Lower and Upper Blackrock Spire as one
-- "Blackrock Spire" (1583); the Upper Spire quests go under their own entry here (7307, the area ID
-- the game later gave Upper Blackrock Spire), the rest stay as Lower Blackrock Spire. The two
-- Blackrock Depths quests given at its doorstep (Overmaster Pyron) join Blackrock Depths.
G.UBRS = 7307
G.NAMES = {
    [1583] = "Lower Blackrock Spire",
    [7307] = "Upper Blackrock Spire",
    [1584] = "Blackrock Depths",
}
G.DUNGEON_HOME = { [7307] = 1583 }   -- Questie's own area for an entry of ours (entrance, "in ...")
G.QUEST_DUNGEON = {
    [4734] = 7307, -- Egg Freezing (the Rookery)
    [4735] = 7307, -- Egg Collection
    [4907] = 7307, -- Tinkee Steamboil (leads to Egg Freezing)
    [4974] = 7307, -- For The Horde! (Rend Blackhand)
    [5089] = 7307, -- General Drakkisath's Command
    [5102] = 7307, -- General Drakkisath's Demise
    [5160] = 7307, -- The Matron Protectorate
    [6502] = 7307, -- Drakefire Amulet
    [6569] = 7307, -- Oculus Illusions
    [6602] = 7307, -- Blood of the Black Dragon Champion
    [7761] = 7307, -- Blackhand's Command
    [8989] = 7307, -- The Right Piece of Lord Valthalak's Amulet
    [8995] = 7307, -- Mea Culpa, Lord Valthalak
    [6821] = 7307, -- Eye of the Emberseer (Pyroguard Emberseer)
    [3906] = 1584, -- Disharmony of Flame (Overmaster Pyron, at the Depths' door)
    [4262] = 1584, -- Overmaster Pyron

    -- 1.29.0 audit: quests done inside a dungeon that Questie files under a zone, a class or a
    -- profession (found by where every one of their targets spawns, checked against the WoW Forever
    -- dungeon quest lists online)
    [98423] = 16919, -- The Treaty of Understanding (Hall of Thanes)
    [97290] = 16611, -- Unending Torment (the one filed under Undercity)
    [5306] = 1583,   -- Snakestone of the Shadow Huntress (Shadow Hunter Vosh'gajin)
    [8994] = 1583,   -- Final Preparations (Bodley: bracers and Blackrock oil from the Spire)
    [6822] = 2717, [6824] = 2717, [7786] = 2717,   -- The Molten Core, Hands of the Enemy, Thunderaan
    [7635] = 2159,   -- A Proper String (hunter)
    [79360] = 491, [96264] = 491,   -- Elemental Aid (shaman)
    [1951] = 796,    -- Rituals of Power (mage)
    [78676] = 796,   -- The Eye of Bhossca (rogue)
    [7629] = 2057,   -- Imp Delivery (warlock)
    [7668] = 2057, [8258] = 2057, [97169] = 2057,  -- The Darkreaver Menace (shaman)
    [5305] = 2017, [8869] = 2017, [5307] = 2017,   -- Sweet Serenity, Corruption
    [8953] = 2017, [9018] = 2017, [84181] = 2017, [84189] = 2017,  -- Anthion's Parting Words (mage)
    [84330] = 2017,  -- A Wee Bit O' Necromancy (paladin)
    [4143] = 1477, [4146] = 1477,  -- Haze of Evil, Zapper Fuel
    [8232] = 1477, [8236] = 1477, [8253] = 1477, [8257] = 1477, [8413] = 1477,  -- Sunken Temple class quests
    [8418] = 1477, [8422] = 1477, [8425] = 1477, [9053] = 1477,                 -- (A Better Ingredient: druid)
    [1192] = 1337,   -- Indurium Ore
    [1956] = 1337,   -- Power in Uldaman (mage)
    [80411] = 1176,  -- The Talisman of Kazdor (rogue)
    [7463] = 2557,   -- Arcane Refreshment (mage)
    [7581] = 2557, [7631] = 2557,  -- The Prison's Bindings, Dreadsteed of Xoroth (warlock)
    [99187] = 16554, -- The Reliquary of Tyr (paladin)
}

local function DungeonOf(area)
    local B = NS.Bridge()
    if type(area) ~= "number" or area <= 0 then return nil end
    if G.DUNGEON_ALIAS[area] then return G.DUNGEON_ALIAS[area] end
    if G.FOREVER_DUNGEONS[area] then return area end
    local ok, isD = pcall(B.ZoneDB.IsDungeonZone, area)
    if not (ok and isD) then return nil end
    local dungeons = B.ZoneDB:GetDungeons() or {}
    if dungeons[area] then return area end
    local okP, parent = pcall(B.ZoneDB.GetParentZoneId, B.ZoneDB, area)
    if okP and parent and dungeons[parent] then return parent end
    return area
end

-- quests for your race and class (Questie's bit masks; nil/0 = everyone)
-- 1.26.1: tested with arithmetic, not bit.band. WoW Forever's quest data carries race masks above
-- 2^32 (Alliance quests are 4294967373 = 2^32 + 77, Horde 8589934770 = 2^33 + 178) and the game's
-- bit.band gets those wrong, so every quest limited to one faction looked like it wasn't yours: the
-- dungeon guide lost Krol'dok, Dalaran, Ruins of Lordaeron, the Excavation Site, the Shaper's
-- Terrace and most classic dungeons, and showed only the quests open to everyone elsewhere.
local function HasBit(mask, bitIndex)
    return math.floor(mask / 2 ^ bitIndex) % 2 == 1
end
G.HasBit = HasBit
-- 1.26.2: Questie's own race/class test when it's there (it's the one the quest tracker and the
-- map use, and it knows WoW Forever's races); ours only as the fallback
local QP
local function QuestiePlayer()
    if QP == nil then
        local ok, m = pcall(function() return QuestieLoader:ImportModule("QuestiePlayer") end)
        QP = (ok and type(m) == "table" and m.HasRequiredRace and m.HasRequiredClass) and m or false
    end
    return QP or nil
end
local function ForMe(id)
    local qp = QuestiePlayer()
    if qp then
        local okR, r = pcall(qp.HasRequiredRace, NS.Q(id, "requiredRaces"))
        local okC, c = pcall(qp.HasRequiredClass, NS.Q(id, "requiredClasses"))
        if okR and okC then return (r and c) and true or false end
    end
    local races = NS.Q(id, "requiredRaces")
    if type(races) == "number" and races > 0 then
        local _, _, raceID = UnitRace("player")
        if raceID and not HasBit(races, raceID - 1) then return false end
    end
    local classes = NS.Q(id, "requiredClasses")
    if type(classes) == "number" and classes > 0 then
        local _, _, classID = UnitClass("player")
        if classID and not HasBit(classes, classID - 1) then return false end
    end
    return true
end
G.ForMe = ForMe

-- which dungeon each quest belongs to (built once, the first time the guide opens)
function G.BuildIndex()
    if index then return index, zindex end
    local B = NS.Bridge()
    if not B then return nil end
    index, zindex, names = {}, {}, {}
    for area, d in pairs(B.ZoneDB:GetDungeons() or {}) do
        names[area] = (type(d) == "table" and d[1]) or nil
    end
    for area, n in pairs(G.FOREVER_DUNGEONS) do names[area] = names[area] or n end
    for area, n in pairs(G.NAMES) do names[area] = n end
    for id in pairs(B.DB.QuestPointers or {}) do
        local zos = NS.Q(id, "zoneOrSort")
        local area = G.QUEST_DUNGEON[id] or DungeonOf(zos)
        if ForMe(id) then
            if area then
                index[area] = index[area] or {}
                table.insert(index[area], id)
            elseif type(zos) == "number" and zos > 0 then
                zindex[zos] = zindex[zos] or {}
                table.insert(zindex[zos], id)
            end
        end
    end
    return index, zindex
end
local function Idx(kind) G.BuildIndex(); if kind == "zone" then return zindex else return index end end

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
function G.Chains(area, kind)
    local idx = Idx(kind)
    local ids = idx and idx[area] or {}
    local chains, shownIn = {}, {}
    table.sort(ids, function(a, b) return (NS.Q(a, "questLevel") or 0) < (NS.Q(b, "questLevel") or 0) end)
    for _, id in ipairs(ids) do
        local c = G.Chain(id)
        chains[#chains + 1] = { root = id, steps = c }
    end
    -- drop a chain whose dungeon quest already appears inside a longer one
    table.sort(chains, function(a, b) if #a.steps ~= #b.steps then return #a.steps > #b.steps end return a.root < b.root end)
    local keep = {}
    for _, c in ipairs(chains) do
        if not shownIn[c.root] then
            keep[#keep + 1] = c
            for _, s in ipairs(c.steps) do shownIn[s] = true end
        end
    end
    table.sort(keep, function(a, b)
        local la, lb = NS.Q(a.root, "questLevel") or 0, NS.Q(b.root, "questLevel") or 0
        if la ~= lb then return la < lb end
        return a.root < b.root   -- 1.30.0: same level - always the same order, so rows don't jump
    end)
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

-- 1.24.0: where a quest's work is - the nearest of the monsters / objects it asks for that you
-- haven't finished yet
function G.ObjectiveSpot(id)
    local obj = NS.Q(id, "objectives")
    if type(obj) ~= "table" then return nil end
    local ok, live = pcall(C_QuestLog.GetQuestObjectives, id)
    live = ok and type(live) == "table" and live or {}
    local allDone = #live > 0
    for _, o in ipairs(live) do if not NS.safe(o.finished) then allDone = false end end
    if allDone then return nil end
    local best
    local function try(p) if p and (not best or (p.dist and (not best.dist or p.dist < best.dist))) then best = p end end
    for _, c in ipairs(type(obj[1]) == "table" and obj[1] or {}) do
        local npc = type(c) == "table" and c[1] or c
        if type(npc) == "number" then try(Nearest(NS.N(npc, "spawns"), NS.N(npc, "name"))) end
    end
    for _, c in ipairs(type(obj[2]) == "table" and obj[2] or {}) do
        local o = type(c) == "table" and c[1] or c
        if type(o) == "number" then try(Nearest(NS.O(o, "spawns"), NS.O(o, "name"))) end
    end
    return best
end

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
function G.StepLine(id, dungeonArea, kind)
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
        local inD = kind ~= "zone" and NS.Q(id, "zoneOrSort") == (G.DUNGEON_HOME[dungeonArea] or dungeonArea)
        local obj = Objectives(id)
        local spot = not inD and G.ObjectiveSpot(id) or nil
        return icon .. S.Color("blue", "Do ") .. nm .. (obj ~= "" and (S.Color("muted", ": ") .. obj) or "")
            .. (inD and S.Color("faint", " (in " .. ZoneName(dungeonArea) .. ")") or "")
            .. (spot and (S.Color("muted", " - ") .. Place(spot)) or ""), spot, st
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

-- 1.25.0: how far you are from a chain's next step (turn-in, the work, or the pick-up);
-- nil when it can't be told (another continent, an item starter, unknown spawns)
function G.ChainDist(ch)
    for _, id in ipairs(ch.steps) do
        local st = G.Status(id)
        if st ~= "done" then
            local p
            if st == "turnin" then p = G.Finisher(id)
            elseif st == "doing" then p = G.ObjectiveSpot(id) or G.Finisher(id)
            else p = G.Starter(id) end
            return p and p.dist, st
        end
    end
end

-- the next thing to do for this dungeon: a turn-in first, then a pick-up (nearest), then the dungeon
function G.Next(area, chains, kind)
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
            elseif st == "doing" then
                -- zones: the nearest unfinished quest's work; dungeons: the dungeon itself
                local p = kind == "zone" and G.ObjectiveSpot(id) or nil
                local cur = best.doing
                if not cur or (p and p.dist and (not cur.p or not cur.p.dist or p.dist < cur.p.dist)) then
                    best.doing = { id = id, st = st, p = p }
                end
            end
        end
    end
    local n = best.turnin or best.pickup or best.doing
    if n and n.st == "doing" and kind ~= "zone" then
        -- head for the dungeon's entrance
        local B = NS.Bridge()
        local ok, loc = pcall(B.ZoneDB.GetDungeonLocation, B.ZoneDB, G.DUNGEON_HOME[area] or area)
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
function G.List(all, kind)
    local idx = Idx(kind)
    local out, me = {}, UnitLevel("player") or 1
    for area, ids in pairs(idx or {}) do
        local lo, hi, open = nil, nil, 0
        for _, id in ipairs(ids) do
            local l = NS.Q(id, "questLevel") or 0
            local req = NS.Q(id, "requiredLevel") or 0
            if l < req then l = req end   -- 1.28.0: Rocknot's Ale says level 1 and put BRD at "1-60"
            if l > 0 then lo = math.min(lo or l, l); hi = math.max(hi or l, l) end
            if not Done(id) then open = open + 1 end
        end
        local near = kind == "zone" and ((lo or 0) <= me + 5 and (hi or 0) >= me - 5) or ((lo or 0) <= me + 10)
        if all or (open > 0 and near) then
            out[#out + 1] = { area = area, name = ZoneName(area), lo = lo or 0, hi = hi or 0, open = open, total = #ids }
        end
    end
    table.sort(out, function(a, b) if a.lo ~= b.lo then return a.lo < b.lo end return a.name < b.name end)
    return out
end

function G.Find(text, kind)
    text = (text or ""):lower()
    if text == "" then return nil end
    for _, d in ipairs(G.List(true, kind)) do
        if d.name:lower() == text then return d.area end
    end
    for _, d in ipairs(G.List(true, kind)) do
        if d.name:lower():find(text, 1, true) then return d.area end
    end
end

------------------------------------------------------------------------
-- The windows: one maker, used for the dungeon guide and the zone guide (1.24.0)
------------------------------------------------------------------------
local ROWH = 18
local guides = {}       -- kind -> guide
local active            -- the guide that last opened (only one is open at a time)

-- where you are, as a Questie area id (for the zone guide's default)
local function CurrentArea()
    local B = NS.Bridge()
    local map = C_Map and C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player")
    if not (B and map) then return nil end
    local ok, area = pcall(B.ZoneDB.GetAreaIdByUiMapId, B.ZoneDB, map)
    return ok and area or nil
end
G.CurrentArea = CurrentArea

local function NewGuide(cfg)
    local W = { kind = cfg.kind }
    local frame, rows, lastNext = nil, {}, nil
    local kind = cfg.kind
    function W.Rows() return rows end
    function W.Frame() return frame end
    local function Pick() return NS.db[cfg.pickKey] end
    -- 1.30.0: off unless you turn it on (it kept moving your arrow to each next step by itself)
    local function Auto() return NS.db[cfg.autoKey] == true end

    local function Build()
        frame = CreateFrame("Frame", cfg.frameName, UIParent, "BackdropTemplate")
        frame:SetSize(560, 460)
        frame:SetPoint("CENTER", cfg.x or 120, cfg.y or 40)
        frame:SetFrameStrata("MEDIUM")
        frame:SetMovable(true); frame:EnableMouse(true); frame:SetClampedToScreen(true)
        frame:RegisterForDrag("LeftButton")
        frame:SetScript("OnDragStart", frame.StartMoving)
        frame:SetScript("OnDragStop", frame.StopMovingOrSizing)
        S.Panel(frame)
        if UISpecialFrames then table.insert(UISpecialFrames, cfg.frameName) end

        frame.title = S.Text(frame, "title")
        frame.title:SetPoint("TOPLEFT", 12, -10)
        frame.title:SetText(cfg.title)
        local close = S.IconButton(frame, "x", "Close", function() frame:Hide() end)
        close:SetPoint("TOPRIGHT", -6, -6)

        frame.pick = S.Button(frame, cfg.chooseLabel, "secondary", 260, 24)
        frame.pick:SetPoint("TOPLEFT", 12, -32)
        frame.pick.menuBelow = true
        S.Menu(frame.pick, function()
            local items = {}
            if kind == "zone" then
                local here = CurrentArea()
                if here then items[#items + 1] = { "Where I am (" .. ZoneName(here) .. ")", function() W.Show(here) end } end
            end
            for _, d in ipairs(G.List(NS.db[cfg.allKey], kind)) do
                local label = ("%s  (%d-%d) · %d quest%s left"):format(d.name, d.lo, d.hi, d.open, d.open == 1 and "" or "s")
                items[#items + 1] = { label, function() W.Show(d.area) end }
            end
            if #items == 0 then items[1] = { cfg.noneLabel, nil, nil, disabled = true } end
            items[#items + 1] = { NS.db[cfg.allKey] and cfg.levelLabel or cfg.allLabel,
                function() NS.db[cfg.allKey] = not NS.db[cfg.allKey]; C_Timer.After(0, function() frame.pick:Click() end) end }
            return items
        end)
        frame.way = S.Button(frame, "Waypoint to next", "primary", 140, 24, function() W.WayNext(false) end)
        frame.way:SetPoint("LEFT", frame.pick, "RIGHT", 8, 0)
        frame.auto = S.Button(frame, "", "secondary", 110, 24, function()
            NS.db[cfg.autoKey] = not Auto(); W.Refresh()
        end)
        frame.auto:SetPoint("LEFT", frame.way, "RIGHT", 6, 0)
        S.Tip(frame.auto, "Auto waypoint", "Keep the waypoint on the next step as you go")

        frame.next = S.Text(frame, "body")
        frame.next:SetPoint("TOPLEFT", 12, -64); frame.next:SetPoint("RIGHT", -12, 0)
        frame.next:SetWordWrap(true)
        frame.counts = S.Text(frame, "small")
        frame.counts:SetPoint("TOPLEFT", 12, -98); frame.counts:SetPoint("RIGHT", -12, 0)

        local sf = CreateFrame("ScrollFrame", cfg.frameName .. "Scroll", frame, "UIPanelScrollFrameTemplate")
        sf:SetPoint("TOPLEFT", 10, -116); sf:SetPoint("BOTTOMRIGHT", -30, 10)
        frame.content = CreateFrame("Frame", nil, sf)
        frame.content:SetSize(510, 10)
        sf:SetScrollChild(frame.content)
        frame.scroll = sf

        frame:SetScript("OnShow", function() W.Refresh(true) end)
        frame:SetScript("OnHide", function()
            if active == W then
                active = nil
                if wayUID and TomTom and TomTom.RemoveWaypoint and Auto() then
                    pcall(TomTom.RemoveWaypoint, TomTom, wayUID); wayUID = nil
                end
                if NS.RestoreRouteWaypoint then NS.RestoreRouteWaypoint() end
                if NS.DrawMiniLine then pcall(NS.DrawMiniLine) end
            end
        end)
        local acc = 0
        frame:SetScript("OnUpdate", function(_, el)    -- distances change as you move
            acc = acc + el
            if acc > 2 then acc = 0; W.Refresh() end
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

    local TITLE = { turnin = "Turn in: ", pickup = "Pick up: ", doing = "", level = "Pick up: ", later = "Pick up: " }
    -- resort: put the zone guide back in closest-first order (opening it, a quest changing);
    -- the 2-second tick only updates what's shown
    function W.Refresh(resort)
        if not frame or not frame:IsShown() then return end
        local keepScroll = frame.scroll and frame.scroll:GetVerticalScroll() or 0
        frame.auto:SetText("Auto: " .. (Auto() and "on" or "off"))
        local B = NS.Bridge()
        if not B then frame.next:SetText(S.Color("muted", "Questie is still loading...")); return end
        local area = Pick()
        if not area then
            frame.pick:SetText(cfg.chooseLabel)
            frame.next:SetText(S.Color("muted", cfg.introText))
            frame.counts:SetText("")
            for _, r in ipairs(rows) do r:Hide() end
            return
        end
        frame.pick:SetText(ZoneName(area))
        local chains = G.Chains(area, kind)
        -- unfinished chains first, finished ones at the bottom
        local openC, doneC = {}, {}
        for _, ch in ipairs(chains) do
            local d = true
            for _, id in ipairs(ch.steps) do if G.Status(id) ~= "done" then d = false; break end end
            table.insert(d and doneC or openC, ch)
        end
        -- 1.25.0 zone guide: closest first (what you can do now before "later"/level-locked ones)
        if kind == "zone" and (resort or not W.order) then
            local rank = { turnin = 0, doing = 0, pickup = 0, level = 1, later = 1 }
            for _, ch in ipairs(openC) do
                local d, st = G.ChainDist(ch)
                ch.dist, ch.rank = d, rank[st] or 1
            end
            table.sort(openC, function(a, b)
                if a.rank ~= b.rank then return a.rank < b.rank end
                if a.dist and b.dist then if a.dist ~= b.dist then return a.dist < b.dist end
                elseif a.dist or b.dist then return a.dist ~= nil end
                local la, lb = NS.Q(a.root, "questLevel") or 0, NS.Q(b.root, "questLevel") or 0
                if la ~= lb then return la < lb end
                return a.root < b.root
            end)
            W.order = {}
            for i, ch in ipairs(openC) do W.order[ch.root] = i end
        elseif kind == "zone" then
            -- 1.30.0: keep the order you're looking at; distances still update in place
            for _, ch in ipairs(openC) do ch.dist = G.ChainDist(ch) end
            table.sort(openC, function(a, b)
                local oa, ob = W.order[a.root] or 1e9, W.order[b.root] or 1e9
                if oa ~= ob then return oa < ob end
                return a.root < b.root
            end)
        end
        for _, ch in ipairs(doneC) do openC[#openC + 1] = ch end
        chains = openC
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
        local c = { done = 0, turnin = 0, doing = 0, pickup = 0, level = 0, later = 0 }
        local counted = {}
        for _, ch in ipairs(chains) do
            local allDone = true
            for _, id in ipairs(ch.steps) do if G.Status(id) ~= "done" then allDone = false end end
            if not allDone then open = open + 1 end
            add(S.Color(allDone and "faint" or "text", (NS.Q(ch.root, "name") or "?") .. (allDone and "  - all done" or ""))
                .. ((not allDone and ch.dist) and S.Color("faint", ("  · %d yd"):format(ch.dist)) or ""), nil, nil, nil, 0)
            for _, id in ipairs(ch.steps) do
                local text, where, st = G.StepLine(id, area, kind)
                if not counted[id] then counted[id] = true; c[st] = (c[st] or 0) + 1 end
                add(text, where, id, (TITLE[st] or "") .. (NS.Q(id, "name") or ""), 14)
            end
        end
        if #chains == 0 then add(S.Color("muted", cfg.emptyText), nil, nil, nil, 0) end
        for i = n + 1, #rows do rows[i]:Hide() end
        frame.content:SetHeight(math.max(10, n * ROWH))
        -- 1.30.0: stay where you scrolled to
        if frame.scroll and keepScroll > 0 then
            local max = frame.scroll.GetVerticalScrollRange and frame.scroll:GetVerticalScrollRange() or keepScroll
            frame.scroll:SetVerticalScroll(math.min(keepScroll, max or keepScroll))
        end
        -- what's remaining here at a glance
        local total = 0
        for _, v in pairs(c) do total = total + v end
        frame.counts:SetText(total > 0 and (S.Color("green", c.done .. " done") .. S.Color("faint", "  ·  ")
            .. S.Color("green", c.turnin .. " to turn in") .. S.Color("faint", "  ·  ")
            .. S.Color("blue", c.doing .. " in progress") .. S.Color("faint", "  ·  ")
            .. S.Color("gold", c.pickup .. " to pick up") .. S.Color("faint", "  ·  ")
            .. S.Color("muted", (c.level + c.later) .. " later") .. S.Color("faint", ("   (%d of %d left)"):format(total - c.done, total))) or "")

        local nx = G.Next(area, chains, kind)
        W.next = nx
        if W.Owns() and NS.ClearRouteWaypoint then NS.ClearRouteWaypoint() end
        if not nx then
            frame.next:SetText(open == 0 and #chains > 0 and S.Color("green", "Every quest here is done.")
                or S.Color("muted", "Nothing to do here right now (check the levels below)."))
        else
            local nm = NS.Q(nx.id, "name") or "?"
            local verb = nx.st == "turnin" and S.Color("green", "Turn in ") or nx.st == "pickup" and S.Color("gold", "Pick up ")
                or S.Color("blue", "Go do ")
            local where = nx.p and (S.Color("muted", nx.st == "doing" and " - head to " or " at ") .. Place(nx.p)) or ""
            frame.next:SetText(S.Color("muted", "NEXT: ") .. verb .. S.Color("gold", nm) .. where)
            local key = nx.st .. ":" .. nx.id .. ":" .. (nx.p and nx.p.who or "")
            if Auto() and key ~= lastNext and nx.p then
                G.Way(nx.p, (nx.st == "turnin" and "Turn in: " or nx.st == "pickup" and "Pick up: " or cfg.doPrefix) .. nm, true)
            end
            lastNext = key
        end
    end

    -- steering the arrow: open, a place chosen, auto waypoint on
    function W.Owns()
        return active == W and frame and frame:IsShown() and Pick() and Auto() and true or false
    end

    function W.WayNext(silent)
        local nx = W.next
        if not nx or not nx.p then NS.Print("no next step with a location right now."); return end
        local nm = NS.Q(nx.id, "name") or "?"
        if not G.Way(nx.p, (nx.st == "turnin" and "Turn in: " or nx.st == "pickup" and "Pick up: " or cfg.doPrefix) .. nm, silent) then
            NS.Print("couldn't place a waypoint there.")
        end
    end

    function W.Show(area)
        if not NS.Bridge() then NS.Print("Questie is still loading - try again in a moment."); return end
        -- one guide at a time
        for k, other in pairs(guides) do
            if other ~= W then local f = other.Frame(); if f and f:IsShown() then f:Hide() end end
        end
        if not frame then Build() end
        if area then
            if area ~= NS.db[cfg.pickKey] and frame.scroll then frame.scroll:SetVerticalScroll(0) end
            NS.db[cfg.pickKey] = area; lastNext = nil
        end
        if not Pick() and cfg.defaultPick then NS.db[cfg.pickKey] = cfg.defaultPick() end
        active = W
        frame:Show()
        W.Refresh(true)
    end

    function W.Toggle()
        if frame and frame:IsShown() then frame:Hide() else W.Show() end
    end

    function W.Cmd(rest)
        rest = rest and rest:gsub("^%s+", ""):gsub("%s+$", "") or ""
        if rest == "" then W.Toggle(); return end
        if rest == "check" then G.Check(); return end
        if not NS.Bridge() then NS.Print("Questie is still loading - try again in a moment."); return end
        local area = (kind == "zone" and (rest == "here" or rest == "current")) and CurrentArea() or G.Find(rest, kind)
        if not area then NS.Print(("no %s called \"%s\" with quests for you."):format(kind, rest)); return end
        W.Show(area)
    end

    guides[kind] = W
    return W
end

-- 1.26.2: /tq dungeon check - why a quest in your log is or isn't in the dungeon guide
function G.Check()
    local B = NS.Bridge()
    if not B then NS.Print("Questie is still loading - try again in a moment."); return end
    index, zindex = nil, nil   -- rebuild, so the check sees what the guide would now
    local idx, zidx = G.BuildIndex()
    local _, raceName, raceID = UnitRace("player")
    local nd, nz = 0, 0
    for _ in pairs(idx or {}) do nd = nd + 1 end
    for _ in pairs(zidx or {}) do nz = nz + 1 end
    local qp = QuestiePlayer()
    NS.Print(("check: %s (race %s), %d dungeons and %d zones with quests for you, Questie race test %s"):format(
        tostring(raceName), tostring(raceID), nd, nz, qp and "used" or "not found"))
    local kd = idx and idx[16842]
    NS.Print("Krol'dok Stronghold: " .. (kd and (#kd .. " quests") or "none") ..
        " - Questie knows it as a dungeon: " .. tostring((B.ZoneDB:GetDungeons() or {})[16842] ~= nil))
    local n = C_QuestLog.GetNumQuestLogEntries and C_QuestLog.GetNumQuestLogEntries() or 0
    for i = 1, n do
        local info = C_QuestLog.GetInfo(i)
        if info and not info.isHeader and info.questID then
            local id = info.questID
            local zos = NS.Q(id, "zoneOrSort")
            local d = DungeonOf(zos)
            local where = d and (idx[d] and "guide: " .. ZoneName(d) or "dungeon " .. tostring(d) .. " not listed")
                or (type(zos) == "number" and zos > 0 and "zone guide: " .. ZoneName(zos)) or "neither"
            NS.Print(("  %d %s - zone %s, races %s, for you %s -> %s"):format(id, tostring(info.title), tostring(zos),
                tostring(NS.Q(id, "requiredRaces")), tostring(ForMe(id)), where))
        end
    end
end

local D = NewGuide({ kind = "dungeon", frameName = "TwizQuestDungeonFrame", title = "Dungeon quests",
    pickKey = "dungeonPick", allKey = "dungeonAll", autoKey = "dungeonAutoWay2",
    chooseLabel = "Choose a dungeon", noneLabel = "No dungeon quests for you right now",
    allLabel = "Show every dungeon", levelLabel = "Show only dungeons for my level",
    introText = "Choose a dungeon to see all of its quests: where they start, what leads up to them, and what to do next.",
    emptyText = "No quests for your race and class in this dungeon.", doPrefix = "Dungeon: " })
local Z = NewGuide({ kind = "zone", frameName = "TwizQuestZoneFrame", title = "Zone quests", x = 140, y = 20,
    pickKey = "zonePick", allKey = "zoneAll", autoKey = "zoneAutoWay2",
    chooseLabel = "Choose a zone", noneLabel = "No zone quests for you right now",
    allLabel = "Show every zone", levelLabel = "Show only zones for my level",
    introText = "Choose a zone to see all of its quests: where to get them, what's next, and what's left.",
    emptyText = "No quests for your race and class in this zone.", doPrefix = "Do: ",
    defaultPick = CurrentArea })

-- the dungeon guide keeps its old names (and the shared helpers stay on G)
G.Rows, G.Refresh, G.WayNext, G.Show, G.Toggle = D.Rows, D.Refresh, D.WayNext, D.Show, D.Toggle
setmetatable(G, { __index = function(_, k) if k == "next" then return D.next end end })
NS.ZoneGuide = setmetatable(Z, { __index = G })

-- the main route leaves the waypoint alone while a guide is open and steering it
function G.OwnsWaypoint() return (active and active.Owns()) and true or false end
-- where the minimap line should point while a guide steers (nil: follow the route)
function G.LineTarget()
    if not G.OwnsWaypoint() then return nil end
    local p = active.next and active.next.p
    if p and p.x and p.y then return p end
    return false   -- the guide owns it but has no spot on this map: no line
end

-- keep them current while open
local ev = CreateFrame("Frame")
for _, e in ipairs({ "QUEST_LOG_UPDATE", "QUEST_ACCEPTED", "QUEST_TURNED_IN", "QUEST_REMOVED", "PLAYER_LEVEL_UP", "ZONE_CHANGED_NEW_AREA" }) do
    pcall(ev.RegisterEvent, ev, e)
end
local queued
ev:SetScript("OnEvent", function()
    if not active or queued then return end
    queued = true
    C_Timer.After(0.5, function() queued = false; if active then active.Refresh(true) end end)
end)

-- /tq dungeon [name], /tq zone [name|here]
function NS.DungeonCmd(rest) D.Cmd(rest) end
function NS.ZoneCmd(rest) Z.Cmd(rest) end
