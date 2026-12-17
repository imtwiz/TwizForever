-- TwizAH 2.10.0-2.13.0: Upgrades tab (2.11.0: by-slot layout; 2.13.0: pick the spec and a coming level) - cheap gear upgrades for your spec, from the Cheap Upgrades addon.
--
-- Cheap Upgrades (by KanIkkeKodeUI, All Rights Reserved) does all the scoring - stat weights for your
-- spec, Pawn, weapon pairs. TwizAH only shows the list it already worked out (CheapUpgrades.results)
-- inside the TwizAH window; nothing of Cheap Upgrades is copied or changed. Cheap Upgrades reads
-- TwizAH's full AH scan by itself, so one scan feeds both.
-- If Cheap Upgrades is installed but turned off, the tab has a button to turn it on and reload.
local ADDON, ns = ...

local CU_NAME = "CheapUpgrades"

local function CU() return _G.CheapUpgrades end

local function Installed()
    local get = (C_AddOns and C_AddOns.GetAddOnInfo) or GetAddOnInfo
    if not get then return false end
    local ok, name = pcall(get, CU_NAME)
    return ok and name ~= nil
end

local function Loaded()
    local f = (C_AddOns and C_AddOns.IsAddOnLoaded) or IsAddOnLoaded
    return (f and f(CU_NAME)) and CU() ~= nil
end

local SLOT = {
    INVTYPE_HEAD = "Head", INVTYPE_NECK = "Neck", INVTYPE_SHOULDER = "Shoulder", INVTYPE_CLOAK = "Back",
    INVTYPE_CHEST = "Chest", INVTYPE_ROBE = "Chest", INVTYPE_WRIST = "Wrist", INVTYPE_HAND = "Hands",
    INVTYPE_WAIST = "Waist", INVTYPE_LEGS = "Legs", INVTYPE_FEET = "Feet", INVTYPE_FINGER = "Ring",
    INVTYPE_TRINKET = "Trinket", INVTYPE_WEAPON = "One-hand", INVTYPE_2HWEAPON = "Two-hand",
    INVTYPE_WEAPONMAINHAND = "Main hand", INVTYPE_WEAPONOFFHAND = "Off hand", INVTYPE_HOLDABLE = "Off hand",
    INVTYPE_SHIELD = "Shield", INVTYPE_RANGED = "Ranged", INVTYPE_RANGEDRIGHT = "Ranged", INVTYPE_THROWN = "Thrown",
    INVTYPE_RELIC = "Relic",
}

-- Cheap Upgrades' results, one row each (a weapon pair is one row)
local function Rows()
    local cu = CU()
    local out = {}
    if not cu then return out end
    local results = (cu.altMode and cu.view and cu.view.results) or cu.results or {}
    for i, r in ipairs(results) do
        if type(r) == "table" then
            local row = { idx = i, pct = r.pct, gain = r.gain, price = r.price or r.cost }
            if r.pair and r.main then
                row.link, row.name, row.icon = r.main.link, r.main.name, r.main.icon
                row.other = r.off and (r.off.name or r.off.link)
                row.slot = "Weapons"
                row.reqLevel = r.main.reqLevel
                row.pair = r
            else
                row.link, row.name, row.icon = r.link, r.name, r.icon
                row.slot = SLOT[r.equipLoc or ""] or r.slot and tostring(r.slot) or ""
                row.reqLevel = r.reqLevel
            end
            out[#out + 1] = row
        end
    end
    return out
end
ns.UpgradeRows = Rows

------------------------------------------------------------------------
-- 2.11.0: by slot - a character-sheet layout (TwizAH's own design): every gear slot shows what you
-- wear and its best upgrade; click a slot to list every upgrade for it on the right.
------------------------------------------------------------------------
local LEFT_SLOTS  = { { 1, "Head" }, { 2, "Neck" }, { 3, "Shoulder" }, { 15, "Back" }, { 5, "Chest" }, { 9, "Wrist" } }
local RIGHT_SLOTS = { { 10, "Hands" }, { 6, "Waist" }, { 7, "Legs" }, { 8, "Feet" }, { 11, "Ring" }, { 12, "Ring" },
                      { 13, "Trinket" }, { 14, "Trinket" } }
local WEAPON_SLOTS = { { 16, "Main hand" }, { 17, "Off hand" }, { 18, "Ranged" } }
local EQUIP_SLOT = {
    INVTYPE_HEAD = 1, INVTYPE_NECK = 2, INVTYPE_SHOULDER = 3, INVTYPE_CLOAK = 15, INVTYPE_CHEST = 5, INVTYPE_ROBE = 5,
    INVTYPE_WRIST = 9, INVTYPE_HAND = 10, INVTYPE_WAIST = 6, INVTYPE_LEGS = 7, INVTYPE_FEET = 8, INVTYPE_FINGER = 11,
    INVTYPE_TRINKET = 13, INVTYPE_WEAPON = 16, INVTYPE_2HWEAPON = 16, INVTYPE_WEAPONMAINHAND = 16,
    INVTYPE_WEAPONOFFHAND = 17, INVTYPE_HOLDABLE = 17, INVTYPE_SHIELD = 17, INVTYPE_RANGED = 18, INVTYPE_RANGEDRIGHT = 18,
    INVTYPE_THROWN = 18, INVTYPE_RELIC = 18,
}
local PAIRED = { [11] = 12, [13] = 14 }

-- upgrades per inventory slot, best first (Cheap Upgrades' order)
function ns.UpgradesBySlot()
    local cu = CU()
    local by = {}
    if not cu then return by end
    local results = (cu.altMode and cu.view and cu.view.results) or cu.results or {}
    for _, r in ipairs(results) do
        if type(r) == "table" then
            local slot
            if r.pair then slot = 16
            elseif type(r.slot) == "number" and r.slot >= 1 and r.slot <= 19 then slot = r.slot
            else slot = EQUIP_SLOT[r.equipLoc or ""] end
            if slot then
                local row = { pct = r.pct, price = r.price or r.cost, raw = r }
                if r.pair and r.main then
                    row.link, row.name, row.icon, row.reqLevel = r.main.link, r.main.name, r.main.icon, r.main.reqLevel
                    row.other = r.off and (r.off.name or r.off.link)
                else
                    row.link, row.name, row.icon, row.reqLevel = r.link, r.name, r.icon, r.reqLevel
                end
                if not row.icon and row.link then local ok, _, _, _, _, ic = pcall(C_Item.GetItemInfoInstant, row.link); if ok then row.icon = ic end end
                by[slot] = by[slot] or {}
                table.insert(by[slot], row)
                -- rings and trinkets fit either slot: show them on both
                if PAIRED[slot] and not (type(r.slot) == "number") then
                    by[PAIRED[slot]] = by[PAIRED[slot]] or {}
                    table.insert(by[PAIRED[slot]], row)
                end
            end
        end
    end
    return by
end

local view = "SLOTS"   -- or "LIST"
local picked = nil     -- inventory slot shown on the right
local panel

local function Money(c) return c and ns.Money(c) or "" end

local function SlotTile(parent, info)
    local slotID, label = info[1], info[2]
    local t = CreateFrame("Button", nil, parent, "BackdropTemplate")
    ns.Skin.Card(t)
    t:SetHeight(34)
    t.slotID, t.label = slotID, label
    t.cur = t:CreateTexture(nil, "ARTWORK"); t.cur:SetSize(26, 26); t.cur:SetPoint("LEFT", 4, 0)
    t.arrow = ns.Skin.Text(t, "faint"); t.arrow:SetPoint("LEFT", t.cur, "RIGHT", 3, 0); t.arrow:SetText(">")
    t.up = t:CreateTexture(nil, "ARTWORK"); t.up:SetSize(26, 26); t.up:SetPoint("LEFT", t.arrow, "RIGHT", 3, 0)
    t.curQ = ns.Skin.QualityBorder(t, t.cur, 2)   -- 2.14.0: rarity borders
    t.upQ = ns.Skin.QualityBorder(t, t.up, 2)
    t.top = ns.Skin.Text(t, "small"); t.top:SetPoint("TOPLEFT", t.up, "TOPRIGHT", 6, 1); t.top:SetPoint("RIGHT", -4, 0)
    t.bottom = ns.Skin.Text(t, "faint"); t.bottom:SetPoint("BOTTOMLEFT", t.up, "BOTTOMRIGHT", 6, -1); t.bottom:SetPoint("RIGHT", -4, 0)
    t.hl = t:CreateTexture(nil, "BACKGROUND", nil, 1); t.hl:SetAllPoints(); t.hl:SetColorTexture(0.94, 0.77, 0.36, 0.12); t.hl:Hide()
    t:SetScript("OnClick", function(self)
        if picked == self.slotID and self.best then ns.OpenUpgrade(self.best, self.slotID); return end
        picked = self.slotID; ns.UI.Refresh()
    end)
    -- 2.16.0: hover shows the details inside TwizAH (right panel), not a pop-up
    t:SetScript("OnEnter", function(self)
        local best = self.best
        if best and best.link then
            ns.UpgradePreview(best, ("Best for your %s: |cff8fe08f+%d%%|r for %s%s"):format(self.label:lower(),
                math.floor((best.pct or 0) + 0.5), Money(best.price), (self.count or 0) > 1 and ("  |cff7c838d(%d options)|r"):format(self.count) or ""), self.slotID)
        else
            local link = GetInventoryItemLink("player", self.slotID)
            ns.UpgradePreview(link and { link = link } or nil, "No cheaper upgrade on the AH for this slot right now.", self.slotID)
        end
    end)
    t:SetScript("OnLeave", function() ns.UpgradePreview(nil) end)
    return t
end

local function FillTile(t, list)
    t.cur:SetTexture(GetInventoryItemTexture("player", t.slotID) or 136526)
    t.cur:SetDesaturated(false)
    t.curQ:SetQuality(GetInventoryItemQuality and GetInventoryItemQuality("player", t.slotID) or ns.Skin.QualityOf(GetInventoryItemLink("player", t.slotID)))
    local best = list and list[1]
    t.best, t.count = best, list and #list or 0
    if best then
        t.up:SetTexture(best.icon or 134400); t.up:Show(); t.arrow:Show()
        t.upQ:SetQuality(ns.Skin.QualityOf(best.link))
        t.top:SetText(("|cff8fe08f+%d%%|r  %s"):format(math.floor((best.pct or 0) + 0.5), Money(best.price)))
        local more = t.count > 1 and (" |cff7c838d(+%d)|r"):format(t.count - 1) or ""
        t.bottom:SetText((best.name or "") .. more)
    else
        t.up:Hide(); t.arrow:Hide(); t.upQ:SetQuality(nil)
        t.top:SetText("|cff9aa1ab" .. t.label .. "|r")
        t.bottom:SetText("no upgrade")
    end
    t.hl:SetShown(picked == t.slotID)
end

local function DetailLine(parent)
    local l = CreateFrame("Button", nil, parent)
    l:SetHeight(22)
    l.icon = l:CreateTexture(nil, "ARTWORK"); l.icon:SetSize(18, 18); l.icon:SetPoint("LEFT", 2, 0)
    l.q = ns.Skin.QualityBorder(l, l.icon)
    l.name = ns.Skin.Text(l, "small"); l.name:SetPoint("LEFT", l.icon, "RIGHT", 6, 0); l.name:SetPoint("RIGHT", -150, 0)
    l.pct = ns.Skin.Text(l, "small"); l.pct:SetPoint("RIGHT", -100, 0); l.pct:SetJustifyH("RIGHT")
    l.price = ns.Skin.Text(l, "small"); l.price:SetPoint("RIGHT", -28, 0); l.price:SetJustifyH("RIGHT")
    l.lvl = ns.Skin.Text(l, "faint"); l.lvl:SetPoint("RIGHT", -2, 0); l.lvl:SetJustifyH("RIGHT")
    l.hl = l:CreateTexture(nil, "HIGHLIGHT"); l.hl:SetAllPoints(); l.hl:SetColorTexture(1, 1, 1, 0.06)
    -- 2.16.0: hover previews in the panel; click opens the item page inside TwizAH
    l:SetScript("OnEnter", function(self)
        if not self.data then return end
        ns.UpgradePreview(self.data, ("|cff8fe08f+%d%%|r for %s%s"):format(math.floor((self.data.pct or 0) + 0.5), Money(self.data.price),
            self.data.other and ("  |cff9aa1abpair with " .. self.data.other .. "|r") or ""), picked)
    end)
    l:SetScript("OnLeave", function() ns.UpgradePreview(nil) end)
    l:SetScript("OnClick", function(self) if self.data then ns.OpenUpgrade(self.data, picked) end end)
    return l
end

local BuildPreview   -- defined below
local DETAIL_LINES = 11
local STRIP = 30   -- 2.13.0: spec + level pickers above the slots

-- Cheap Upgrades' specs for your class: { {key, name}, ... }, and the one in use
local function SpecList()
    local cu = CU()
    if not (cu and cu.Scoring and cu.Scoring.SPECS and cu.GetClass) then return {}, nil end
    local ok, class = pcall(cu.GetClass, cu)
    local list = ok and cu.Scoring.SPECS[class] or {}
    local ok2, cur = pcall(cu.GetSpec, cu)
    return list, ok2 and type(cur) == "table" and cur.key or nil
end
ns.UpgradeSpecs = SpecList

function ns.SetUpgradeSpec(key)
    local cu = CU()
    if cu and cu.SetSpec then pcall(cu.SetSpec, cu, key) end
    picked = nil
    ns.UI.Refresh()
end

-- gear for a coming level: 0 = your level, up to +10 (never past 60, never below your level)
function ns.SetUpgradeLevel(ahead)
    local cu = CU()
    if not (cu and cu.SetLevelAhead) then return end
    pcall(cu.SetLevelAhead, cu, math.max(0, ahead))
    picked = nil
    ns.UI.Refresh()
end
local function LevelInfo()
    local cu = CU()
    local me = UnitLevel("player") or 1
    if not cu then return me, 0, 0 end
    local ok, max = pcall(cu.MaxLevelAhead, cu)
    return me, cu.levelAhead or 0, ok and max or 0
end

local function BuildStrip(p)
    local st = CreateFrame("Frame", nil, p)
    st:SetPoint("TOPLEFT"); st:SetPoint("TOPRIGHT"); st:SetHeight(STRIP - 6)
    st.label = ns.Skin.Text(st, "muted"); st.label:SetPoint("LEFT", 2, 0); st.label:SetText("Best upgrades for")
    st.specs = {}
    for i = 1, 4 do
        local b = ns.Skin.Button(st, "", nil, 86, 22, function(self) if self.key then ns.SetUpgradeSpec(self.key) end end)
        if i == 1 then b:SetPoint("LEFT", st.label, "RIGHT", 8, 0) else b:SetPoint("LEFT", st.specs[i - 1], "RIGHT", 4, 0) end
        b:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_TOP")
            GameTooltip:SetText("Show upgrades for " .. (self.name or "this spec"))
            GameTooltip:AddLine("Cheap Upgrades scores every item with this spec's stat weights.", 0.7, 0.7, 0.7, true)
            GameTooltip:Show()
        end)
        b:SetScript("OnLeave", GameTooltip_Hide)
        st.specs[i] = b
    end
    st.plus = ns.Skin.Button(st, "+", nil, 24, 22, function() local _, a = LevelInfo(); ns.SetUpgradeLevel(a + 1) end)
    st.plus:SetPoint("RIGHT", -2, 0)
    st.level = ns.Skin.Text(st, "small"); st.level:SetPoint("RIGHT", st.plus, "LEFT", -6, 0)
    st.minus = ns.Skin.Button(st, "-", nil, 24, 22, function() local _, a = LevelInfo(); ns.SetUpgradeLevel(a - 1) end)
    st.minus:SetPoint("RIGHT", st.level, "LEFT", -6, 0)
    for _, b in ipairs({ st.plus, st.minus }) do
        b:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_TOP")
            GameTooltip:SetText("Gear for a coming level")
            GameTooltip:AddLine("See what would be a better upgrade at a higher level: up to 10 levels ahead (never past 60). It can't go below your level.", 0.7, 0.7, 0.7, true)
            GameTooltip:AddLine("Cheap Upgrades goes back to your level when the AH closes or you level up.", 0.7, 0.7, 0.7, true)
            GameTooltip:Show()
        end)
        b:SetScript("OnLeave", GameTooltip_Hide)
    end
    return st
end

local function FillStrip(st)
    local list, cur = SpecList()
    for i, b in ipairs(st.specs) do
        local s = list[i]
        if s then
            b.key, b.name = s.key, s.name
            b:SetText(s.name or s.key)
            b.selected = (s.key == cur)
            if ns.Skin.Paint then ns.Skin.Paint(b) end
            b:Show()
        else
            b.key = nil; b:Hide()
        end
    end
    local me, ahead, max = LevelInfo()
    st.level:SetText(ahead > 0 and ("Gear for level |cfff0c45c%d|r (+%d)"):format(me + ahead, ahead) or ("Gear for level %d (now)"):format(me))
    st.minus:SetEnabled(ahead > 0)
    st.plus:SetEnabled(ahead < max)
end

local function BuildPanel(parent)
    panel = CreateFrame("Frame", nil, parent)
    panel:SetPoint("TOPLEFT", parent.listTop or parent, "TOPLEFT", 0, 0)
    panel:SetPoint("BOTTOMRIGHT", parent, "BOTTOMRIGHT", -12, 46)
    panel.strip = BuildStrip(panel)
    panel.tiles = {}
    local W = 196
    local function column(slots, x)
        for i, info in ipairs(slots) do
            local t = SlotTile(panel, info)
            t:SetWidth(W)
            t:SetPoint("TOPLEFT", x, -STRIP - (i - 1) * 36)
            panel.tiles[#panel.tiles + 1] = t
        end
    end
    column(LEFT_SLOTS, 0)
    column(RIGHT_SLOTS, W + 6)
    for i, info in ipairs(WEAPON_SLOTS) do
        local t = SlotTile(panel, info)
        t:SetWidth(math.floor((W * 2 + 6 - 12) / 3))
        t:SetPoint("TOPLEFT", (i - 1) * (math.floor((W * 2 + 6 - 12) / 3) + 6), -STRIP - 8 * 36 - 6)
        panel.tiles[#panel.tiles + 1] = t
    end
    -- right: the picked slot's upgrades
    local d = CreateFrame("Frame", nil, panel, "BackdropTemplate")
    ns.Skin.Card(d)
    d:SetPoint("TOPLEFT", W * 2 + 18, -STRIP)
    d:SetPoint("BOTTOMRIGHT", 0, 0)
    d.title = ns.Skin.Text(d, "title"); d.title:SetPoint("TOPLEFT", 10, -8); d.title:SetPoint("RIGHT", -10, 0)
    d.wearing = ns.Skin.Text(d, "muted"); d.wearing:SetPoint("TOPLEFT", d.title, "BOTTOMLEFT", 0, -4); d.wearing:SetPoint("RIGHT", -10, 0)
    d.lines = {}
    for i = 1, DETAIL_LINES do
        local l = DetailLine(d)
        l:SetPoint("TOPLEFT", 8, -46 - (i - 1) * 22); l:SetPoint("RIGHT", -8, 0)
        d.lines[i] = l
    end
    d.empty = ns.Skin.Text(d, "faint"); d.empty:SetPoint("TOPLEFT", 10, -50); d.empty:SetPoint("RIGHT", -10, 0); d.empty:SetWordWrap(true)
    d.preview = BuildPreview(d)
    panel.detail = d
    panel:Hide()
    return { panel }
end

-- 2.16.0: the right panel shows a hovered item's details (instead of a pop-up tooltip)
local PREVIEW_LINES = 15
BuildPreview = function(d)
    local p = CreateFrame("Frame", nil, d)
    p:SetPoint("TOPLEFT", 10, -10); p:SetPoint("BOTTOMRIGHT", -10, 10)
    p.icon = p:CreateTexture(nil, "ARTWORK"); p.icon:SetSize(28, 28); p.icon:SetPoint("TOPLEFT")
    p.q = ns.Skin.QualityBorder(p, p.icon, 2)
    p.name = ns.Skin.Text(p, "title"); p.name:SetPoint("TOPLEFT", p.icon, "TOPRIGHT", 8, 0); p.name:SetPoint("RIGHT")
    p.note = ns.Skin.Text(p, "small"); p.note:SetPoint("TOPLEFT", p.name, "BOTTOMLEFT", 0, -3); p.note:SetPoint("RIGHT")
    p.lines = {}
    for i = 1, PREVIEW_LINES do
        local l = ns.Skin.Text(p, "small"); l:SetPoint("TOPLEFT", 0, -38 - (i - 1) * 14); l:SetPoint("RIGHT"); l:SetJustifyH("LEFT")
        local r = ns.Skin.Text(p, "small"); r:SetPoint("TOP", l, "TOP"); r:SetPoint("RIGHT"); r:SetJustifyH("RIGHT")
        p.lines[i] = { l = l, r = r }
    end
    p.hint = ns.Skin.Text(p, "faint"); p.hint:SetPoint("BOTTOMLEFT"); p.hint:SetText("Click to see listings and buy")
    p:Hide()
    return p
end

function ns.UpgradePreview(u, note, slotID)
    if not panel then return end
    local d = panel.detail
    local p = d.preview
    if not u or not u.link then
        p:Hide()
        d.title:Show(); d.wearing:Show()
        for _, l in ipairs(d.lines) do if l.data then l:Show() end end
        if note and not u then d.title:SetText(note) end
        return
    end
    d.title:Hide(); d.wearing:Hide(); d.empty:Hide()
    for _, l in ipairs(d.lines) do l:Hide() end
    local _, _, _, _, _, _, _, _, _, icon = C_Item.GetItemInfo(u.link)
    p.icon:SetTexture(u.icon or icon or 134400)
    p.q:SetQuality(ns.Skin.QualityOf(u.link))
    p.name:SetText(u.link)
    p.note:SetText(note or "")
    local lines = ns.ItemInfoLines(u.link)
    for i, w in ipairs(p.lines) do
        local l = lines[i + 1]
        w.l:SetText(l and l.left or ""); w.r:SetText(l and l.right or "")
    end
    p.hint:SetShown(u.price ~= nil)
    p:Show()
end

-- the item page for an upgrade (listings + Buy, inside TwizAH)
function ns.OpenUpgrade(u, slotID)
    local wearing = slotID and GetInventoryItemLink("player", slotID)
    ns.OpenItemPage({ link = u.link, icon = u.icon, commodity = false,
        note = ("|cff8fe08f+%d%% better|r%s  ·  %s"):format(math.floor((u.pct or 0) + 0.5),
            u.other and (" with " .. u.other) or "", ns.Money(u.price)),
        wearing = wearing })
end

local SLOT_NAME = {}
for _, g in ipairs({ LEFT_SLOTS, RIGHT_SLOTS, WEAPON_SLOTS }) do for _, s in ipairs(g) do SLOT_NAME[s[1]] = s[2] end end

local function FillPanel()
    if not panel then return end
    FillStrip(panel.strip)
    local by = ns.UpgradesBySlot()
    if not picked then
        -- start on the slot with the biggest upgrade
        local best, bestPct = nil, -1
        for slot, list in pairs(by) do if list[1] and (list[1].pct or 0) > bestPct then best, bestPct = slot, list[1].pct or 0 end end
        picked = best or 1
    end
    for _, t in ipairs(panel.tiles) do FillTile(t, by[t.slotID]) end
    local d = panel.detail
    local list = by[picked] or {}
    d.title:SetText((SLOT_NAME[picked] or "Slot") .. (#list > 0 and (" - %d upgrade%s"):format(#list, #list == 1 and "" or "s") or ""))
    local link = GetInventoryItemLink("player", picked)
    d.wearing:SetText("Wearing: " .. (link or "|cff7c838dnothing|r"))
    local me = UnitLevel("player") or 1
    for i, l in ipairs(d.lines) do
        local u = list[i]
        l.data = u
        if u then
            l.icon:SetTexture(u.icon or 134400)
            l.q:SetQuality(ns.Skin.QualityOf(u.link))
            l.name:SetText((u.link or u.name or "?") .. (u.other and (" |cff9aa1ab+ " .. u.other .. "|r") or ""))
            l.pct:SetText(("|cff8fe08f+%d%%|r"):format(math.floor((u.pct or 0) + 0.5)))
            l.price:SetText(Money(u.price))
            l.lvl:SetText(u.reqLevel and ((u.reqLevel > me and "|cffffb066" or "") .. u.reqLevel .. (u.reqLevel > me and "|r" or "")) or "")
            l:Show()
        else
            l:Hide()
        end
    end
    d.empty:SetShown(#list == 0)
    d.empty:SetText("No cheaper upgrade for this slot on the AH right now. Run a Full AH Scan, or raise the max price in the Cheap Upgrades window.")
end
ns.FillUpgradePanel = FillPanel

local function TurnOnAndReload()
    local enable = (C_AddOns and C_AddOns.EnableAddOn) or EnableAddOn
    if not enable then ns.Print("Turn on Cheap Upgrades in the AddOns list, then /reload."); return end
    pcall(enable, CU_NAME, UnitName("player"))
    ns.Print("Cheap Upgrades turned on for this character - reloading...")
    if ReloadUI then ReloadUI() end
end
ns.TurnOnCheapUpgrades = TurnOnAndReload

ns.UI_RegisterLater = ns.UI_RegisterLater or {}
table.insert(ns.UI_RegisterLater, function(UI)
    UI.RegisterTab("UPGRADES", {
        cols = {
            { title = "Item",    w = 230, j = "LEFT" },
            { title = "Slot",    w = 90,  j = "LEFT" },
            { title = "Better",  w = 70,  j = "RIGHT" },
            { title = "Price",   w = 95,  j = "RIGHT" },
            { title = "Level",   w = 50,  j = "RIGHT" },
        },
        build = function(frame) return BuildPanel(frame) end,
        list = function()
            -- by slot: the character-sheet panel; list: one row per upgrade
            local slots = view == "SLOTS" and Loaded()
            if panel then panel:SetShown(slots) end   -- list() only runs while this tab is showing
            if slots then FillPanel(); return {} end
            return Rows()
        end,
        fill = function(row, d, c, ItemLabel)
            if d.icon then row.icon:SetTexture(d.icon) end
            local label = d.link or d.name or "?"
            if d.other then label = label .. " |cff9aa1ab+ " .. d.other .. "|r" end
            c[1]:SetText(label)
            c[2]:SetText("|cff9aa1ab" .. (d.slot or "") .. "|r")
            c[3]:SetText(d.pct and ("|cff40ff40+%d%%|r"):format(math.floor(d.pct + 0.5)) or "")
            c[4]:SetText(d.price and ns.Money(d.price) or "")
            local lvl = d.reqLevel
            local me = UnitLevel("player") or 1
            c[5]:SetText(lvl and ((lvl > me and "|cffffb040" or "") .. lvl .. (lvl > me and "|r" or "")) or "")
            row.sel:Hide()
        end,
        noTooltip = true,   -- 2.16.0: no pop-ups on this tab; click for the item page
        tooltip = function(d)
            if d.link then GameTooltip:SetHyperlink(d.link) end
            GameTooltip:AddLine(" ")
            if d.pct then GameTooltip:AddLine(("About %d%% better than what you wear in that slot (Cheap Upgrades)."):format(math.floor(d.pct + 0.5)), 0.4, 1, 0.4, true) end
            if d.other then GameTooltip:AddLine("Weapon pair with " .. d.other .. ".", 1, 1, 1, true) end
            if d.reqLevel and d.reqLevel > (UnitLevel("player") or 1) then
                GameTooltip:AddLine(("You can wear it at level %d."):format(d.reqLevel), 1, 0.7, 0.25, true)
            end
            GameTooltip:AddLine("Click to find it on the AH.", 0.6, 0.6, 0.6)
        end,
        onClick = function(d) ns.OpenUpgrade(d, nil) end,
        summary = function()
            if not Loaded() then
                if Installed() then return "Cheap Upgrades is turned off for this character. Click Turn On (it reloads your UI)." end
                return "Cheap Upgrades isn't installed. This tab shows its gear upgrades for your spec once it is."
            end
            local cu = CU()
            local list = Rows()
            local spec = cu.GetSpec and select(2, pcall(cu.GetSpec, cu))
            local budget = cu.GetBudget and select(2, pcall(cu.GetBudget, cu))
            local specText = type(spec) == "string" and spec or "your spec"
            if #list == 0 then
                return ("No upgrades yet for %s. Run a Full AH Scan - Cheap Upgrades reads it too."):format(specText)
            end
            return ("%d cheap upgrade%s for %s%s, from Cheap Upgrades. Click a row to find it on the AH."):format(
                #list, #list == 1 and "" or "s", specText,
                type(budget) == "number" and budget > 0 and (" (up to %s each)"):format(ns.Money(budget)) or "")
        end,
        buttons = {
            { text = "List view", width = 90,
              onClick = function() view = (view == "SLOTS") and "LIST" or "SLOTS" end,
              label = function() return view == "SLOTS" and "List view" or "Slot view" end,
              tooltip = function() GameTooltip:SetText("Switch between the gear-slot layout and a plain list.") end },
            { text = "Full AH Scan", width = 110, onClick = function() ns.StartFullScan() end,
              tooltip = function() GameTooltip:SetText("One full AH scan feeds TwizAH and Cheap Upgrades (it reads the scan by itself).") end },
            { text = "Turn On Cheap Upgrades", width = 190, kind = "primary",
              onClick = function()
                  if Loaded() then
                      if SlashCmdList and SlashCmdList.CHEAPUPGRADES then SlashCmdList.CHEAPUPGRADES("") end
                  else TurnOnAndReload() end
              end,
              label = function() return Loaded() and "Cheap Upgrades window" or "Turn On Cheap Upgrades" end,
              tooltip = function()
                  if Loaded() then
                      GameTooltip:SetText("Open Cheap Upgrades' own window: spec, stat weights, max price, alts.")
                  else
                      GameTooltip:SetText("Turn Cheap Upgrades on for this character and reload your UI.")
                  end
              end },
        },
    })
end)
