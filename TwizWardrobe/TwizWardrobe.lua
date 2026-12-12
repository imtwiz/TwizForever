-- TwizWardrobe: a gear set per druid form. Put on what you want for Bear Form and type
-- /ward save bear; the same for Cat Form (/ward save cat) and, if you want, caster form
-- (/ward save caster). From then on, shifting into a form puts its set on.
--
-- The game doesn't let anyone change armor in a fight: there, weapons (main hand, off hand,
-- ranged/relic) change at once and the rest goes on the moment the fight ends. Items are found in
-- your bags by their exact link first (so the right enchant wins), then by item ID. One slot is
-- changed at a time, a moment apart, so a bag slot freed by one swap is used by the next.
local ADDON, NS = ...
local db

local SLOTS = { 1, 2, 3, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18 }   -- no shirt (4), tabard (19)
local WEAPON = { [16] = true, [17] = true, [18] = true }
local SLOTNAME = { [1] = "head", [2] = "neck", [3] = "shoulders", [5] = "chest", [6] = "waist", [7] = "legs",
    [8] = "feet", [9] = "wrists", [10] = "hands", [11] = "ring 1", [12] = "ring 2", [13] = "trinket 1",
    [14] = "trinket 2", [15] = "back", [16] = "main hand", [17] = "off hand", [18] = "ranged" }
local NAMES = { bear = "Bear", cat = "Cat", caster = "Caster" }
NS.SLOTS = SLOTS

local function Print(m) DEFAULT_CHAT_FRAME:AddMessage("|cffa335eeTwizWardrobe|r: " .. tostring(m)) end
NS.Print = Print

local function ItemID(link) return link and tonumber(link:match("item:(%d+)")) end
-- the link without the player-level / spec parts that change as you level, for matching
-- (item ID, enchant, gems, random suffix: the first seven fields of the item string)
local function Core(link)
    local s = link and link:match("item:([%-%d:]+)")
    if not s then return nil end
    local parts, n = {}, 0
    for f in (s .. ":"):gmatch("([^:]*):") do
        n = n + 1
        if n > 7 then break end
        parts[n] = f == "" and "0" or f
    end
    return table.concat(parts, ":")
end
NS.Core = Core

------------------------------------------------------------------------
-- which form you're in
------------------------------------------------------------------------
local CAT_IDS, BEAR_IDS = { [1] = true }, { [5] = true, [8] = true }
local function FormKey()
    local id = GetShapeshiftFormID and GetShapeshiftFormID()
    if id then
        if CAT_IDS[id] then return "cat" end
        if BEAR_IDS[id] then return "bear" end
    end
    -- fallback: the active form's spell name
    local i = GetShapeshiftForm and GetShapeshiftForm() or 0
    if i and i > 0 then
        local spellID = select(4, GetShapeshiftFormInfo(i))
        local name = spellID and ((C_Spell and C_Spell.GetSpellName and C_Spell.GetSpellName(spellID)) or (GetSpellInfo and GetSpellInfo(spellID)))
        if name then
            if name:find("Cat") then return "cat" end
            if name:find("Bear") then return "bear" end
        end
        return nil   -- travel, aquatic, moonkin...: leave your gear alone
    end
    return "caster"
end
NS.FormKey = FormKey

------------------------------------------------------------------------
-- bags
------------------------------------------------------------------------
local NBAGS = NUM_BAG_SLOTS or 4
local function FindInBags(link, used)
    local id, core = ItemID(link), Core(link)
    local byID
    for bag = 0, NBAGS do
        for slot = 1, (C_Container.GetContainerNumSlots(bag) or 0) do
            local key = bag .. ":" .. slot
            if not used[key] then
                local info = C_Container.GetContainerItemInfo(bag, slot)
                if info and not info.isLocked and info.itemID == id then
                    if core and Core(info.hyperlink) == core then return bag, slot end
                    byID = byID or { bag, slot }
                end
            end
        end
    end
    if byID then return byID[1], byID[2] end
end

------------------------------------------------------------------------
-- wearing a set
------------------------------------------------------------------------
local queue, busy, pendingKey, missingTold = {}, false, nil, {}
local function Step()
    if #queue == 0 then busy = false; return end
    local job = table.remove(queue, 1)
    local invSlot, link = job.slot, job.link
    if GetInventoryItemID("player", invSlot) == ItemID(link)
        and (Core(GetInventoryItemLink("player", invSlot)) == Core(link) or not Core(link)) then
        return C_Timer.After(0, Step)
    end
    if InCombatLockdown() and not WEAPON[invSlot] then
        pendingKey = job.key   -- the rest waits for the end of the fight
        queue = {}
        busy = false
        return
    end
    local bag, slot = FindInBags(link, {})
    if not bag then
        local tag = job.key .. ":" .. invSlot
        if not missingTold[tag] then
            missingTold[tag] = true
            Print(("%s set: %s for your %s isn't in your bags."):format(NAMES[job.key], link, SLOTNAME[invSlot] or invSlot))
        end
        return C_Timer.After(0, Step)
    end
    ClearCursor()
    C_Container.PickupContainerItem(bag, slot)
    PickupInventoryItem(invSlot)
    if CursorHasItem and CursorHasItem() then ClearCursor() end
    C_Timer.After(0.15, Step)
end

function NS.Wear(key, quiet)
    if not db or not key then return end
    local set = db.sets[key]
    if not set then return end
    queue = {}
    for _, invSlot in ipairs(SLOTS) do
        local link = set[invSlot]
        if link then queue[#queue + 1] = { slot = invSlot, link = link, key = key } end
    end
    -- in a fight: weapons now, armor after
    if InCombatLockdown() then
        local w, rest = {}, false
        for _, j in ipairs(queue) do if WEAPON[j.slot] then w[#w + 1] = j else rest = true end end
        queue = w
        if rest then pendingKey = key end
    else
        pendingKey = nil
    end
    if not busy then busy = true; Step() end
    if not quiet and db.chat then Print("wearing your " .. NAMES[key] .. " set") end
end

function NS.Save(key)
    local set = {}
    local n = 0
    for _, invSlot in ipairs(SLOTS) do
        local link = GetInventoryItemLink("player", invSlot)
        if link then set[invSlot] = link; n = n + 1 end
    end
    db.sets[key] = set
    missingTold = {}
    Print(("%s set saved: %d items. It goes on whenever you shift into %s."):format(NAMES[key], n,
        key == "caster" and "caster form" or (NAMES[key] .. " Form")))
end

local lastKey
local function OnForm()
    if not db or db.on == false then return end
    local key = FormKey()
    if not key or key == lastKey then return end
    lastKey = key
    if db.sets[key] then NS.Wear(key, true) end
end
NS.OnForm = OnForm

------------------------------------------------------------------------
-- events
------------------------------------------------------------------------
local ev = CreateFrame("Frame")
ev:RegisterEvent("ADDON_LOADED")
ev:RegisterEvent("PLAYER_ENTERING_WORLD")
ev:RegisterEvent("UPDATE_SHAPESHIFT_FORM")
ev:RegisterEvent("PLAYER_REGEN_ENABLED")
ev:SetScript("OnEvent", function(_, event, a1)
    if event == "ADDON_LOADED" then
        if a1 ~= ADDON then return end
        TwizWardrobeCharDB = TwizWardrobeCharDB or {}
        db = TwizWardrobeCharDB
        db.sets = db.sets or {}
        if db.on == nil then db.on = true end
        NS.db = db
    elseif event == "PLAYER_ENTERING_WORLD" then
        lastKey = FormKey()
    elseif event == "UPDATE_SHAPESHIFT_FORM" then
        C_Timer.After(0.1, OnForm)
    elseif event == "PLAYER_REGEN_ENABLED" then
        if pendingKey and db.on ~= false then
            local k = pendingKey
            pendingKey = nil
            if FormKey() == k then NS.Wear(k, true) end
        end
    end
end)

------------------------------------------------------------------------
-- /ward
------------------------------------------------------------------------
local HELP = "/ward save bear|cat|caster - save what you have on | wear bear|cat|caster | list | clear bear|cat|caster | on | off | chat"
SLASH_TWIZWARDROBE1 = "/ward"
SLASH_TWIZWARDROBE2 = "/wardrobe"
SLASH_TWIZWARDROBE3 = "/twizwardrobe"
SlashCmdList["TWIZWARDROBE"] = function(msg)
    local cmd, rest = (msg or ""):lower():match("^%s*(%S*)%s*(.-)%s*$")
    if (cmd == "save" or cmd == "wear" or cmd == "clear") and not NAMES[rest] then
        Print("which set? bear, cat or caster - e.g. /ward " .. cmd .. " bear"); return
    end
    if cmd == "save" then
        NS.Save(rest)
    elseif cmd == "wear" then
        if not db.sets[rest] then Print("no " .. NAMES[rest] .. " set saved yet - /ward save " .. rest); return end
        NS.Wear(rest)
        if InCombatLockdown() then Print("in a fight: weapons now, the rest when it ends") end
    elseif cmd == "clear" then
        db.sets[rest] = nil; Print(NAMES[rest] .. " set cleared")
    elseif cmd == "on" or cmd == "off" then
        db.on = cmd == "on"; Print("switching sets with your form " .. cmd)
        if db.on then lastKey = nil; OnForm() end
    elseif cmd == "chat" then
        db.chat = not db.chat; Print("a chat line each time a set goes on " .. (db.chat and "on" or "off"))
    elseif cmd == "list" or cmd == "" then
        for _, k in ipairs({ "bear", "cat", "caster" }) do
            local set = db.sets[k]
            if set then
                local n = 0
                for _ in pairs(set) do n = n + 1 end
                Print(("%s: %d items"):format(NAMES[k], n))
                if cmd == "list" then
                    for _, invSlot in ipairs(SLOTS) do
                        if set[invSlot] then DEFAULT_CHAT_FRAME:AddMessage(("   %s: %s"):format(SLOTNAME[invSlot], set[invSlot])) end
                    end
                end
            else
                Print(NAMES[k] .. ": not saved")
            end
        end
        Print("switching with your form is " .. (db.on ~= false and "on" or "off") .. ". " .. HELP)
    else
        Print(HELP)
    end
end
TwizWardrobe = NS
