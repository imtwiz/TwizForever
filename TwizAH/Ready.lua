-- TwizAH 2.6.0: the leaving-town check. When you walk out of a town or inn (the game stops calling you
-- rested), TwizAH looks you over and warns - chat, a line on screen and a sound - about:
--   gear at or under 60% durability (or broken), hunters under 400 ammo, under 10 food, mana users under
--   10 drink, under 5 of a class reagent you carry, and fewer than 4 free bag slots.
-- Nothing to warn about = nothing said. /dw ready checks now; /dw ready off turns the warning off.
local ADDON, ns = ...

local SLOTS = { 1, 3, 5, 6, 7, 8, 9, 10, 16, 17, 18 }
local SLOTNAME = { [1] = "head", [3] = "shoulders", [5] = "chest", [6] = "waist", [7] = "legs", [8] = "feet",
    [9] = "wrists", [10] = "hands", [16] = "main hand", [17] = "off hand", [18] = "ranged" }
local CONSUMABLE, FOOD_DRINK, PROJECTILE = 0, 5, 6
local NBAGS = NUM_BAG_SLOTS or 4

local function Secret(v) return issecretvalue and issecretvalue(v) end

local function ItemClass(id)
    local f = (C_Item and C_Item.GetItemInfoInstant) or GetItemInfoInstant
    if not f then return end
    local _, _, _, _, _, classID, subID = f(id)
    return classID, subID
end

-- "Food", "Drink" or both, from the item's use spell
local function FoodKind(id)
    local f = (C_Item and C_Item.GetItemSpell) or GetItemSpell
    local spell = f and f(id)
    if type(spell) ~= "string" then return "food" end
    local s = spell:lower()
    if s:find("refresh") or (s:find("food") and s:find("drink")) then return "both" end
    if s:find("drink") then return "drink" end
    return "food"
end

local function UsesMana()
    local _, class = UnitClass("player")
    if class == "WARRIOR" or class == "ROGUE" then return false end
    return true
end

-- what you carry
local function Count()
    local c = { ammo = 0, food = 0, drink = 0, free = 0, reagents = {} }
    for bag = 0, NBAGS do
        local slots = C_Container.GetContainerNumSlots(bag) or 0
        local free = C_Container.GetContainerNumFreeSlots and C_Container.GetContainerNumFreeSlots(bag)
        if type(free) == "number" then c.free = c.free + free end
        for slot = 1, slots do
            local info = C_Container.GetContainerItemInfo(bag, slot)
            local id = info and info.itemID
            if id then
                local n = info.stackCount or 1
                local classID, subID = ItemClass(id)
                if classID == PROJECTILE then c.ammo = c.ammo + n
                elseif classID == CONSUMABLE and subID == FOOD_DRINK then
                    local k = FoodKind(id)
                    if k == "food" or k == "both" then c.food = c.food + n end
                    if k == "drink" or k == "both" then c.drink = c.drink + n end
                end
                if ns.CLASS_REAGENTS and ns.CLASS_REAGENTS[id] then
                    local r = c.reagents[id] or { n = 0, link = info.hyperlink }
                    r.n = r.n + n
                    c.reagents[id] = r
                end
            end
        end
    end
    return c
end
ns.ReadyCount = Count

-- returns the list of problems (empty = ready)
local function Problems()
    local S = ns.S
    local out = {}
    -- gear
    local worst, worstSlot
    for _, slot in ipairs(SLOTS) do
        local cur, max = GetInventoryItemDurability(slot)
        if cur and max and max > 0 and not Secret(cur) then
            local pct = math.floor(cur / max * 100 + 0.5)
            if not worst or pct < worst then worst, worstSlot = pct, slot end
        end
    end
    if worst and worst <= (S.readyDur or 60) then
        out[#out + 1] = worst == 0 and ("your " .. SLOTNAME[worstSlot] .. " is broken - repair")
            or ("gear worn down (" .. SLOTNAME[worstSlot] .. " at " .. worst .. "%) - repair")
    end
    local c = Count()
    -- ammo: hunters with a bow or gun
    local _, class = UnitClass("player")
    if class == "HUNTER" and GetInventoryItemID("player", 18) and c.ammo < (S.readyAmmo or 400) then
        out[#out + 1] = ("ammo low: %d"):format(c.ammo)
    end
    if c.food < (S.readyFood or 10) then out[#out + 1] = ("food low: %d"):format(c.food) end
    if UsesMana() and c.drink < (S.readyDrink or 10) then out[#out + 1] = ("drink low: %d"):format(c.drink) end
    -- class reagents you carry (and ones you've carried before and run out of)
    local seen = ns.db and ns.db.readySeen
    if ns.db and not seen then ns.db.readySeen = {}; seen = ns.db.readySeen end
    for id, r in pairs(c.reagents) do if seen then seen[id] = r.link or true end end
    for id, link in pairs(seen or {}) do
        local have = c.reagents[id] and c.reagents[id].n or 0
        if have < (S.readyReagent or 5) then
            out[#out + 1] = ("%s low: %d"):format(type(link) == "string" and link or (ns.ItemName and ns.ItemName(id)) or "an item", have)
        end
    end
    if c.free < (S.readyBags or 4) then out[#out + 1] = ("bags almost full: %d free"):format(c.free) end
    return out
end
ns.ReadyProblems = Problems

-- warn; returns true if there was something to warn about
function ns.ReadyCheck(byHand)
    if not ns.S then return false end
    local list = Problems()
    if #list == 0 then return false end
    ns.Print("|cffff9933before you go:|r " .. table.concat(list, ", "))
    if not byHand then
        if RaidNotice_AddMessage and RaidWarningFrame and ChatTypeInfo then
            pcall(RaidNotice_AddMessage, RaidWarningFrame, "Before you go: " .. list[1] .. (#list > 1 and (" (+" .. (#list - 1) .. " more)") or ""), ChatTypeInfo["RAID_WARNING"])
        end
        if PlaySound and SOUNDKIT then pcall(PlaySound, SOUNDKIT.RAID_WARNING or 8959, "Master") end
    end
    return true
end

local wasResting
local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_ENTERING_WORLD")
ev:RegisterEvent("PLAYER_UPDATE_RESTING")
ev:SetScript("OnEvent", function(_, event)
    local resting = IsResting and IsResting()
    if Secret(resting) then return end
    if event == "PLAYER_UPDATE_RESTING" and wasResting and not resting and ns.S and ns.S.readyCheck ~= false then
        -- a moment later, once you're really out (and not just stepping in and out of the inn door)
        C_Timer.After(2, function()
            if IsResting and not IsResting() then ns.ReadyCheck(false) end
        end)
    end
    wasResting = resting and true or false
end)
