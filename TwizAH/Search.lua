-- TwizAH 2.16.0: Search - the first page. A search box, the AH's categories on the left, results on the right
-- with the lowest price, how many are listed, TwizAH's market value and a deal flag. Click a result for its
-- item page inside TwizAH: details, listings and Buy.
local ADDON, ns = ...

local results = {}          -- { browse result info + name/icon/quality }
local state = { text = "", cat = nil, sub = nil, busy = false, full = true, asked = false }
local open = {}             -- [category index] = expanded
local panel, box, catRows = nil, nil, {}
local catOffset = 0

-- the AH's own categories when the game has them, else a short built-in list
local FALLBACK = {
    { name = "Weapons", filters = { { classID = 2 } } }, { name = "Armor", filters = { { classID = 4 } } },
    { name = "Containers", filters = { { classID = 1 } } }, { name = "Consumables", filters = { { classID = 0 } } },
    { name = "Trade Goods", filters = { { classID = 7 } } }, { name = "Recipes", filters = { { classID = 9 } } },
    { name = "Gems", filters = { { classID = 3 } } }, { name = "Quest Items", filters = { { classID = 12 } } },
    { name = "Miscellaneous", filters = { { classID = 15 } } },
}
local function Categories()
    local c = _G.AuctionCategories
    if type(c) == "table" and c[1] and c[1].name then return c end
    return FALLBACK
end
ns.SearchCategories = Categories

-- category list as shown: top levels, with the open one's subcategories under it
local function CatLines()
    local lines = {}
    for i, c in ipairs(Categories()) do
        lines[#lines + 1] = { cat = i, depth = 0, name = c.name, node = c }
        if open[i] and type(c.subCategories) == "table" then
            for j, s in ipairs(c.subCategories) do
                lines[#lines + 1] = { cat = i, sub = j, depth = 1, name = s.name, node = s }
            end
        end
    end
    return lines
end

local function Filters(node)
    local out = {}
    for _, f in ipairs(node and node.filters or {}) do
        out[#out + 1] = { classID = f.classID, subClassID = f.subClassID, inventoryType = f.inventoryType }
    end
    return out
end

------------------------------------------------------------------------
-- the query
------------------------------------------------------------------------
function ns.RunSearch()
    if not ns.ahOpen then ns.Print("Open the Auction House first."); return end
    local node
    if state.cat then
        local c = Categories()[state.cat]
        node = state.sub and c and c.subCategories and c.subCategories[state.sub] or c
    end
    if (state.text or "") == "" and not node then
        results = {}; state.asked = false
        ns.UI.Refresh(); return
    end
    if C_AuctionHouse.IsThrottledMessageSystemReady and not C_AuctionHouse.IsThrottledMessageSystemReady() then
        C_Timer.After(0.3, ns.RunSearch); return
    end
    local sorts = { { sortOrder = (Enum and Enum.AuctionHouseSortOrder and Enum.AuctionHouseSortOrder.Price) or 0, reverseSort = false } }
    state.busy, state.asked, state.full = true, true, false
    results = {}
    pcall(C_AuctionHouse.SendBrowseQuery, { searchString = state.text or "", sorts = sorts, filters = {}, itemClassFilters = Filters(node) })
    ns.UI.Refresh()
end

local function Decorate(r)
    local info = C_AuctionHouse.GetItemKeyInfo and r.itemKey and C_AuctionHouse.GetItemKeyInfo(r.itemKey)
    if info then
        r.name, r.icon, r.quality, r.commodity = info.itemName, info.iconFileID, info.quality, info.isCommodity
    end
    r.itemID = r.itemKey and r.itemKey.itemID
    if r.itemID then
        local ref = ns.TrustedRef and ns.TrustedRef(r.itemID)
        r.market = ref
        r.deal = ref and r.minPrice and r.minPrice > 0 and r.minPrice < ref * 0.7 and (1 - r.minPrice / ref) or nil
    end
    return r
end

local function Collect()
    results = {}
    for _, r in ipairs(C_AuctionHouse.GetBrowseResults() or {}) do results[#results + 1] = Decorate(r) end
    state.busy = false
    state.full = C_AuctionHouse.HasFullBrowseResults and C_AuctionHouse.HasFullBrowseResults() or true
    ns.UI.Refresh()
end

function ns.SearchResults() return results end
function ns.SearchState() return state end

------------------------------------------------------------------------
-- the left side: search box + categories
------------------------------------------------------------------------
local LEFT_W = 168
local CAT_H = 20
local CAT_ROWS = 17

local function PaintCats()
    local lines = CatLines()
    catOffset = math.max(0, math.min(catOffset, math.max(0, #lines - CAT_ROWS)))
    for i, b in ipairs(catRows) do
        local l = lines[i + catOffset]
        b.line = l
        if l then
            b.text:SetText((l.depth > 0 and "   " or "") .. (l.name or "?"))
            local on = state.cat == l.cat and state.sub == l.sub
            b.bg:SetShown(on)
            b.text:SetTextColor(unpack(on and ns.Skin.C.gold or (l.depth > 0 and ns.Skin.C.muted or ns.Skin.C.text)))
            b.arrow:SetText(l.depth == 0 and l.node.subCategories and #l.node.subCategories > 0 and (open[l.cat] and "-" or "+") or "")
            b:Show()
        else
            b:Hide()
        end
    end
end

local function Build(frame)
    panel = CreateFrame("Frame", nil, frame)
    panel:SetPoint("TOPLEFT", frame.listTop, "TOPLEFT", -LEFT_W - 8, 32)
    panel:SetSize(LEFT_W, 420)
    -- search box (above everything, full width of the left column + results)
    box = CreateFrame("EditBox", nil, frame, "BackdropTemplate")
    ns.Skin.Card(box)
    box:SetPoint("TOPLEFT", panel, "TOPLEFT", 0, 0)
    box:SetPoint("RIGHT", frame, "RIGHT", -12, 0)
    box:SetHeight(26)
    box:SetFontObject("GameFontHighlight")
    box:SetTextInsets(28, 8, 0, 0)
    box:SetAutoFocus(false)
    box.hint = ns.Skin.Text(box, "faint"); box.hint:SetPoint("LEFT", 28, 0); box.hint:SetText("Search the Auction House")
    box.glass = ns.Skin.Text(box, "faint"); box.glass:SetPoint("LEFT", 10, 0); box.glass:SetText("o")
    box:SetScript("OnTextChanged", function(self) box.hint:SetShown(self:GetText() == "") end)
    box:SetScript("OnEnterPressed", function(self) state.text = self:GetText() or ""; self:ClearFocus(); ns.RunSearch() end)
    box:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    -- categories
    local cats = CreateFrame("Frame", nil, panel, "BackdropTemplate")
    ns.Skin.Card(cats)
    cats:SetPoint("TOPLEFT", 0, -34)
    cats:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 12, 52)
    cats:SetWidth(LEFT_W)
    for i = 1, CAT_ROWS do
        local b = CreateFrame("Button", nil, cats)
        b:SetHeight(CAT_H)
        b:SetPoint("TOPLEFT", 4, -4 - (i - 1) * CAT_H); b:SetPoint("RIGHT", -4, 0)
        b.bg = b:CreateTexture(nil, "BACKGROUND"); b.bg:SetAllPoints(); b.bg:SetColorTexture(0.94, 0.77, 0.36, 0.10); b.bg:Hide()
        local hl = b:CreateTexture(nil, "HIGHLIGHT"); hl:SetAllPoints(); hl:SetColorTexture(1, 1, 1, 0.05)
        b.text = ns.Skin.Text(b, "small"); b.text:SetPoint("LEFT", 6, 0); b.text:SetPoint("RIGHT", -16, 0); b.text:SetJustifyH("LEFT")
        b.arrow = ns.Skin.Text(b, "faint"); b.arrow:SetPoint("RIGHT", -4, 0)
        b:SetScript("OnClick", function(self)
            local l = self.line
            if not l then return end
            if l.depth == 0 then
                if state.cat == l.cat and not state.sub then open[l.cat] = not open[l.cat]
                else open[l.cat] = true end
            end
            state.cat, state.sub = l.cat, l.sub
            state.text = box:GetText() or ""
            ns.RunSearch()
        end)
        catRows[i] = b
    end
    cats:EnableMouseWheel(true)
    cats:SetScript("OnMouseWheel", function(_, d) catOffset = catOffset - d * 3; PaintCats() end)
    panel.box = box
    return { panel, box }
end

------------------------------------------------------------------------
-- the tab
------------------------------------------------------------------------
ns.UI_RegisterLater = ns.UI_RegisterLater or {}
table.insert(ns.UI_RegisterLater, function(UI)
    UI.RegisterTab("SEARCH", {
        listLeft = LEFT_W + 8,     -- results sit right of the category list
        listDown = 32,             -- and under the search box
        cols = {
            { title = "Item",      w = 210, j = "LEFT" },
            { title = "Lowest",    w = 80,  j = "RIGHT" },
            { title = "Listed",    w = 55,  j = "RIGHT" },
            { title = "Market",    w = 80,  j = "RIGHT" },
            { title = "",          w = 70,  j = "CENTER" },
        },
        build = function(frame) return Build(frame) end,
        list = function()
            PaintCats()
            return results
        end,
        fill = function(row, r, c, ItemLabel)
            row.icon:SetTexture(r.icon or 134400)
            local name = r.name or (r.itemID and C_Item.GetItemInfo(r.itemID)) or "..."
            c[1]:SetText(ItemLabel(nil, name, r.itemID))
            c[2]:SetText(ns.Money(r.minPrice))
            c[3]:SetText(r.totalQuantity or "")
            c[4]:SetText(r.market and ("|cff9aa1ab" .. ns.Money(r.market) .. "|r") or "|cff7c838d-|r")
            c[5]:SetText(r.deal and ("|cff8fe08f-%d%%|r"):format(math.floor(r.deal * 100 + 0.5)) or "")
            row.sel:Hide()
        end,
        tooltip = function(r)
            if r.itemID then GameTooltip:SetItemByID(r.itemID) end
            GameTooltip:AddLine(" ")
            GameTooltip:AddDoubleLine("Lowest", ns.Money(r.minPrice), 1, 1, 1)
            GameTooltip:AddDoubleLine("Listed", r.totalQuantity or "?", 1, 1, 1)
            if r.market then GameTooltip:AddDoubleLine("Usual price", ns.Money(r.market), 1, 1, 1) end
            if r.deal then GameTooltip:AddLine(("%d%% under its usual price."):format(math.floor(r.deal * 100 + 0.5)), 0.56, 0.88, 0.56) end
            GameTooltip:AddLine("Click to see its listings and buy.", 0.6, 0.6, 0.6)
        end,
        onClick = function(r)
            -- the item page, inside TwizAH (no jump to the game's window)
            ns.OpenItemPage({ itemID = r.itemID, itemKey = r.itemKey, commodity = r.commodity, icon = r.icon,
                note = r.market and ("Usually " .. ns.Money(r.market) .. (r.deal and ("  |cff8fe08f-%d%% now|r"):format(math.floor(r.deal * 100 + 0.5)) or "")) or nil })
        end,
        stats = function()
            local deals = 0
            for _, r in ipairs(results) do if r.deal then deals = deals + 1 end end
            local cat = state.cat and Categories()[state.cat]
            local where = cat and ((state.sub and cat.subCategories and cat.subCategories[state.sub] and cat.subCategories[state.sub].name) or cat.name)
            return {
                { "RESULTS", state.busy and "..." or (#results .. (state.full and "" or "+")) },
                { "DEALS", deals, deals > 0 and "green" or nil },
                { "CATEGORY", where or "All" },
            }
        end,
        summary = function()
            if not state.asked then return "Type a name or pick a category." end
            if state.busy then return "Searching..." end
            return #results == 0 and "Nothing found." or ""
        end,
        buttons = {
            { text = "Load more", width = 100,
              onClick = function() if C_AuctionHouse.RequestMoreBrowseResults then C_AuctionHouse.RequestMoreBrowseResults() end end,
              label = function() return state.full and "All shown" or "Load more" end },
            { text = "Clear", width = 70, onClick = function()
                state.text, state.cat, state.sub = "", nil, nil
                if box then box:SetText("") end
                results = {}; state.asked = false
                ns.UI.Refresh()
            end },
        },
    })
end)

local ev = CreateFrame("Frame")
for _, e in ipairs({ "AUCTION_HOUSE_BROWSE_RESULTS_UPDATED", "AUCTION_HOUSE_BROWSE_RESULTS_ADDED", "AUCTION_HOUSE_CLOSED" }) do
    pcall(ev.RegisterEvent, ev, e)
end
ev:SetScript("OnEvent", function(_, event)
    if event == "AUCTION_HOUSE_CLOSED" then state.busy = false; return end
    if ns.flipBrowsing then return end      -- Auto Flip asked, not the Search page
    Collect()
end)

------------------------------------------------------------------------
-- 2.22.0: shift-click an item anywhere (bags, chat, quest log, tooltips...) while TwizAH's Search
-- page is up: its name goes in the search box and the search runs.
------------------------------------------------------------------------
function ns.SearchForLink(link)
    if type(link) ~= "string" or not link:find("|Hitem:") then return false end
    if not (box and ns.ahOpen and ns.UI.IsOpen() and ns.UI.CurrentTab() == "SEARCH") then return false end
    local name = link:match("|h%[(.-)%]|h") or C_Item.GetItemInfo(link)
    if not name or name == "" then return false end
    if ns.ItemPageShown and ns.ItemPageShown() then ns.CloseItemPage() end
    state.text, state.cat, state.sub = name, nil, nil   -- the item may be outside the picked category
    box:SetText(name); box:ClearFocus()
    ns.RunSearch()
    return true
end

do
    -- the same click can reach more than one of these hooks: act once
    local last, lastT = nil, 0
    local function OnLink(link)
        local now = GetTime()
        if link == last and now - lastT < 0.3 then return end
        if ns.SearchForLink(link) then last, lastT = link, now end
    end
    if ChatEdit_InsertLink then hooksecurefunc("ChatEdit_InsertLink", OnLink) end
    if ChatFrameUtil and ChatFrameUtil.InsertLink then hooksecurefunc(ChatFrameUtil, "InsertLink", OnLink) end
    if HandleModifiedItemClick then
        hooksecurefunc("HandleModifiedItemClick", function(link)
            if (IsModifiedClick and IsModifiedClick("CHATLINK")) or IsShiftKeyDown() then OnLink(link) end
        end)
    end
end
