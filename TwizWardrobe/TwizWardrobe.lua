-- TwizWardrobe: a gear set per druid form. Put on what you want for Bear Form and type
-- /tw save bear; the same for Cat Form (/tw save cat) and, if you want, caster form
-- (/tw save caster). From then on, shifting into a form puts its set on.
--
-- 1.4.0: a Mounted set (/tw save mount). It holds your boots, gloves and trinkets (/tw save mount all for
-- every slot), goes on when you mount and comes off when you dismount: your form's set, or what you were
-- wearing before. Dismounted in a fight, your gear comes back the moment the fight ends.
--
-- 1.3.0: Fishing and Gathering sets (/tw save fish, /tw save gather). Fishing goes on when you cast
-- Fishing (if the pole wasn't on yet, cast again), Gathering when your mouse is over a herb, an ore vein or
-- a skinnable corpse, or you start gathering. When you stop - a minute after your last cast for fishing,
-- 20 seconds after your last gather - your form's set goes back on, or what you were wearing before.
--
-- 1.2.0: two more sets. Heal (/tw save heal) goes on in Tree of Life, and in caster form when heal mode is
-- on (/tw heal) or you have no Caster set. Travel (/tw save travel) goes on in Travel Form, Aquatic Form and
-- flight forms.
--
-- 1.1.0: every item in a set is marked red in your bags (Bagnon or the game's own bags) and its
-- tooltip says which set it's in, so you don't sell it. /tw mark turns that off.
--
-- The game doesn't let an addon change gear in a fight (weapons included, on this client): the set
-- goes on the moment the fight ends. Items are found in
-- your bags by their exact link first (so the right enchant wins), then by item ID. One slot is
-- changed at a time, a moment apart, so a bag slot freed by one swap is used by the next.
local ADDON, NS = ...
local db

local SLOTS = { 1, 2, 3, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18 }   -- no shirt (4), tabard (19)
local WEAPON = { [16] = true, [17] = true, [18] = true }
local SLOTNAME = { [1] = "head", [2] = "neck", [3] = "shoulders", [5] = "chest", [6] = "waist", [7] = "legs",
    [8] = "feet", [9] = "wrists", [10] = "hands", [11] = "ring 1", [12] = "ring 2", [13] = "trinket 1",
    [14] = "trinket 2", [15] = "back", [16] = "main hand", [17] = "off hand", [18] = "ranged" }
local NAMES = { bear = "Bear", cat = "Cat", caster = "Caster", heal = "Heal", travel = "Travel", fish = "Fishing", gather = "Gathering", mount = "Mounted" }
local KEYS = { "bear", "cat", "caster", "heal", "travel", "fish", "gather", "mount" }
local WHERE = { bear = "Bear Form", cat = "Cat Form", caster = "caster form",
    heal = "Tree of Life, or caster form with heal mode on (/tw heal)", travel = "Travel, Aquatic or flight form",
    fish = "when you cast Fishing, and comes off a minute after your last cast",
    gather = "when your mouse is over a herb, ore vein or skinnable corpse, and comes off 20 seconds after your last gather",
    mount = "when you mount, and comes off when you dismount" }
local MOUNT_SLOTS = { 8, 10, 13, 14 }   -- boots, gloves, trinkets: where riding gear goes
local ACTIVITY = { fish = true, gather = true, mount = true }
local ALIAS = { fishing = "fish", gathering = "gather", herb = "gather", mining = "gather", skinning = "gather",
    mounted = "mount", riding = "mount", ride = "mount" }
NS.KEYS = KEYS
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
local TRAVEL_IDS, TREE_IDS = { [3] = true, [4] = true, [27] = true, [29] = true }, { [2] = true }
-- the form you're in: cat, bear, travel, tree, caster (nil for the rest, e.g. moonkin)
local function Form()
    local id = GetShapeshiftFormID and GetShapeshiftFormID()
    if id then
        if CAT_IDS[id] then return "cat" end
        if BEAR_IDS[id] then return "bear" end
        if TRAVEL_IDS[id] then return "travel" end
        if TREE_IDS[id] then return "tree" end
    end
    -- fallback: the active form's spell name
    local i = GetShapeshiftForm and GetShapeshiftForm() or 0
    if i and i > 0 then
        local spellID = select(4, GetShapeshiftFormInfo(i))
        local name = spellID and ((C_Spell and C_Spell.GetSpellName and C_Spell.GetSpellName(spellID)) or (GetSpellInfo and GetSpellInfo(spellID)))
        if name then
            if name:find("Cat") then return "cat" end
            if name:find("Bear") then return "bear" end
            if name:find("Travel") or name:find("Aquatic") or name:find("Flight") then return "travel" end
            if name:find("Tree") then return "tree" end
        end
        return nil   -- moonkin and the rest: leave your gear alone
    end
    return "caster"
end
NS.Form = Form
-- the set that belongs to the form you're in
local function FormKey()
    local f = Form()
    if f == "tree" then return "heal" end
    if f == "caster" and db and db.sets.heal and (db.healMode or not db.sets.caster) then return "heal" end
    return f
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
local lastWorn   -- { set =, untilT = }: gear still on its way, for a snapshot taken mid-change
local PAIR = { [11] = 12, [12] = 11, [13] = 14, [14] = 13 }
local function Step()
    if #queue == 0 then busy = false; return end
    local job = table.remove(queue, 1)
    local invSlot, link = job.slot, job.link
    if GetInventoryItemID("player", invSlot) == ItemID(link)
        and (Core(GetInventoryItemLink("player", invSlot)) == Core(link) or not Core(link)) then
        return C_Timer.After(0, Step)
    end
    if InCombatLockdown() then
        pendingKey = job.key   -- the rest waits for the end of the fight
        if job.back then pendingKey = "back"; NS.back = job.back end
        queue = {}
        busy = false
        return
    end
    local bag, slot = FindInBags(link, {})
    local other = PAIR[invSlot]
    if not bag and other and Core(GetInventoryItemLink("player", other)) == Core(link) then
        -- it's on, in the other ring / trinket slot: trade places
        ClearCursor()
        PickupInventoryItem(other)
        PickupInventoryItem(invSlot)
        if CursorHasItem and CursorHasItem() then ClearCursor() end
        return C_Timer.After(0.15, Step)
    end
    if not bag then
        local tag = job.key .. ":" .. invSlot
        if not missingTold[tag] then
            missingTold[tag] = true
            Print(("%s set: %s for your %s isn't in your bags."):format(NAMES[job.key] or "Your own", link, SLOTNAME[invSlot] or invSlot))
        end
        return C_Timer.After(0, Step)
    end
    ClearCursor()
    C_Container.PickupContainerItem(bag, slot)
    PickupInventoryItem(invSlot)
    if CursorHasItem and CursorHasItem() then ClearCursor() end
    C_Timer.After(0.15, Step)
end

-- back: what you had on before fishing, gathering or riding, when this puts it back on
function NS.Wear(key, quiet, set, back)
    if not db or not key then return end
    set = set or db.sets[key]
    if not set then return end
    local old = queue
    queue = {}
    for _, invSlot in ipairs(SLOTS) do
        local link = set[invSlot]
        if link then queue[#queue + 1] = { slot = invSlot, link = link, key = key, set = set, back = back } end
    end
    -- gear still on its way back (riding gear coming off) isn't dropped when another set cuts in
    for _, job in ipairs(old) do
        if job.back and not set[job.slot] then queue[#queue + 1] = job end
    end
    -- 1.1.1: in a fight nothing changes, weapons included (the game blocked the weapon swap: "TwizWardrobe was
    -- blocked from calling PickupInventoryItem()" in your error log) - the whole set goes on the moment it ends
    if InCombatLockdown() then
        queue = {}
        pendingKey = key
        if key == "before" then NS.back = set end
        return
    else
        pendingKey = nil
    end
    if not ACTIVITY[key] then lastWorn = { set = set, untilT = GetTime() + 4 } end
    if not busy then busy = true; Step() end
    if not quiet and db.chat then Print("wearing your " .. (NAMES[key] or key) .. " set") end
end

function NS.Save(key, all)
    local set = {}
    local n = 0
    for _, invSlot in ipairs(key == "mount" and not all and MOUNT_SLOTS or SLOTS) do
        local link = GetInventoryItemLink("player", invSlot)
        if link then set[invSlot] = link; n = n + 1 end
    end
    db.sets[key] = set
    missingTold = {}
    NS.Changed()
    Print(("%s set saved: %d items. It goes on %s."):format(NAMES[key], n, ACTIVITY[key] and WHERE[key] or "in " .. WHERE[key]))
    if key == "mount" then
        if not all then Print("that's your boots, gloves and trinkets. /tw save mount all saves every slot") end
        Print("now put your normal gear back on")
    end
    if key == "heal" and db.sets.caster and not db.healMode then
        Print("you also have a Caster set: /tw heal switches caster form to the Heal set")
    end
end

local lastKey
local activity   -- { key =, untilT =, before = { [slot] = link } } while fishing / gathering
local function OnForm()
    if not db then return end
    if activity and activity.key == "mount" then NS.CheckMount(); if activity then return end end
    if db.on == false then return end
    -- your gear from before goes back on when the fight ends, with the set of the form you're in by then
    if pendingKey == "back" and InCombatLockdown() then return end
    local key = FormKey()
    if not key or key == lastKey then return end
    lastKey = key
    if activity then
        if key == "caster" or key == "heal" then return end   -- still fishing/gathering in caster form
        local before = activity.before
        activity = nil
        if not db.sets[key] then NS.Wear("before", true, before); return end
    end
    if db.sets[key] then NS.Wear(key, true) end
end
NS.OnForm = OnForm

------------------------------------------------------------------------
-- 1.3.0: fishing and gathering
------------------------------------------------------------------------
local KEEP = { fish = 60, gather = 20, mount = math.huge }
-- what belongs in a slot: gear still on its way there counts, not what it's replacing
local function Before(invSlot)
    if pendingKey == "back" and NS.back and NS.back[invSlot] ~= nil then return NS.back[invSlot] end
    if lastWorn and GetTime() < lastWorn.untilT and lastWorn.set[invSlot] then return lastWorn.set[invSlot] end
    return GetInventoryItemLink("player", invSlot) or false
end
local function Snapshot(set)
    local before = {}
    for invSlot in pairs(set) do before[invSlot] = Before(invSlot) end
    return before
end
local function Mounted()
    return (IsMounted and IsMounted() and not (UnitOnTaxi and UnitOnTaxi("player"))) and true or false
end
local function StartActivity(key)
    if not db or db.on == false or not db.sets[key] then return end
    if key ~= "mount" and Mounted() then return end   -- riding past a herb: the riding gear stays on
    local now = GetTime()
    if activity and activity.key == key then
        activity.untilT = now + KEEP[key]
        if pendingKey == nil and not InCombatLockdown() and not busy then NS.Wear(key, true) end   -- a slot that didn't make it
        return
    end
    local f = Form()
    if f ~= "caster" and f ~= "tree" then return end   -- shapeshifted: you can't fish or gather like that anyway
    local before = activity and activity.before or Snapshot(db.sets[key])
    for invSlot in pairs(db.sets[key]) do if before[invSlot] == nil then before[invSlot] = Before(invSlot) end end
    for _, job in ipairs(queue) do
        if job.back and before[job.slot] == nil then before[job.slot] = job.link end
    end
    activity = { key = key, untilT = now + KEEP[key], before = before }
    if key == "mount" then db.mountBefore = before end   -- saved, so a /reload while riding doesn't lose it
    NS.Wear(key, true)
    if db.chat then Print("wearing your " .. NAMES[key] .. " set") end
end
NS.StartActivity = StartActivity
NS.Activity = function() return activity end

-- your form's set, plus what you had on before in the slots that set doesn't cover
local function BackSet(before, formSet)
    local set, has = {}, {}
    for invSlot, link in pairs(formSet or {}) do set[invSlot] = link; has[Core(link) or link] = true end
    for invSlot, link in pairs(before) do
        -- an empty slot (false) stays as it is; weapons aren't mixed (a two-hander and an off hand)
        if link and not set[invSlot] and not (formSet and (WEAPON[invSlot] or has[Core(link) or link])) then set[invSlot] = link end
    end
    return set
end
local function EndActivity()
    if not activity then return end
    local before = activity.before
    activity = nil
    if InCombatLockdown() then pendingKey = "back"; NS.back = before; return end
    db.mountBefore = nil
    lastKey = FormKey()
    local formSet = db.on ~= false and lastKey and db.sets[lastKey] or nil
    NS.Wear(formSet and lastKey or "before", true, BackSet(before, formSet), before)
    if db.chat then Print("done - your gear is back") end
end
NS.EndActivity = EndActivity

-- 1.4.0: mounted or not
local function CheckMount()
    if not db then return end
    local riding = activity and activity.key == "mount"
    if Mounted() then
        if not riding then StartActivity("mount") end
    elseif riding then
        EndActivity()
    end
end
NS.CheckMount = CheckMount

local SPELLS = { ["Fishing"] = "fish", ["Herb Gathering"] = "gather", ["Herbalism"] = "gather", ["Mining"] = "gather",
    ["Skinning"] = "gather" }
local function Secret(v) return issecretvalue and issecretvalue(v) end
local function SpellKey(spellID)
    if not spellID or Secret(spellID) then return end
    local name = (C_Spell and C_Spell.GetSpellName and C_Spell.GetSpellName(spellID)) or (GetSpellInfo and GetSpellInfo(spellID))
    if type(name) ~= "string" or Secret(name) then return end
    return SPELLS[name]
end
NS.SpellKey = SpellKey

-- a herb, ore vein or skinnable corpse under the mouse
local NODE_WORDS = { "Herbalism", "Mining", "Skinnable", "Requires Herbalism", "Requires Mining", "Requires Skinning" }
local function TooltipNode(tip)
    if not db or not db.sets.gather or InCombatLockdown() then return end
    if tip.GetItem then local _, link = tip:GetItem(); if link then return end end
    local name = tip:GetName() or "GameTooltip"
    for i = 2, math.min(tip:NumLines() or 0, 6) do
        local fs = _G[name .. "TextLeft" .. i]
        local t = fs and fs:GetText()
        if type(t) == "string" and not Secret(t) then
            for _, w in ipairs(NODE_WORDS) do
                if t:find(w, 1, true) then StartActivity("gather"); return end
            end
        end
    end
end
NS.TooltipNode = TooltipNode

------------------------------------------------------------------------
-- 1.1.0: set items marked red in your bags (Bagnon and the game's own bags),
-- and named in their tooltip - so you don't sell them
------------------------------------------------------------------------
-- [itemID] = { "Bear", "Cat" } - rebuilt when a set is saved or cleared
local setItems
function NS.SetItems()
    if setItems then return setItems end
    setItems = {}
    for _, k in ipairs(KEYS) do
        for _, link in pairs(db and db.sets[k] or {}) do
            local id = ItemID(link)
            if id then
                setItems[id] = setItems[id] or {}
                local t = setItems[id]
                if t[#t] ~= NAMES[k] then t[#t + 1] = NAMES[k] end
            end
        end
    end
    return setItems
end
local function Changed() setItems = nil; NS.RefreshMarks() end
NS.Changed = Changed

local marks = setmetatable({}, { __mode = "k" })   -- [button] = { border, tint }
local function Mark(button, itemID)
    if not button then return end
    local on = db and db.mark ~= false and itemID and NS.SetItems()[itemID] ~= nil
    local m = marks[button]
    if not on then
        if m then m[1]:Hide(); m[2]:Hide() end
        return
    end
    if not m then
        -- a red border on the slot and a red wash over the icon
        local border = button:CreateTexture(nil, "OVERLAY", nil, 6)
        border:SetTexture("Interface\\Buttons\\UI-ActionButton-Border")
        border:SetBlendMode("ADD")
        border:SetVertexColor(1, 0.1, 0.1, 1)
        local w = button:GetWidth() or 37
        if type(w) ~= "number" or w <= 0 then w = 37 end
        border:SetSize(w * 1.75, w * 1.75)
        border:SetPoint("CENTER", button, "CENTER", 0, 0)
        local tint = button:CreateTexture(nil, "OVERLAY", nil, 5)
        tint:SetColorTexture(1, 0, 0, 0.28)
        tint:SetAllPoints(button)
        m = { border, tint }
        marks[button] = m
    end
    m[1]:Show(); m[2]:Show()
end
NS.MarkOf = function(button) return marks[button] end
NS.Mark = Mark

-- the game's own bag windows
local function MarkDefaultBags()
    for i = 1, 13 do
        local f = _G["ContainerFrame" .. i]
        if f and f:IsShown() then
            local bag = f.GetBagID and f:GetBagID() or f:GetID()
            if f.EnumerateValidItems then
                for _, btn in f:EnumerateValidItems() do
                    local info = C_Container.GetContainerItemInfo(btn.GetBagID and btn:GetBagID() or bag, btn:GetID())
                    Mark(btn, info and info.itemID)
                end
            else
                for j = 1, 36 do
                    local btn = _G["ContainerFrame" .. i .. "Item" .. j]
                    if btn then
                        local info = C_Container.GetContainerItemInfo(bag, btn:GetID())
                        Mark(btn, info and info.itemID)
                    end
                end
            end
        end
    end
    local c = _G.ContainerFrameCombinedBags
    if c and c:IsShown() and c.EnumerateValidItems then
        for _, btn in c:EnumerateValidItems() do
            local info = btn.GetBagID and C_Container.GetContainerItemInfo(btn:GetBagID(), btn:GetID())
            Mark(btn, info and info.itemID)
        end
    end
end

-- Bagnon (BagBrother's item buttons): marked every time a button redraws its border
local bagnonButtons = setmetatable({}, { __mode = "k" })
local function HookBagnon()
    local BB = _G.BagBrother
    local Item = BB and BB.Item
    if not Item or NS.bagnonHooked or type(Item.UpdateBorder) ~= "function" then return end
    NS.bagnonHooked = true
    hooksecurefunc(Item, "UpdateBorder", function(self)
        bagnonButtons[self] = true
        Mark(self, self.info and self.info.itemID)
    end)
end

function NS.RefreshMarks()
    pcall(MarkDefaultBags)
    for btn in pairs(bagnonButtons) do
        pcall(Mark, btn, btn.info and btn.info.itemID)
    end
end

-- tooltip: "TwizWardrobe: Bear, Cat set"
local function TooltipLine(tip, itemID)
    if not (db and db.mark ~= false and itemID) then return end
    local sets = NS.SetItems()[itemID]
    if sets then tip:AddLine("TwizWardrobe: " .. table.concat(sets, ", ") .. " set - keep it", 1, 0.25, 0.25) end
end
local function HookTooltip()
    if TooltipDataProcessor and Enum and Enum.TooltipDataType and Enum.TooltipDataType.Item then
        TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item, function(tip, data)
            if tip and data then pcall(TooltipLine, tip, data.id) end
        end)
    elseif GameTooltip and GameTooltip.HookScript then
        GameTooltip:HookScript("OnTooltipSetItem", function(tip)
            local _, link = tip:GetItem()
            pcall(TooltipLine, tip, ItemID(link))
        end)
    end
end

------------------------------------------------------------------------
-- events
------------------------------------------------------------------------
local ev = CreateFrame("Frame")
ev:RegisterEvent("ADDON_LOADED")
ev:RegisterEvent("PLAYER_ENTERING_WORLD")
ev:RegisterEvent("UPDATE_SHAPESHIFT_FORM")
ev:RegisterEvent("PLAYER_REGEN_ENABLED")
ev:RegisterEvent("PLAYER_LOGIN")
ev:RegisterEvent("BAG_UPDATE_DELAYED")
for _, e in ipairs({ "UNIT_SPELLCAST_SENT", "UNIT_SPELLCAST_START", "UNIT_SPELLCAST_CHANNEL_START",
    "UNIT_SPELLCAST_FAILED", "UNIT_SPELLCAST_SUCCEEDED", "PLAYER_MOUNT_DISPLAY_CHANGED" }) do
    -- your casts only: other people's never reach the handler
    if not (e:find("^UNIT_SPELLCAST") and ev.RegisterUnitEvent and pcall(ev.RegisterUnitEvent, ev, e, "player")) then pcall(ev.RegisterEvent, ev, e) end
end
ev:SetScript("OnEvent", function(_, event, a1, a2, a3, a4)
    if event == "ADDON_LOADED" then
        if a1 ~= ADDON then return end
        TwizWardrobeCharDB = TwizWardrobeCharDB or {}
        db = TwizWardrobeCharDB
        db.sets = db.sets or {}
        if db.on == nil then db.on = true end
        NS.db = db
    elseif event == "PLAYER_LOGIN" then
        pcall(HookBagnon)
        pcall(HookTooltip)
        for i = 1, 13 do
            local f = _G["ContainerFrame" .. i]
            if f and f.HookScript then f:HookScript("OnShow", function() C_Timer.After(0, NS.RefreshMarks) end) end
        end
        if _G.ContainerFrameCombinedBags then
            _G.ContainerFrameCombinedBags:HookScript("OnShow", function() C_Timer.After(0, NS.RefreshMarks) end)
        end
        if GameTooltip and GameTooltip.HookScript then
            GameTooltip:HookScript("OnShow", function(tip) pcall(TooltipNode, tip) end)
        end
        -- you logged out or reloaded while riding: what you had on before is still known
        if db.mountBefore then activity = { key = "mount", untilT = math.huge, before = db.mountBefore } end
        C_Timer.NewTicker(2, function()
            CheckMount()
            if activity and GetTime() > activity.untilT then
                local ch = UnitChannelInfo and UnitChannelInfo("player")
                local ca = UnitCastingInfo and UnitCastingInfo("player")
                if (ch and not Secret(ch)) or (ca and not Secret(ca)) then activity.untilT = GetTime() + 5; return end
                EndActivity()
            end
        end)
    elseif event == "BAG_UPDATE_DELAYED" then
        pcall(HookBagnon)   -- in case Bagnon loaded after us
        NS.RefreshMarks()
    elseif event == "PLAYER_ENTERING_WORLD" then
        lastKey = FormKey()
    elseif event == "PLAYER_MOUNT_DISPLAY_CHANGED" then
        C_Timer.After(0.1, CheckMount)
    elseif event:find("^UNIT_SPELLCAST") then
        if a1 ~= "player" then return end
        -- SENT: unit, target, castGUID, spellID; the rest: unit, castGUID, spellID
        local key = SpellKey(event == "UNIT_SPELLCAST_SENT" and a4 or a3)
        if key then StartActivity(key) end
    elseif event == "UPDATE_SHAPESHIFT_FORM" then
        C_Timer.After(0.1, OnForm)
    elseif event == "PLAYER_REGEN_ENABLED" then
        if pendingKey and (db.on ~= false or pendingKey == "back") then
            local k = pendingKey
            pendingKey = nil
            if activity then NS.Wear(activity.key, true)
            elseif k == "back" or k == "before" then lastKey = nil; activity = { key = "x", untilT = 0, before = NS.back or {} }; EndActivity()
            elseif FormKey() == k then NS.Wear(k, true) end
        end
    end
end)

------------------------------------------------------------------------
-- /tw
------------------------------------------------------------------------
local HELP = "/tw save bear|cat|caster|heal|travel|fish|gather|mount - save what you have on | wear <set> | list | clear <set> | heal (caster form wears Heal) | fish / gather (put on or take off now) | on | off | mark | chat"
SLASH_TWIZWARDROBE1 = "/tw"
SLASH_TWIZWARDROBE2 = "/wardrobe"
SLASH_TWIZWARDROBE3 = "/twizwardrobe"
SlashCmdList["TWIZWARDROBE"] = function(msg)
    local cmd, rest = (msg or ""):lower():match("^%s*(%S*)%s*(.-)%s*$")
    local one = rest:match("^(%S+)%s+all$")   -- /tw save mount all
    local all = one ~= nil
    rest = one or rest
    rest = ALIAS[rest] or rest
    if cmd == "fish" or cmd == "gather" then
        if not db.sets[cmd] then Print("no " .. NAMES[cmd] .. " set saved yet - /tw save " .. cmd); return end
        if activity and activity.key == cmd then EndActivity() else StartActivity(cmd) end
        return
    end
    if (cmd == "save" or cmd == "wear" or cmd == "clear") and not NAMES[rest] then
        Print("which set? bear, cat, caster, heal, travel, fish, gather or mount - e.g. /tw " .. cmd .. " bear"); return
    end
    if cmd == "save" then
        NS.Save(rest, all)
    elseif cmd == "wear" then
        if not db.sets[rest] then Print("no " .. NAMES[rest] .. " set saved yet - /tw save " .. rest); return end
        NS.Wear(rest)
        if InCombatLockdown() then Print("in a fight: the set goes on the moment it ends") end
    elseif cmd == "clear" then
        db.sets[rest] = nil; Changed(); Print(NAMES[rest] .. " set cleared")
    elseif cmd == "on" or cmd == "off" then
        db.on = cmd == "on"; Print("switching sets with your form " .. cmd)
        if db.on then lastKey = nil; OnForm() end
    elseif cmd == "heal" then
        db.healMode = not db.healMode
        Print("heal mode " .. (db.healMode and "on: caster form wears your Heal set" or "off: caster form wears your Caster set"))
        if not db.sets.heal then Print("no Heal set saved yet - /tw save heal") end
        if db.on ~= false then lastKey = nil; OnForm() end
    elseif cmd == "mark" then
        db.mark = db.mark == false
        Changed()
        Print("set items marked red in your bags " .. (db.mark and "on" or "off"))
    elseif cmd == "chat" then
        db.chat = not db.chat; Print("a chat line each time a set goes on " .. (db.chat and "on" or "off"))
    elseif cmd == "list" or cmd == "" then
        for _, k in ipairs(KEYS) do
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
        Print("switching with your form is " .. (db.on ~= false and "on" or "off") .. ", heal mode " .. (db.healMode and "on" or "off") .. ". " .. HELP)
    else
        Print(HELP)
    end
end
TwizWardrobe = NS
