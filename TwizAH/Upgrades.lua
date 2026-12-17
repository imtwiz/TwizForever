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

local SLOT_NAME = {}
for _, g in ipairs({ LEFT_SLOTS, RIGHT_SLOTS, WEAPON_SLOTS }) do for _, s in ipairs(g) do SLOT_NAME[s[1]] = s[2] end end
local view = "SLOTS"   -- or "LIST"
local picked = nil     -- inventory slot shown on the right
local altOff = 0       -- 2.18.0: scroll position of the other-upgrades table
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
        picked = self.slotID; altOff = 0; ns.UI.Refresh()
    end)
    -- 2.16.0: hover shows the details inside TwizAH (right panel), not a pop-up
    t:SetScript("OnEnter", function(self)
        local best = self.best
        if best and best.link then
            ns.UpgradePreview(best, ("Best for your %s: |cff8fe08f+%d%%|r for %s%s"):format(self.label:lower(),
                math.floor((best.pct or 0) + 0.5), Money(best.price), (self.count or 0) > 1 and ("  |cff7c838d(%d options)|r"):format(self.count) or ""), self.slotID)
        else
            ns.UpgradeCompare(self.slotID, nil, "No cheaper upgrade on the AH for this slot right now.")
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
    l:SetHeight(19)
    l.icon = l:CreateTexture(nil, "ARTWORK"); l.icon:SetSize(18, 18); l.icon:SetPoint("LEFT", 2, 0)
    l.q = ns.Skin.QualityBorder(l, l.icon)
    -- 2.21.0: fixed columns so nothing runs into its neighbor: name | gain | price | level
    l.lvl = ns.Skin.Text(l, "faint"); l.lvl:SetPoint("RIGHT", -2, 0); l.lvl:SetWidth(22); l.lvl:SetJustifyH("RIGHT")
    l.price = ns.Skin.Text(l, "small"); l.price:SetPoint("RIGHT", l.lvl, "LEFT", -6, 0); l.price:SetWidth(96); l.price:SetJustifyH("RIGHT")
    l.pct = ns.Skin.Text(l, "small"); l.pct:SetPoint("RIGHT", l.price, "LEFT", -6, 0); l.pct:SetWidth(36); l.pct:SetJustifyH("RIGHT")
    l.name = ns.Skin.Text(l, "small"); l.name:SetPoint("LEFT", l.icon, "RIGHT", 6, 0); l.name:SetPoint("RIGHT", l.pct, "LEFT", -6, 0)
    l.hl = l:CreateTexture(nil, "HIGHLIGHT"); l.hl:SetAllPoints(); l.hl:SetColorTexture(0.94, 0.77, 0.36, 0.09)
    l.sel = l:CreateTexture(nil, "BACKGROUND"); l.sel:SetAllPoints(); l.sel:SetColorTexture(0.49, 0.77, 1.00, 0.10); l.sel:Hide()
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

local BuildCompare, FillPanel   -- defined below
local ALT_TOP, ALT_LINES, ALT_H = 222, 6, 19   -- 2.18.0: the other-upgrades table under the compare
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
    local W = 180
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
    -- right (2.18.0): wearing vs. upgrade side by side on top, the slot's other upgrades below
    local d = CreateFrame("Frame", nil, panel, "BackdropTemplate")
    ns.Skin.Card(d)
    d:SetPoint("TOPLEFT", W * 2 + 18, -STRIP)
    d:SetPoint("BOTTOMRIGHT", 0, 0)
    panel.detail = d
    d.lines = {}
    d.cmp = BuildCompare(d)
    d.sep = d:CreateTexture(nil, "ARTWORK")
    d.sep:SetPoint("TOPLEFT", 8, -ALT_TOP + 6); d.sep:SetPoint("TOPRIGHT", -8, -ALT_TOP + 6); d.sep:SetHeight(1)
    d.sep:SetColorTexture(0.94, 0.77, 0.36, 0.35)
    d.title = ns.Skin.Text(d, "title"); d.title:SetPoint("TOPLEFT", 10, -ALT_TOP); d.title:SetPoint("RIGHT", -10, 0)
    local function head(txt, x)
        local h = ns.Skin.Text(d, "faint"); h:SetPoint("TOPRIGHT", x, -ALT_TOP - 16); h:SetJustifyH("RIGHT"); h:SetText(txt)
    end
    local hn = ns.Skin.Text(d, "faint"); hn:SetPoint("TOPLEFT", 10, -ALT_TOP - 16); hn:SetText("OTHER UPGRADES")
    head("GAIN", -148); head("PRICE", -40); head("LVL", -10)
    for i = 1, ALT_LINES do
        local l = DetailLine(d)
        l:SetPoint("TOPLEFT", 8, -ALT_TOP - 30 - (i - 1) * ALT_H); l:SetPoint("RIGHT", -8, 0)
        d.lines[i] = l
    end
    d.empty = ns.Skin.Text(d, "faint"); d.empty:SetPoint("TOPLEFT", 10, -ALT_TOP - 32); d.empty:SetPoint("RIGHT", -10, 0); d.empty:SetWordWrap(true)
    -- scroll the table with the mouse wheel when a slot has more upgrades than fit
    d:EnableMouseWheel(true)
    d:SetScript("OnMouseWheel", function(_, delta)
        local n = #(ns.UpgradesBySlot()[picked] or {})
        local new = math.max(0, math.min(math.max(0, n - ALT_LINES), altOff - delta))
        if new ~= altOff then altOff = new; FillPanel() end
    end)
    panel.detail = d
    panel:Hide()
    return { panel }
end

-- 2.18.0: side-by-side compare - what you wear vs. the upgrade, stat by stat
local STAT_ROWS = 8
local function Plain(t) t = (t or ""):gsub("|c%x%x%x%x%x%x%x%x", ""); t = t:gsub("|r", ""); return t end
local function Cap(t) return (t:gsub("^%l", string.upper)) end

-- stats from an item's tooltip: { [name] = value }, the names in tooltip order, and special effects
function ns.UpgradeStats(link)
    local stats, order, effects = {}, {}, {}
    if not link then return stats, order, effects end
    local function add(name, v)
        if not v then return end
        if stats[name] == nil then order[#order + 1] = name end
        stats[name] = (stats[name] or 0) + v
    end
    for i, l in ipairs(ns.ItemInfoLines(link)) do
        local t = Plain(l.left)
        if i > 1 and t ~= "" then
            local n = t:match("^Item Level (%d+)")
            if n then add("Item level", tonumber(n))
            elseif t:find("damage per second") then
                local v = t:match("([%d%.,]+) damage per second"); add("DPS", v and tonumber((v:gsub(",", ""))))
            elseif t:match("^Requires Level %d+") then add("Req. level", tonumber(t:match("(%d+)")))
            elseif t:match("^%d+ %- %d+") or t:match("^Durability") or t:match("^%(") or t:match("^Set:") then
                -- damage range (DPS covers it), durability, set bonuses
            else
                local v, name = t:match("^%+?(%-?[%d,]+) (.+)$")
                if v and #name <= 28 and not name:find("[%(%):]") then
                    add(name, tonumber((v:gsub(",", ""))))
                else
                    local nm, v2 = t:match("^Equip: Increases y?o?u?r? ?(.-) by (%d+)%.?$")
                    if nm and #nm <= 28 then add(Cap(nm), tonumber(v2))
                    elseif t:match("^Equip:") or t:match("^Use:") or t:match("^Chance on hit:") then effects[#effects + 1] = t end
                end
            end
        end
    end
    return stats, order, effects
end

local function Half(c, label, left)
    local h = {}
    h.label = ns.Skin.Text(c, "faint"); h.label:SetText(label)
    if left then h.label:SetPoint("TOPLEFT", 0, 0) else h.label:SetPoint("TOPLEFT", c, "TOP", 6, 0) end
    h.icon = c:CreateTexture(nil, "ARTWORK"); h.icon:SetSize(24, 24); h.icon:SetPoint("TOPLEFT", h.label, "BOTTOMLEFT", 0, -3)
    h.q = ns.Skin.QualityBorder(c, h.icon, 2)
    h.name = ns.Skin.Text(c, "small"); h.name:SetPoint("TOPLEFT", h.icon, "TOPRIGHT", 5, 0)
    h.sub = ns.Skin.Text(c, "faint"); h.sub:SetPoint("BOTTOMLEFT", h.icon, "BOTTOMRIGHT", 5, 0)
    if left then
        h.name:SetPoint("RIGHT", c, "TOP", -6, 0); h.sub:SetPoint("RIGHT", c, "TOP", -6, 0)
    else
        h.name:SetPoint("RIGHT", c, "RIGHT", 0, 0); h.sub:SetPoint("RIGHT", c, "RIGHT", 0, 0)
    end
    return h
end

BuildCompare = function(d)
    local c = CreateFrame("Frame", nil, d)
    c:SetPoint("TOPLEFT", 10, -8); c:SetPoint("TOPRIGHT", -10, -8); c:SetHeight(ALT_TOP - 16)
    c.left = Half(c, "WEARING", true)
    c.right = Half(c, "UPGRADE", false)
    c.mid = c:CreateTexture(nil, "ARTWORK"); c.mid:SetPoint("TOP", 0, -2); c.mid:SetSize(1, 38); c.mid:SetColorTexture(1, 1, 1, 0.08)
    c.note = ns.Skin.Text(c, "small"); c.note:SetPoint("TOPLEFT", 0, -46); c.note:SetPoint("RIGHT")
    local function head(txt, x)
        local h = ns.Skin.Text(c, "faint"); h:SetPoint("TOPRIGHT", x, -64); h:SetJustifyH("RIGHT"); h:SetText(txt)
    end
    local hs = ns.Skin.Text(c, "faint"); hs:SetPoint("TOPLEFT", 0, -64); hs:SetText("STAT")
    head("WEARING", -118); head("UPGRADE", -56); head("CHANGE", 0)
    c.rows = {}
    for i = 1, STAT_ROWS do
        local y = -78 - (i - 1) * 13
        local r = {}
        r.bg = c:CreateTexture(nil, "BACKGROUND"); r.bg:SetPoint("TOPLEFT", -4, y + 1); r.bg:SetPoint("RIGHT", 4, 0); r.bg:SetHeight(13)
        r.bg:SetColorTexture(0.49, 0.77, 1.00, (i % 2 == 0) and 0.04 or 0)
        r.name = ns.Skin.Text(c, "small"); r.name:SetPoint("TOPLEFT", 0, y); r.name:SetPoint("RIGHT", -170, 0)
        r.a = ns.Skin.Text(c, "small"); r.a:SetPoint("TOPRIGHT", -118, y); r.a:SetJustifyH("RIGHT")
        r.b = ns.Skin.Text(c, "small"); r.b:SetPoint("TOPRIGHT", -56, y); r.b:SetJustifyH("RIGHT")
        r.ch = ns.Skin.Text(c, "small"); r.ch:SetPoint("TOPRIGHT", 0, y); r.ch:SetJustifyH("RIGHT")
        c.rows[i] = r
    end
    local fy = -78 - STAT_ROWS * 13 - 4
    c.fx1 = ns.Skin.Text(c, "faint"); c.fx1:SetPoint("TOPLEFT", 0, fy); c.fx1:SetPoint("RIGHT")
    c.fx2 = ns.Skin.Text(c, "faint"); c.fx2:SetPoint("TOPLEFT", 0, fy - 13); c.fx2:SetPoint("RIGHT")
    return c
end

local FIRST = { "Item level", "DPS", "Armor" }
local function Num(v)
    if v == nil then return "|cff5c636d-|r" end
    if v == math.floor(v) then return tostring(v) end
    return ("%.1f"):format(v)
end

local function SetHalf(h, link, icon, empty, sub)
    if link then
        local _, _, _, _, _, _, _, _, _, ic = C_Item.GetItemInfo(link)
        h.icon:SetTexture(icon or ic or 134400); h.icon:SetDesaturated(false)
        h.q:SetQuality(ns.Skin.QualityOf(link))
        h.name:SetText(link)
    else
        h.icon:SetTexture(136526); h.icon:SetDesaturated(true)
        h.q:SetQuality(nil)
        h.name:SetText("|cff7c838d" .. empty .. "|r")
    end
    h.sub:SetText(sub or "")
end

-- fill the compare: slotID's worn item vs. upgrade u (u nil = nothing to compare against)
function ns.UpgradeCompare(slotID, u, note)
    if not panel then return end
    local c = panel.detail.cmp
    c.slot, c.u = slotID, u
    local wear = slotID and GetInventoryItemLink("player", slotID)
    SetHalf(c.left, wear, slotID and GetInventoryItemTexture("player", slotID), "nothing equipped",
        slotID and SLOT_NAME[slotID] and ("|cff9aa1ab" .. SLOT_NAME[slotID] .. "|r") or nil)
    SetHalf(c.right, u and u.link, u and u.icon, "no cheaper upgrade",
        u and (("|cff8fe08f+%d%%|r  %s"):format(math.floor((u.pct or 0) + 0.5), Money(u.price))) or nil)
    c.note:SetText(note or "")
    local A, ao, ae = ns.UpgradeStats(wear)
    local B, bo, be = ns.UpgradeStats(u and u.link)
    local names, seen = {}, { ["Req. level"] = true }
    for _, n in ipairs(FIRST) do if A[n] or B[n] then names[#names + 1] = n end; seen[n] = true end
    for _, list in ipairs({ ao, bo }) do
        for _, n in ipairs(list) do if not seen[n] then seen[n] = true; names[#names + 1] = n end end
    end
    if A["Req. level"] or B["Req. level"] then
        if #names >= STAT_ROWS then names[STAT_ROWS] = "Req. level" else names[#names + 1] = "Req. level" end
    end
    local me = UnitLevel("player") or 1
    for i, r in ipairs(c.rows) do
        local n = names[i]
        if n then
            local a, b = A[n], B[n]
            r.name:SetText("|cffc8ccd2" .. n .. "|r")
            r.a:SetText(Num(a))
            if n == "Req. level" then
                r.b:SetText(b and (b > me and ("|cffffb066" .. b .. "|r") or tostring(b)) or Num(nil))
                r.ch:SetText("")
            else
                r.b:SetText(Num(b))
                local diff = (b or 0) - (a or 0)
                if not u then r.ch:SetText("")
                elseif diff > 0 then r.ch:SetText("|cff8fe08f+" .. Num(diff) .. "|r")
                elseif diff < 0 then r.ch:SetText("|cffff7070-" .. Num(-diff) .. "|r")
                else r.ch:SetText("|cff5c636d=|r") end
            end
            r.name:Show(); r.a:Show(); r.b:Show(); r.ch:Show(); r.bg:Show()
        else
            r.name:Hide(); r.a:Hide(); r.b:Hide(); r.ch:Hide(); r.bg:Hide()
        end
    end
    -- special effects (procs, Use:) don't fit a column: name what you gain or lose under the table
    local have, new, gained, lost = {}, {}, {}, {}
    for _, e in ipairs(ae) do have[e] = true end
    for _, e in ipairs(be) do new[e] = true; if not have[e] then gained[#gained + 1] = e end end
    if u then for _, e in ipairs(ae) do if not new[e] then lost[#lost + 1] = e end end end
    c.fx1:SetText(gained[1] and ("|cff8fe08fAdds:|r " .. gained[1]) or "")
    c.fx2:SetText(lost[1] and ("|cffff7070Loses:|r " .. lost[1]) or "")
    -- mark the compared row in the table below
    for _, l in ipairs(panel.detail.lines) do
        l.sel:SetShown(u ~= nil and l.data ~= nil and (l.data == u or (l.data.link == u.link and l.data.price == u.price)))
    end
end

-- hover (tiles, table rows) compares; nil = back to the picked slot vs. its best upgrade
function ns.UpgradePreview(u, note, slotID)
    if not panel then return end
    if not u then
        local best = (ns.UpgradesBySlot()[picked] or {})[1]
        ns.UpgradeCompare(picked, best, best and ("Best for your %s"):format((SLOT_NAME[picked] or "slot"):lower())
            or "No cheaper upgrade on the AH for this slot right now.")
        return
    end
    ns.UpgradeCompare(slotID or picked, u, note)
end

-- the item page for an upgrade (listings + Buy, inside TwizAH)
function ns.OpenUpgrade(u, slotID)
    local wearing = slotID and GetInventoryItemLink("player", slotID)
    ns.OpenItemPage({ link = u.link, icon = u.icon, commodity = false,
        note = ("|cff8fe08f+%d%% better|r%s  ·  %s"):format(math.floor((u.pct or 0) + 0.5),
            u.other and (" with " .. u.other) or "", ns.Money(u.price)),
        wearing = wearing })
end


FillPanel = function()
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
    if altOff > math.max(0, #list - ALT_LINES) then altOff = 0 end
    d.title:SetText((SLOT_NAME[picked] or "Slot") .. (#list > 0 and (" - %d upgrade%s"):format(#list, #list == 1 and "" or "s") or "")
        .. (#list > ALT_LINES and ("  |cff7c838d(%d-%d, scroll for more)|r"):format(altOff + 1, math.min(#list, altOff + ALT_LINES)) or ""))
    local me = UnitLevel("player") or 1
    for i, l in ipairs(d.lines) do
        local u = list[i + altOff]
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
    ns.UpgradePreview(nil)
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
        headersHidden = function() return view == "SLOTS" and Loaded() end,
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
