-- TwizOhShit: the "oh shit" key. One press fires everything you have for an emergency:
--   your best healthstone, your best healing potion (they have separate cooldowns, so both go),
--   then your class's defensive cooldowns - Barkskin, Evasion, Shield Wall, Ice Barrier, Divine Shield...
-- Anything on cooldown or missing is simply skipped by the game, so the one key always does what it can.
--
-- The game only lets items and spells fire from a key press, so this is a key (and a button you can
-- click), not something that drinks by itself. Bind it in Key Bindings > AddOns > TwizOhShit.
-- Between fights it looks at your bags and spellbook and rebuilds itself: new potions, a better
-- healthstone or a newly learned defensive get picked up automatically.
local ADDON, NS = ...
local db
local DEFAULTS = { shown = true, locked = false, mana = false, extra = {}, x = nil, y = nil, size = 40 }

local function Print(m) DEFAULT_CHAT_FRAME:AddMessage("|cffff4040TwizOhShit|r: " .. tostring(m)) end
NS.Print = Print

-- defensives per class, best first; "@player" ones are cast on you whatever you're targeting
local DEFENSIVES = {
    DRUID   = { "Barkskin", "Survival Instincts", "Frenzied Regeneration" },
    WARRIOR = { "Last Stand", "Shield Wall", "Enraged Regeneration" },
    ROGUE   = { "Evasion", "Cloak of Shadows" },
    HUNTER  = { "Deterrence" },
    MAGE    = { "Ice Barrier", "Mana Shield", "Ice Block" },
    PRIEST  = { "Desperate Prayer", "@Power Word: Shield" },
    PALADIN = { "Divine Shield", "Divine Protection", "@Lay on Hands" },
    SHAMAN  = { "Shamanistic Rage" },
    WARLOCK = { "Death Coil" },
}
NS.DEFENSIVES = DEFENSIVES

------------------------------------------------------------------------
-- what's in your bags
------------------------------------------------------------------------
local function Secret(v) return issecretvalue and issecretvalue(v) end
local function ItemInfo(id)
    local f = (C_Item and C_Item.GetItemInfo) or GetItemInfo
    if not f then return end
    local name, _, _, ilvl, minLevel = f(id)
    return name, ilvl or 0, minLevel or 0
end

local KINDS = {
    stone = function(n) return n:find("Healthstone") end,
    heal  = function(n) return (n:find("Healing Potion") or n:find("Healing Draught") or n:find("Rejuvenation Potion")
        or n:find("Healing Elixir")) and not n:find("Mana") end,
    mana  = function(n) return n:find("Mana Potion") or n:find("Mana Draught") end,
}

-- best of each kind you can use: highest required level you meet, then item level
local function BestItems()
    local best, missing = {}, false
    local myLevel = UnitLevel("player") or 60
    for bag = 0, (NUM_BAG_SLOTS or 4) do
        for slot = 1, (C_Container.GetContainerNumSlots(bag) or 0) do
            local info = C_Container.GetContainerItemInfo(bag, slot)
            local id = info and info.itemID
            if id then
                local name, ilvl, minLevel = ItemInfo(id)
                if not name then missing = true
                elseif type(name) == "string" and not Secret(name) and minLevel <= myLevel then
                    for kind, test in pairs(KINDS) do
                        if test(name) then
                            local b = best[kind]
                            if not b or minLevel > b.min or (minLevel == b.min and ilvl > b.ilvl) then
                                best[kind] = { id = id, name = name, min = minLevel, ilvl = ilvl }
                            end
                        end
                    end
                end
            end
        end
    end
    return best, missing
end
NS.BestItems = BestItems

local function Known(name)
    local id
    if C_Spell and C_Spell.GetSpellInfo then
        local info = C_Spell.GetSpellInfo(name)
        id = type(info) == "table" and info.spellID or nil
    elseif GetSpellInfo then
        id = select(7, GetSpellInfo(name))
    end
    if not id then return false end
    if IsPlayerSpell and IsPlayerSpell(id) then return true end
    if IsSpellKnown and IsSpellKnown(id) then return true end
    if C_SpellBook and C_SpellBook.IsSpellKnown and C_SpellBook.IsSpellKnown(id) then return true end
    return false
end
NS.Known = Known

------------------------------------------------------------------------
-- the key
------------------------------------------------------------------------
local btn = CreateFrame("Button", "TwizOhShitButton", UIParent, "SecureActionButtonTemplate")
btn:RegisterForClicks("AnyUp")
btn:SetAttribute("useOnKeyDown", false)
btn:SetAttribute("type", "macro")
btn:SetSize(40, 40)
btn:SetPoint("CENTER", UIParent, "CENTER", 0, -180)
btn:SetMovable(true)
btn:RegisterForDrag("LeftButton")
btn:SetClampedToScreen(true)
btn.icon = btn:CreateTexture(nil, "ARTWORK")
btn.icon:SetAllPoints()
btn.icon:SetTexture("Interface\\Icons\\INV_Potion_54")
btn.border = btn:CreateTexture(nil, "OVERLAY")
btn.border:SetPoint("TOPLEFT", -2, 2); btn.border:SetPoint("BOTTOMRIGHT", 2, -2)
btn.border:SetColorTexture(1, 0.15, 0.15, 0.6)
btn.border:SetDrawLayer("BACKGROUND")
btn.count = btn:CreateFontString(nil, "OVERLAY", "NumberFontNormal")
btn.count:SetPoint("BOTTOMRIGHT", -2, 2)
btn.label = btn:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
btn.label:SetPoint("TOP", btn, "BOTTOM", 0, -2)
btn.label:SetText("|cffff4040OH SHIT|r")
NS.button = btn

local pending = false
local lines = {}

local function Build()
    if not db then return end
    if InCombatLockdown() then pending = true; return end
    pending = false
    local best, missing = BestItems()
    local out, icon, count = { "#showtooltip" }, nil, 0
    lines = {}
    local function add(line, what)
        local text = table.concat(out, "\n") .. "\n" .. line
        if #text > 250 then return false end   -- the game cuts addon macros at 255
        out[#out + 1] = line
        lines[#lines + 1] = what
        return true
    end
    for _, kind in ipairs({ "stone", "heal", db.mana and "mana" or nil }) do
        local b = best[kind]
        if b then
            add("/use item:" .. b.id, b.name)
            icon = icon or (C_Item and C_Item.GetItemIconByID and C_Item.GetItemIconByID(b.id)) or (GetItemIcon and GetItemIcon(b.id))
            if kind ~= "mana" then count = count + (C_Item and C_Item.GetItemCount and C_Item.GetItemCount(b.id) or GetItemCount(b.id) or 0) end
        end
    end
    local _, class = UnitClass("player")
    local spells = {}
    for _, s in ipairs(DEFENSIVES[class] or {}) do spells[#spells + 1] = s end
    for _, s in ipairs(db.extra or {}) do spells[#spells + 1] = s end
    for _, s in ipairs(spells) do
        local self = s:sub(1, 1) == "@"
        local name = self and s:sub(2) or s
        if name:match("^item:%d+$") then
            add("/use " .. name, name)
        elseif Known(name) then
            if add("/cast " .. (self and "[@player] " or "") .. name, name) and not icon then
                local info = C_Spell and C_Spell.GetSpellInfo and C_Spell.GetSpellInfo(name)
                icon = type(info) == "table" and info.iconID or nil
            end
        end
    end
    -- the red "not ready yet" lines from whatever was on cooldown
    add("/run UIErrorsFrame:Clear()", nil)
    btn:SetAttribute("macrotext", table.concat(out, "\n"))
    btn.icon:SetTexture(icon or "Interface\\Icons\\INV_Potion_54")
    btn.icon:SetDesaturated(#lines <= 1)
    btn.count:SetText(count > 0 and count or "")
    NS.macro = table.concat(out, "\n")
    if missing then C_Timer.After(2, function() if not InCombatLockdown() then Build() end end) end
end
NS.Build = Build

local function Place()
    btn:SetSize(db.size or 40, db.size or 40)
    if db.x and db.y then btn:ClearAllPoints(); btn:SetPoint("CENTER", UIParent, "BOTTOMLEFT", db.x, db.y) end
    btn:SetShown(db.shown ~= false)
end

btn:SetScript("OnDragStart", function(self)
    if db.locked or InCombatLockdown() or not IsShiftKeyDown() then return end
    self:StartMoving()
end)
btn:SetScript("OnDragStop", function(self)
    self:StopMovingOrSizing()
    db.x, db.y = self:GetCenter()
end)
btn:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_TOP")
    GameTooltip:SetText("Oh shit!")
    if #lines <= 1 then GameTooltip:AddLine("Nothing to use yet - no healthstone, healing potion or defensive found.", 1, 0.5, 0.5, true) end
    for _, w in ipairs(lines) do if w then GameTooltip:AddLine("- " .. w, 1, 1, 1) end end
    GameTooltip:AddLine("Click or use your key. Shift-drag to move.", 0.6, 0.6, 0.6, true)
    GameTooltip:Show()
end)
btn:SetScript("OnLeave", function() GameTooltip:Hide() end)

------------------------------------------------------------------------
-- events
------------------------------------------------------------------------
local ev = CreateFrame("Frame")
for _, e in ipairs({ "ADDON_LOADED", "PLAYER_LOGIN", "BAG_UPDATE_DELAYED", "SPELLS_CHANGED", "PLAYER_REGEN_ENABLED",
    "PLAYER_LEVEL_UP", "GET_ITEM_INFO_RECEIVED" }) do pcall(ev.RegisterEvent, ev, e) end
local soon = false
local function Soon()
    if soon then return end
    soon = true
    C_Timer.After(0.5, function() soon = false; Build() end)
end
ev:SetScript("OnEvent", function(_, event, a1)
    if event == "ADDON_LOADED" then
        if a1 ~= ADDON then return end
        TwizOhShitDB = TwizOhShitDB or {}
        db = TwizOhShitDB
        for k, v in pairs(DEFAULTS) do if db[k] == nil then db[k] = type(v) == "table" and {} or v end end
        NS.db = db
    elseif event == "PLAYER_LOGIN" then
        Place(); Build()
    elseif event == "PLAYER_REGEN_ENABLED" then
        if pending then Build() end
    else
        Soon()
    end
end)

------------------------------------------------------------------------
-- /os
------------------------------------------------------------------------
_G["BINDING_HEADER_TWIZOHSHIT"] = "TwizOhShit"
_G["BINDING_NAME_CLICK TwizOhShitButton:LeftButton"] = "Oh shit! (healthstone, potion, defensives)"

local HELP = "/os show | hide | lock | size <20-80> | mana (add your best mana potion) | add <spell or item:ID> | remove <spell> | list"
SLASH_TWIZOHSHIT1 = "/os"
SLASH_TWIZOHSHIT2 = "/ohshit"
SlashCmdList["TWIZOHSHIT"] = function(msg)
    local cmd, rest = (msg or ""):match("^%s*(%S*)%s*(.-)%s*$")
    cmd = cmd:lower()
    if InCombatLockdown() and cmd ~= "list" and cmd ~= "" then Print("not in a fight - try again after"); return end
    if cmd == "show" or cmd == "hide" then
        db.shown = cmd == "show"; Place()
        Print("button " .. (db.shown and "shown (shift-drag to move)" or "hidden - your key still works"))
    elseif cmd == "lock" then
        db.locked = not db.locked; Print("button " .. (db.locked and "locked" or "unlocked: shift-drag to move"))
    elseif cmd == "size" then
        local n = tonumber(rest)
        if n then db.size = math.max(20, math.min(80, math.floor(n))); Place() end
        Print("button size " .. db.size)
    elseif cmd == "mana" then
        db.mana = not db.mana; Build()
        Print("best mana potion " .. (db.mana and "added" or "left out"))
    elseif cmd == "add" and rest ~= "" then
        table.insert(db.extra, rest); Build()
        Print(rest .. " added" .. ((rest:match("^item:") or Known(rest:gsub("^@", ""))) and "" or " (you don't know it yet - it goes on when you do)"))
    elseif cmd == "remove" and rest ~= "" then
        for i = #db.extra, 1, -1 do if db.extra[i]:lower() == rest:lower() then table.remove(db.extra, i) end end
        Build(); Print(rest .. " removed")
    elseif cmd == "list" then
        if #lines <= 1 then Print("nothing to use yet - no healthstone, healing potion or defensive found") end
        for _, w in ipairs(lines) do if w then Print("- " .. w) end end
    else
        Print("one press: " .. (#lines > 1 and table.concat((function() local t = {} for _, w in ipairs(lines) do if w then t[#t + 1] = w end end return t end)(), ", ") or "nothing yet"))
        Print("bind it: Key Bindings > AddOns > TwizOhShit. " .. HELP)
    end
end
TwizOhShit = NS
