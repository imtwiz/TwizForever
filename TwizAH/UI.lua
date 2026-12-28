-- TwizAH: UI - panel docked beside the Auction House
local ADDON, ns = ...
local UI = {}
ns.UI = UI

local ROWS, ROW_H = 40, 24   -- rows built; how many show depends on the window height (2.16.0: roomier)
local visible = 16
local WIDTH, HEIGHT = 720, 548   -- 2.15.0: +28 for the tab row
local frame, rows, offset, tab, selected = nil, {}, 0, "SEARCH", nil
local BuildHeader   -- defined further down; the Craft sort needs it
local RowItem

local BAG_COLS = {
    { key = "item",    title = "Item",       w = 230, j = "LEFT" },
    { key = "qty",     title = "Qty",        w = 40,  j = "RIGHT" },
    { key = "post",    title = "Post at",    w = 95,  j = "RIGHT" },
    { key = "speed",   title = "Sells/day",  w = 65,  j = "RIGHT" },
    { key = "ev",      title = "Profit",     w = 95,  j = "RIGHT" },
    { key = "verdict", title = "Do",         w = 75,  j = "CENTER" },
}
local DEAL_COLS = {
    { key = "item",    title = "Item",       w = 175, j = "LEFT" },
    { key = "kind",    title = "Type",       w = 65,  j = "CENTER" },
    { key = "qty",     title = "Buy",        w = 40,  j = "RIGHT" },
    { key = "below",   title = "Pay up to",  w = 80,  j = "RIGHT" },
    { key = "cost",    title = "Cost",       w = 80,  j = "RIGHT" },
    { key = "target",  title = "Sell at",    w = 80,  j = "RIGHT" },
    { key = "speed",   title = "Sells/day",  w = 55,  j = "RIGHT" },
    { key = "profit",  title = "Profit",     w = 80,  j = "RIGHT" },
    { key = "roi",     title = "ROI",        w = 45,  j = "RIGHT" },
}

local BID_COLS = {
    { key = "item",    title = "Item",       w = 175, j = "LEFT" },
    { key = "conf",    title = "Chance",     w = 70,  j = "CENTER" },
    { key = "qty",     title = "Qty",        w = 35,  j = "RIGHT" },
    { key = "bid",     title = "Bid now",    w = 80,  j = "RIGHT" },
    { key = "worth",   title = "Worth",      w = 80,  j = "RIGHT" },
    { key = "ends",    title = "Ends",       w = 55,  j = "CENTER" },
    { key = "speed",   title = "Sells/day",  w = 55,  j = "RIGHT" },
    { key = "profit",  title = "Profit",     w = 80,  j = "RIGHT" },
    { key = "roi",     title = "ROI",        w = 55,  j = "RIGHT" },
}
local CONF_TEXT = { SAFE = "|cff40ff40Safe|r", HIGH = "|cff80ff80High|r", UNKNOWN = "|cffffd100Unknown|r" }

local MOVER_COLS = {
    { key = "item",    title = "Item",       w = 240, j = "LEFT" },
    { key = "before",  title = "Before",     w = 100, j = "RIGHT" },
    { key = "now",     title = "Today",      w = 100, j = "RIGHT" },
    { key = "change",  title = "Change",     w = 80,  j = "RIGHT" },
    { key = "q",       title = "Listed",     w = 70,  j = "RIGHT" },
    { key = "speed",   title = "Sells/day",  w = 80,  j = "RIGHT" },
}

local SMELT_COLS = {
    { key = "item",    title = "Ore",        w = 150, j = "LEFT" },
    { key = "qty",     title = "Have",       w = 40,  j = "RIGHT" },
    { key = "bars",    title = "Bars",       w = 40,  j = "RIGHT" },
    { key = "orep",    title = "Ore (ea)",   w = 70,  j = "RIGHT" },
    { key = "barp",    title = "Bar (ea)",   w = 70,  j = "RIGHT" },
    { key = "sell",    title = "Sell ore",   w = 85,  j = "RIGHT" },
    { key = "smelt",   title = "Smelt+sell", w = 85,  j = "RIGHT" },
    { key = "diff",    title = "Difference", w = 85,  j = "RIGHT" },
    { key = "verdict", title = "Do this",    w = 70,  j = "CENTER" },
}

local CRAFT_COLS = {
    { key = "item",    title = "Make",         w = 160, j = "LEFT" },
    { key = "prof",    title = "Profession",   w = 72,  j = "LEFT" },
    { key = "n",       title = "How many",     w = 60,  j = "RIGHT" },
    { key = "mats",    title = "Mats if sold", w = 80,  j = "RIGHT" },
    { key = "supply",  title = "Cost to make", w = 78,  j = "RIGHT" },   -- 2.27.0: missing materials now
    { key = "product", title = "Crafted sells", w = 85, j = "RIGHT" },
    { key = "diff",    title = "Gain",         w = 75,  j = "RIGHT" },
    { key = "verdict", title = "Do this",      w = 75,  j = "CENTER" },
}

local TABS = {
    { key = "SEARCH",  label = "Search" },
    { key = "BRIEF",   label = "Briefing" },
    { key = "BAGS",    label = "My Bags" },
    { key = "DEALS",   label = "Deals" },
    { key = "FLIP",    label = "Flip" },
    { key = "MOVERS",  label = "Movers" },
    { key = "SMELT",   label = "Smelt" },
    { key = "CRAFT",   label = "Craft" },
    { key = "AUCTIONS", label = "Auctions" },
    { key = "SESSION", label = "Session" },
    { key = "RECIPES", label = "Recipes" },
    { key = "QUESTS",  label = "Quests" },
    { key = "UPGRADES", label = "Upgrades" },
    { key = "PNL",     label = "P&L" },
}
-- 2.16.0: Search first, Briefing last
local MAIN_TABS = { "SEARCH", "BAGS", "DEALS", "FLIP", "MOVERS", "RECIPES", "QUESTS", "AUCTIONS" }
local MORE_TABS = { "UPGRADES", "SMELT", "CRAFT", "PNL", "SESSION" }   -- 2.19.0: Briefing tab removed
local function TabLabel(key)
    for _, t in ipairs(TABS) do if t.key == key then return t.label end end
    return key
end

-- Tabs that live in their own files register here:
-- { cols, list(), fill(row, data, cells, ItemLabel), tooltip(data), summary() -> text, status,
--   onClick(data), buttons = { { text, width, onClick, tooltip } } }
ns.extraTabs = ns.extraTabs or {}
function UI.RegisterTab(key, def) ns.extraTabs[key] = def end
local TEXT_TABS = { BRIEF = true, SESSION = true }

local function ColsFor(t)
    if t == "BAGS" then return BAG_COLS
    elseif t == "DEALS" then return ns.dealView == "BIDS" and BID_COLS or DEAL_COLS
    elseif t == "MOVERS" then return MOVER_COLS
    elseif t == "SMELT" then return SMELT_COLS
    elseif t == "CRAFT" then return CRAFT_COLS
    elseif ns.extraTabs[t] then return ns.extraTabs[t].cols end
    return {}
end

local filteredCache = {}
local function FilteredDeals()
    local src = ns.dealView == "BIDS" and ns.bidDeals or ns.deals
    local f, quick = ns.S.dealFilter or "ALL", ns.S.quickOnly
    if f == "ALL" and not quick then return src end
    wipe(filteredCache)
    for _, d in ipairs(src) do
        d.cat = (d.cat == "OTHER" or not d.cat) and ns.ItemCategory(d.itemID) or d.cat -- late-loaded items
        if ns.MatchesCategory(d.cat, f) and (not quick or ns.IsQuickFlip(d)) then
            filteredCache[#filteredCache + 1] = d
        end
    end
    return filteredCache
end

-- Craft tab sorting (2.12.0): click a column title. Text columns start A-Z, numbers biggest first.
local CRAFT_SORT = {
    item    = { text = true,  v = function(c) return (C_Item.GetItemInfo(c.r.out) or c.r.name or ""):lower() end },
    prof    = { text = true,  v = function(c) return (c.r.prof or ""):lower() end },
    n       = { v = function(c) return (c.n or 0) * (c.r.made or 1) end },
    mats    = { v = function(c) return c.kind == "FLIP" and -1 or (c.matsValue or 0) end },
    supply  = { v = function(c) return (ns.CostToMake and ns.CostToMake(c)) or 0 end },
    product = { v = function(c) return c.product or 0 end },
    diff    = { v = function(c) return c.diff or -1e12 end },
    verdict = { text = true,  v = function(c) return ns.CRAFT_TEXT and (ns.CRAFT_TEXT[c.verdict] or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):lower() or (c.verdict or "") end },
}
local function SortedCraft(list)
    local sort = ns.S.craftSort
    local how = sort and CRAFT_SORT[sort.key]
    if not how then return list end
    local out, key = {}, {}
    for i, c in ipairs(list) do
        out[i] = c
        local ok, v = pcall(how.v, c)
        key[c] = ok and v or (how.text and "" or 0)
    end
    local name = CRAFT_SORT.item.v
    table.sort(out, function(a, b)
        local va, vb = key[a], key[b]
        if va ~= vb then
            if sort.desc then return va > vb else return va < vb end
        end
        return name(a) < name(b)
    end)
    return out
end

function UI.SortCraftBy(i)
    if tab ~= "CRAFT" then return end
    local c = CRAFT_COLS[i]
    if not c or not CRAFT_SORT[c.key] then return end
    local sort = ns.S.craftSort
    if sort and sort.key == c.key then
        sort.desc = not sort.desc
    else
        ns.S.craftSort = { key = c.key, desc = not CRAFT_SORT[c.key].text }
    end
    offset = 0
    BuildHeader()
    UI.Refresh()
end

function UI.PaintHeaders()
    if not frame or not frame.headers then return end
    local sort = tab == "CRAFT" and ns.S.craftSort
    local gsort = tab ~= "CRAFT" and ns.S.sorts and ns.S.sorts[tab]
    local cols = ColsFor(tab)
    for i, h in ipairs(frame.headers) do
        local c = cols[i]
        if (sort and c and sort.key == c.key) or (gsort and gsort.col == i) then h:SetTextColor(0.94, 0.77, 0.36)
        else h:SetTextColor(unpack(ns.Skin.C.faint)) end
    end
end

local ListForRaw
local function ListFor(t)
    local list = ListForRaw(t)
    if UI.GenericSort and ns.S.sorts and ns.S.sorts[t] then
        local ok, sorted = pcall(UI.GenericSort, t, list)
        if ok and sorted then return sorted end
    end
    return list
end
ListForRaw = function(t)
    if t == "BAGS" then return ns.items
    elseif t == "DEALS" then return FilteredDeals()
    elseif t == "MOVERS" then return ns.movers or {}
    elseif t == "SMELT" then
        local ok, list = pcall(ns.SmeltList)
        return ok and list or {}
    elseif t == "CRAFT" then
        local ok, list = pcall(ns.CraftList)
        return ok and SortedCraft(list) or {}
    elseif ns.extraTabs[t] then
        local ok, list = pcall(ns.extraTabs[t].list)
        return ok and list or {}
    end
    return {}
end

local KIND_TEXT = {
    VENDOR   = "|cff40ff40To vendor|r",
    FLIP     = "|cffffd100Flip|r",
    DIP      = "|cff40c0ffDip|r",
    MERCHANT = "|cffff80ffFrom vendor|r",
}
local KIND_HELP = {
    VENDOR   = "AH to vendor: listed below what a vendor pays.",
    FLIP     = "Flip: cheap listings well under the next seller's price.",
    DIP      = "Dip: well below its usual price over recent days.",
    MERCHANT = "Vendor to AH: a merchant sells it for less than the AH pays.",
}

-- Items the client hasn't cached yet have no name at first. Look them up live every
-- time we draw, ask the game to load them, and refresh when the data arrives.
local requested = {}
-- 2.28.0: once we know an item's name, link or icon we keep it for the session. The game can
-- answer "not loaded" again for an item it showed a moment ago, which made icons flip between
-- the question mark and the real icon on every refresh. Ask the game to load an item only once.
local known = {}
local asked = {}
local function Ask(itemID)
    if asked[itemID] then return end
    asked[itemID] = true
    requested[itemID] = true
    if C_Item.RequestLoadItemDataByID then C_Item.RequestLoadItemDataByID(itemID) end
end
local function IconOf(itemID)
    local k = known[itemID]
    if k and k.icon then return k.icon end
    local icon = C_Item.GetItemIconByID and C_Item.GetItemIconByID(itemID)
    if not icon and C_Item.GetItemInfoInstant then icon = select(5, C_Item.GetItemInfoInstant(itemID)) end
    if icon and icon ~= 134400 then
        known[itemID] = known[itemID] or {}
        known[itemID].icon = icon
    end
    return icon
end
local function LookUp(itemID)
    if not itemID then return end
    local k = known[itemID]
    if k and k.link then return k.name, k.link, k.icon or IconOf(itemID) end
    local name, link, _, _, _, _, _, _, _, icon = C_Item.GetItemInfo(itemID)
    if name then
        ns.db.names = ns.db.names or {}
        ns.db.names[itemID] = name
        known[itemID] = known[itemID] or {}
        local kk = known[itemID]
        kk.name, kk.link = name, link
        if icon and icon ~= 134400 then kk.icon = icon end
        return name, link, kk.icon or IconOf(itemID)
    end
    Ask(itemID)
    -- Fallback 1: the auction house's own item info (what the Buy tab uses)
    if C_AuctionHouse and C_AuctionHouse.GetItemKeyInfo then
        local ok, info = pcall(C_AuctionHouse.GetItemKeyInfo, C_AuctionHouse.MakeItemKey(itemID))
        if ok and info and info.itemName then
            ns.db.names = ns.db.names or {}
            ns.db.names[itemID] = info.itemName
            local color = info.quality and ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[info.quality]
            local label = color and (color.hex .. info.itemName .. "|r") or info.itemName
            return label, nil, info.iconFileID or IconOf(itemID)
        end
    end
    -- Fallback 2: a name we saw before
    local saved = ns.db.names and ns.db.names[itemID]
    if saved then return saved, nil, IconOf(itemID) end
    return nil, nil, IconOf(itemID)
end

-- 2.28.0: an item's name for any text: its link, else its name, else "Loading..." - never "item 1234"
function ns.ItemName(itemID, fallback)
    if not itemID then return fallback or "?" end
    local n, l = LookUp(itemID)
    return l or n or fallback or "|cff808080Loading...|r"
end
function ns.ItemIcon(itemID) return itemID and select(3, LookUp(itemID)) or nil end

local function ItemLabel(link, name, itemID)
    if link then return link end
    local n, l = LookUp(itemID)
    if l then return l end
    if n or name then return n or name end
    return "|cff808080Loading item...|r"
end

-- Patches a deal / mover / bag record in place once its data has loaded
local function Resolve(d)
    if not d or (d.link and d.icon) then return d end
    local n, l, icon = LookUp(d.itemID)
    d.name = d.name or n
    d.link = d.link or l
    d.icon = d.icon or icon or (d.itemID and C_Item.GetItemIconByID and C_Item.GetItemIconByID(d.itemID))
    return d
end

local function ShowItemTooltip(d)
    if d.link then GameTooltip:SetHyperlink(d.link)
    elseif d.itemID then GameTooltip:SetItemByID(d.itemID)
    else GameTooltip:SetText(ItemLabel(nil, d.name, d.itemID)) end
end

------------------------------------------------------------------------
-- Construction
------------------------------------------------------------------------
local function MakeButton(parent, text, w, onClick, kind)
    return ns.Skin.Button(parent, text, kind or "secondary", w, 24, onClick)
end

BuildHeader = function()
    local cols = ColsFor(tab)
    local sum = 0
    for _, c in ipairs(cols) do sum = sum + c.w end
    local def = ns.extraTabs[tab]
    local k = (sum > 0) and math.max(0.5, (frame:GetWidth() - 36 - (def and def.listLeft or 0)) / sum) or 1
    local x = 0
    for i = 1, 9 do
        local h = frame.headers[i]
        local c = cols[i]
        if c then
            h:ClearAllPoints()
            h:SetPoint("TOPLEFT", frame.listTop, "TOPLEFT", x + 4, 0)
            h:SetWidth(c.w * k - 6)
            h:SetJustifyH(c.j)
            local on, desc
            if tab == "CRAFT" then
                local sort = ns.S.craftSort
                on, desc = sort and sort.key == c.key, sort and sort.desc
            else
                local sort = ns.S.sorts and ns.S.sorts[tab]
                on, desc = sort and sort.col == i, sort and sort.desc
            end
            h:SetText((c.title or ""):upper() .. (on and (desc and " v" or " ^") or ""))
            h:Show()
            x = x + c.w * k
        else
            h:Hide()
        end
        if frame.headerBtns then frame.headerBtns[i]:SetShown(c ~= nil and (c.title or "") ~= "" and not TEXT_TABS[tab]) end
    end
    UI.PaintHeaders()
    frame.__hdrHidden = false
    for _, row in ipairs(rows) do
        x = 0
        for i = 1, 9 do
            local fs, c = row.cells[i], cols[i]
            if c then
                fs:ClearAllPoints()
                local pad = (i == 1) and 24 or 4
                fs:SetPoint("LEFT", row, "LEFT", x + pad, 0)
                fs:SetWidth(c.w * k - pad - 2)
                fs:SetJustifyH(c.j)
                fs:Show()
                x = x + c.w * k
            else
                fs:Hide()
            end
        end
    end
end

-- 2.16.0: compact stat chips instead of sentences: { { "LABEL", value, color? }, ... }
function UI.Stats(list)
    local parts = {}
    for _, c in ipairs(list) do
        local v = tostring(c[2] or "")
        if c[3] then v = ns.Skin.Color(c[3], v) end
        parts[#parts + 1] = ("|cff7c838d%s|r  %s"):format(c[1], v)
    end
    return table.concat(parts, "      ")
end

local function RowTooltip(row)
    local d = row.data
    if not d then return end
    if ns.extraTabs[tab] and ns.extraTabs[tab].noTooltip then GameTooltip:Hide(); return end
    GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
    if ns.extraTabs[tab] then
        Resolve(d); ShowItemTooltip(d)
        -- 2.26.1: a row can still hold the last tab's data for a moment after you switch: never error on it
        if ns.extraTabs[tab].tooltip then pcall(ns.extraTabs[tab].tooltip, d) end
        GameTooltip:Show()
        return
    end
    if tab == "CRAFT" then
        local c = d
        local name = ns.ItemName(c.r.out, c.r.name)
        GameTooltip:AddLine(("%s  |cff999999(%s)|r"):format(name, c.r.prof or ""), 1, 0.82, 0)
        GameTooltip:AddLine(ns.CraftAdvice(c), 1, 1, 1, true)
        GameTooltip:AddLine(" ")
        GameTooltip:AddLine(c.kind == "FLIP" and ("Buying materials for %d craft%s:"):format(c.n, c.n == 1 and "" or "s")
            or ("Your materials for %d craft%s:"):format(c.n, c.n == 1 and "" or "s"), 1, 0.82, 0)
        for _, p in ipairs(c.parts or {}) do
            local how = ({ AH = "AH", vendor = "vendor", buy = "buy from vendor", have = "have" })[p.how] or p.how or ""
            GameTooltip:AddDoubleLine(("  %d x %s"):format(p.n, ns.ItemName(p.id)),
                ("%s  %s"):format(how, ns.Money(p.value or 0)), 1, 1, 1, 0.8, 0.8, 0.8)
        end
        if c.product then
            GameTooltip:AddDoubleLine(("Crafted %d sell for (%s)"):format(c.n * c.r.made, c.productVia or "AH"), ns.Money(c.product), 1, 1, 1)
        end
        -- 2.27.0: cost to make right now: only what you're missing
        local toMake, miss, unpriced = ns.CostToMake(c)
        GameTooltip:AddLine(" ")
        local fullCost = ns.RecipeCosts(c.r, (c.n and c.n > 0) and c.n or 1)
        GameTooltip:AddDoubleLine(("Cost to make %d at market (all materials)"):format((c.n and c.n > 0) and c.n or 1), ns.Money(math.floor(fullCost)), 1, 0.82, 0, 1, 1, 1)
        if #miss == 0 then
            GameTooltip:AddLine("Cost to make: nothing - you have every material.", 0.56, 0.88, 0.56)
        else
            GameTooltip:AddDoubleLine("Cost to make (what you're missing)", ns.Money(math.floor(toMake)) .. (unpriced and " +?" or ""), 1, 0.82, 0, 1, 1, 1)
            for _, m in ipairs(miss) do
                GameTooltip:AddDoubleLine(("  %d x %s"):format(m.n, ns.ItemName(m.id)),
                    m.unit and (("%s  %s"):format(m.src == "VENDOR" and "vendor" or "AH", ns.Money(math.floor(m.unit * m.n)))) or "|cffff7070no price yet|r",
                    1, 1, 1, 0.8, 0.8, 0.8)
            end
        end
        if c.kind == "FLIP" then
            local demand = ns.MarketStats(c.r.out)
            GameTooltip:AddLine(demand and ("Sized to what sells in about 2 days (%.1f a day)."):format(demand * 24)
                or "Sell speed not learned yet - start with one. Full scans 15+ min apart teach it.", 0.6, 0.6, 0.6, true)
        end
        GameTooltip:AddLine(("Values are what you'd keep: lowest AH price minus 1c, the %.0f%% cut and likely lost deposits - or the vendor price if higher."):format(ns.S.ahCut * 100), 0.6, 0.6, 0.6, true)
        GameTooltip:AddLine("Click to see its listings.", 0.5, 0.5, 0.5)
        GameTooltip:Show()
        return
    end
    if tab == "SMELT" then
        local c = d
        local oreName = C_Item.GetItemInfo(c.ore) or "Ore"
        local barName = C_Item.GetItemInfo(c.bar) or "Bar"
        GameTooltip:AddLine(oreName .. " -> " .. barName, 1, 0.82, 0)
        GameTooltip:AddLine(ns.SmeltAdvice(c), 1, 1, 1, true)
        GameTooltip:AddLine(" ")
        GameTooltip:AddDoubleLine("Recipe", ("%d ore -> %d bar (%s)"):format(c.ratio, c.out, c.recipe.source), 1, 1, 1, 0.8, 0.8, 0.8)
        if c.sellValue then
            GameTooltip:AddDoubleLine(("Sell %d ore (%s)"):format(c.qty, c.sellVia or "AH"), ns.Money(c.sellValue), 1, 1, 1)
            GameTooltip:AddDoubleLine(("Smelt to %d bars (%s)%s"):format(c.bars, c.barVia or "AH",
                c.left > 0 and (", sell " .. c.left .. " leftover ore") or ""), ns.Money(c.smeltValue), 1, 1, 1)
        end
        GameTooltip:AddLine(("Values are what you'd keep: lowest AH price minus 1c, the %.0f%% cut, and deposits you'd likely lose for how fast it sells - or the vendor price if that's higher."):format(ns.S.ahCut * 100), 0.6, 0.6, 0.6, true)
        if c.perStack then GameTooltip:AddLine("You have none of this ore - compared per 20.", 0.6, 0.6, 0.6, true) end
        GameTooltip:AddLine("Click to see the bar's listings.", 0.5, 0.5, 0.5)
        GameTooltip:Show()
        return
    end
    if tab == "BAGS" then
        Resolve(d); ShowItemTooltip(d)
        local r = d.result
        GameTooltip:AddLine(" ")
        GameTooltip:AddLine("TwizAH breakdown", 0.2, 1, 0.6)
        if r and r.postUnit then
            GameTooltip:AddDoubleLine("Lowest on AH" .. (d.ownLowest and " (yours)" or ""), ns.Money(d.market), 1, 1, 1)
            if d.listedQty then GameTooltip:AddDoubleLine("Listed on AH", tostring(d.listedQty), 1, 1, 1, 1, 1, 1) end
            GameTooltip:AddDoubleLine("Your price x" .. d.qty, ns.Money(r.gross), 1, 1, 1)
            GameTooltip:AddDoubleLine(("AH cut (%.0f%%)"):format(ns.S.ahCut * 100), ns.Money(-r.cut), 1, 1, 1)
            GameTooltip:AddDoubleLine("Take-home if it sells", ns.Money(r.netIfSold), 1, 1, 1)
            GameTooltip:AddLine(" ")
            for dd = 1, 3 do
                local dep = d.deposit and d.deposit[dd]
                local mark = (dd == r.duration) and "|cff40ff40> |r" or "   "
                local pr = (d.rates and d.rates[dd]) or ns.S.sellRate[dd]
                GameTooltip:AddDoubleLine(("%s%s  deposit %s, %d%% sell"):format(mark, ns.DURATION_LABEL[dd],
                    dep and ns.Money(dep) or "?", pr * 100), ns.Money(r.ev[dd]), 1, 1, 1)
            end
            GameTooltip:AddLine("Expected = take-home minus deposits you'd likely lose to expirations.", 0.6, 0.6, 0.6, true)
            local ri = d.rateInfo
            if ri then
                GameTooltip:AddLine(" ")
                GameTooltip:AddDoubleLine("Sell chance from", ri.source, 1, 1, 1, 0.2, 1, 0.6)
                if ri.demand then
                    GameTooltip:AddDoubleLine("Bought per day (cheap listings)", ("%.1f"):format(ri.demand * 24), 1, 1, 1, 1, 1, 1)
                    GameTooltip:AddDoubleLine("Undercut about every",
                        ri.under > 0 and ("%.1f h"):format(1 / ri.under) or "rarely", 1, 1, 1, 1, 1, 1)
                    GameTooltip:AddDoubleLine("Based on", ("%d scan pairs, %.1f h watched"):format(ri.pairs or 0, ri.hours or 0), 1, 1, 1, 0.7, 0.7, 0.7)
                end
                if ri.ownTotal > 0 then
                    GameTooltip:AddDoubleLine("Your past posts", ("%d of %d sold"):format(ri.ownSold, ri.ownTotal), 1, 1, 1, 1, 1, 1)
                end
                if ri.source == "default" then
                    GameTooltip:AddLine("No sales data yet: using starting guesses. Full scans 15+ min apart teach it.", 1, 0.5, 0.25, true)
                end
            end
            GameTooltip:AddLine(" ")
            GameTooltip:AddDoubleLine("Vendor instead", ns.Money(r.vendorTotal), 1, 1, 1)
            GameTooltip:AddDoubleLine("AH advantage", ns.Money(r.gain), 1, 1, 1)
            if r.depositEstimated then
                GameTooltip:AddLine("Deposit not reported by the game - using fallback.", 1, 0.5, 0.25, true)
            end
        elseif d.noListings then
            GameTooltip:AddLine("No one else is selling this. Price it yourself in the Sell tab -", 0.6, 0.8, 1, true)
            GameTooltip:AddLine("you set the market.", 0.6, 0.8, 1, true)
            if r then GameTooltip:AddDoubleLine("Vendor value", ns.Money(r.vendorTotal), 1, 1, 1) end
        else
            GameTooltip:AddLine("Waiting for AH data...", 0.6, 0.6, 0.6)
        end
        GameTooltip:AddLine(" ")
        GameTooltip:AddLine("Click to select, double-click to post.", 0.5, 0.5, 0.5)
    elseif tab == "MOVERS" then
        Resolve(d); ShowItemTooltip(d)
        GameTooltip:AddLine(" ")
        if d.change > 0 then
            GameTooltip:AddLine("Rising: if you hold some, now is a good time to list.", 0.2, 1, 0.6, true)
        else
            GameTooltip:AddLine("Falling: hold off selling, or buy if you think it rebounds.", 1, 0.5, 0.25, true)
        end
        GameTooltip:AddLine("Click to see its listings.", 0.5, 0.5, 0.5)
    else
        Resolve(d); ShowItemTooltip(d)
        GameTooltip:AddLine(" ")
        if d.kind == "BID" then
            GameTooltip:AddLine("Extremely low bid", 0.2, 1, 0.6)
            GameTooltip:AddDoubleLine("Bid to place now", ns.Money(d.bid), 1, 1, 1)
            if d.buyout and d.buyout > 0 then GameTooltip:AddDoubleLine("Its buyout", ns.Money(d.buyout), 1, 1, 1) end
            GameTooltip:AddDoubleLine("Vendor pays", ns.Money(d.vendorValue), 1, 1, 1)
            if d.relist then
                GameTooltip:AddDoubleLine(("Relist at %s (%s, %.0f%% sell)"):format(ns.Money(d.relist.unit),
                    ns.DURATION_LABEL[d.relist.d], d.relist.p * 100), ns.Money(d.relist.ev), 1, 1, 1)
            end
            GameTooltip:AddDoubleLine("Profit if you win", ns.Money(d.profit), 1, 1, 1)
            GameTooltip:AddDoubleLine("Then sell it to", d.sellVia == "vendor" and "a vendor" or "the AH", 1, 1, 1, 1, 1, 1)
            local ENDS = { [0] = "in under 30 minutes - best snipe", [1] = "within 2 hours", [2] = "within 12 hours", [3] = "in more than 12 hours" }
            if ENDS[d.timeLeft] then GameTooltip:AddDoubleLine("Ends", ENDS[d.timeLeft], 1, 1, 1, 1, 1, 1) end
            GameTooltip:AddLine(" ")
            if d.conf == "SAFE" then
                GameTooltip:AddLine("Safe: even selling to a vendor beats the bid.", 0.25, 1, 0.25, true)
            elseif d.conf == "HIGH" then
                GameTooltip:AddLine("High: sell speed is learned and it moves; relisting should pay.", 0.5, 1, 0.5, true)
            else
                GameTooltip:AddLine("Unknown: sell speed not learned yet. Riskier.", 1, 0.8, 0.2, true)
            end
            GameTooltip:AddLine((d.hasBids and "Someone has already bid - expect competition. " or "No bids yet. ")
                .. "You only win if you're the top bidder when it ends; bids with little time left are the best snipes. Your gold comes back if you're outbid.", 0.7, 0.7, 0.7, true)
            GameTooltip:AddLine("Click to find it in the Buy tab, then bid there.", 0.5, 0.5, 0.5)
            GameTooltip:Show()
            return
        end
        GameTooltip:AddLine(KIND_HELP[d.kind] or "", 0.2, 1, 0.6, true)
        if d.plan then GameTooltip:AddLine(d.plan, 1, 1, 1, true) end
        GameTooltip:AddLine(" ")
        GameTooltip:AddDoubleLine("Cost", ns.Money(d.cost), 1, 1, 1)
        GameTooltip:AddDoubleLine("Expected profit", ns.Money(d.profit), 1, 1, 1)
        if d.deposit then
            GameTooltip:AddDoubleLine("Relist deposit (" .. ns.DURATION_LABEL[d.duration] .. ")", ns.Money(d.deposit), 1, 1, 1)
            GameTooltip:AddLine(("Profit is after the %.0f%% cut and the deposits you'd expect to lose to expirations."):format(ns.S.ahCut * 100), 0.6, 0.6, 0.6, true)
        end
        local ch = ns.ClearHours(d)
        if ch and ch > 0 then
            GameTooltip:AddDoubleLine("Expected to sell out in", ch < 1 and "under an hour" or ("about %d h"):format(ch + 0.5), 1, 1, 1, 1, 1, 1)
        end
        if d.kind ~= "VENDOR" and not d.known then
            GameTooltip:AddLine("Sell speed not learned yet: buy amount capped at 20. Do two full scans 15+ min apart.", 1, 0.5, 0.25, true)
        elseif d.speed and d.kind ~= "VENDOR" then
            GameTooltip:AddLine(("Buy amount sized to what sells in about 48h (%.1f a day)."):format(d.speed * 24), 0.6, 0.6, 0.6, true)
        end
        GameTooltip:AddLine("Click to see its listings.", 0.5, 0.5, 0.5)
    end
    GameTooltip:Show()
end

local function SearchAHFor(d)
    local name = d.name or (d.itemID and C_Item.GetItemInfo(d.itemID))
    if not name then ns.Print("Item data still loading - try again in a second."); return end
    local bar = AuctionHouseFrame and AuctionHouseFrame.SearchBar
    if bar and bar.SearchBox then
        if AuctionHouseFrame.SetDisplayMode and AuctionHouseFrameDisplayMode then
            pcall(AuctionHouseFrame.SetDisplayMode, AuctionHouseFrame, AuctionHouseFrameDisplayMode.Buy)
        end
        bar.SearchBox:SetText(name)
        if bar.StartSearch then pcall(bar.StartSearch, bar) end
    end
end
-- 2.18.0: while TwizAH stands in for the AH, a click opens TwizAH's own item page (listings + Buy).
-- Only the "Default AH" button goes back to the game's window.
ns.SearchAHFor = function(d)
    if ns.ahView == "TWIZ" and ns.OpenItemPage then
        local id = d.itemID or d.id or (d.link and C_Item.GetItemInfoInstant(d.link))
        if not id and d.name and C_Item.GetItemInfoInstant then id = C_Item.GetItemInfoInstant(d.name) end
        if id then
            ns.OpenItemPage({ itemID = id, link = d.link, icon = d.icon, note = d.note })
        else
            ns.Print("Item data still loading - try again in a second.")
        end
        return
    end
    return SearchAHFor(d)
end

function UI.MakeRow(i)
        local row = CreateFrame("Button", nil, frame)
        row:SetHeight(ROW_H)
        row:SetPoint("TOPLEFT", frame.listTop, "TOPLEFT", 0, -16 - (i - 1) * ROW_H)
        row:SetPoint("RIGHT", frame, "RIGHT", -12, 0)
        row:RegisterForClicks("LeftButtonUp")
        local hl = row:CreateTexture(nil, "HIGHLIGHT")
        hl:SetAllPoints(); hl:SetColorTexture(0.94, 0.77, 0.36, 0.09)   -- 2.17.0: gold hover
        row.sel = row:CreateTexture(nil, "BACKGROUND")
        row.sel:SetAllPoints(); row.sel:SetColorTexture(0.94, 0.77, 0.36, 0.12); row.sel:Hide()
        local line = row:CreateTexture(nil, "BACKGROUND", nil, -1)
        line:SetPoint("BOTTOMLEFT"); line:SetPoint("BOTTOMRIGHT"); line:SetHeight(1)
        line:SetColorTexture(0.137, 0.153, 0.180, 0.6)
        -- 2.16.0: soft zebra stripes instead of heavy lines
        local stripe = row:CreateTexture(nil, "BACKGROUND", nil, -2)
        stripe:SetAllPoints(); stripe:SetColorTexture(0.49, 0.77, 1.00, (i % 2 == 0) and 0.03 or 0)   -- 2.17.0: cool tint
        row.icon = row:CreateTexture(nil, "ARTWORK")
        row.icon:SetSize(18, 18); row.icon:SetPoint("LEFT", 2, 0)
        row.qborder = ns.Skin.QualityBorder(row, row.icon)   -- 2.14.0: rarity color around the icon
        row.cells = {}
        for c = 1, 9 do
            local fs = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
            fs:SetWordWrap(false)
            row.cells[c] = fs
        end
        row:SetScript("OnEnter", RowTooltip)
        row:SetScript("OnLeave", GameTooltip_Hide)
        row:SetScript("OnClick", function(self)
            if not self.data then return end
            if tab == "BAGS" then
                selected = self.data
                UI.Refresh()
            elseif ns.extraTabs[tab] and ns.extraTabs[tab].onClick then
                ns.extraTabs[tab].onClick(self.data)
            elseif tab == "CRAFT" and not IsShiftKeyDown() then
                ns.ToggleCraftPick(self.data)       -- 2.9.0: pick crafts for Buy Supplies (shift-click searches the AH)
            elseif ns.ahOpen then
                if tab == "SMELT" then ns.SearchAHFor({ itemID = self.data.bar })
                elseif tab == "CRAFT" and not IsShiftKeyDown() then ns.ToggleCraftPick(self.data)
                elseif tab == "CRAFT" then ns.SearchAHFor({ itemID = self.data.r.out })
                else ns.SearchAHFor(self.data) end
            end
        end)
        row:SetScript("OnDoubleClick", function(self)
            if tab == "BAGS" and self.data and not self.data.posted then ns.Post(self.data) end
        end)
        return row
end
local function CreateRows()
    for i = 1, ROWS do rows[i] = UI.MakeRow(i) end
end
function UI.Rows() return rows end

-- size-dependent bits: how many rows fit, widths of the text and filter bar
local TOP = 28   -- 2.15.0: the tabs have their own row under the title; everything below moves down this much
local function Layout()
    if not frame then return end
    local xdef = ns.extraTabs[tab]
    local top = ((tab == "DEALS") and 92 or 64) + TOP + (xdef and xdef.listDown or 0)
    visible = math.max(3, math.min(ROWS, math.floor((frame:GetHeight() - top - 16 - 60) / ROW_H)))
    frame.filterBar:SetWidth(frame:GetWidth() - 24)
    frame.text:SetWidth(frame:GetWidth() - 36)
    BuildHeader()
end

local function SetTab(t)
    tab = t; offset = 0
    for _, row in ipairs(rows) do row.data = nil end   -- 2.26.1: no hovering the last tab's rows
    frame.listTop:ClearAllPoints()
    local xdef = ns.extraTabs[t]
    frame.listTop:SetPoint("TOPLEFT", 12 + (xdef and xdef.listLeft or 0), (t == "DEALS" and -92 or -64) - TOP - (xdef and xdef.listDown or 0))
    if ns.ItemPageShown and ns.ItemPageShown() then ns.CloseItemPage() end
    frame.filterBar:SetShown(t == "DEALS")
    frame.tabBar:Select(t)
    frame.text:SetShown(TEXT_TABS[t] or false)
    -- 2.25.0: posting is always a direct button: the game blocked posts picked from the dropdown menu
    frame.postBest:Hide()
    frame.postSel:SetShown(t == "BAGS"); frame.postMarg:SetShown(t == "BAGS")
    frame.postMore:Hide()
    frame.postAll:SetShown(t == "BAGS")
    frame.scanBags:SetShown(t == "BAGS")
    frame.fullScan:SetShown(t == "DEALS" or t == "MOVERS" or t == "BRIEF" or t == "SMELT" or t == "CRAFT")
    frame.lowBids:SetShown(t == "DEALS")
    frame.buySel:SetShown(t == "CRAFT")
    for key, def in pairs(ns.extraTabs) do
        for _, b in ipairs(def.__buttons or {}) do b:SetShown(key == t) end
        for _, w in ipairs(def.__widgets or {}) do w:SetShown(key == t) end
        if key == t and def.onShow then pcall(def.onShow) end
    end
    frame.cancelBuy:SetShown(t == "CRAFT")
    Layout()
    UI.Refresh()
end

local function Create()
    frame = CreateFrame("Frame", "TwizAHFrame", UIParent, "BackdropTemplate")
    frame:SetSize(WIDTH, HEIGHT)
    frame:SetFrameStrata("HIGH")
    ns.Skin.Panel(frame)
    -- 2.17.0: a little life - a warm gold-to-blue glow across the header, fading down
    local glow = frame:CreateTexture(nil, "BACKGROUND", nil, 1)
    glow:SetPoint("TOPLEFT", 4, -4); glow:SetPoint("TOPRIGHT", -4, -4); glow:SetHeight(66)
    glow:SetColorTexture(1, 1, 1, 1)
    if glow.SetGradient and CreateColor then
        pcall(glow.SetGradient, glow, "HORIZONTAL", CreateColor(0.94, 0.77, 0.36, 0.20), CreateColor(0.49, 0.77, 1.00, 0.12))
    else
        glow:SetColorTexture(0.94, 0.77, 0.36, 0.10)
    end
    local fade = frame:CreateTexture(nil, "BACKGROUND", nil, 2)
    fade:SetPoint("TOPLEFT", glow, "BOTTOMLEFT"); fade:SetPoint("TOPRIGHT", glow, "BOTTOMRIGHT"); fade:SetHeight(40)
    fade:SetColorTexture(1, 1, 1, 1)
    if fade.SetGradient and CreateColor then
        pcall(fade.SetGradient, fade, "VERTICAL", CreateColor(0.94, 0.77, 0.36, 0), CreateColor(0.70, 0.75, 0.80, 0.05))
    else
        fade:SetColorTexture(0, 0, 0, 0)
    end
    frame.glow = glow
    frame:SetMovable(true); frame:EnableMouse(true); frame:SetClampedToScreen(true)
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", frame.StartMoving)
    frame:SetScript("OnDragStop", frame.StopMovingOrSizing)
    frame:Hide()

    frame.title = ns.Skin.Text(frame, "title")
    frame.title:SetPoint("TOPLEFT", 14, -14)
    frame.title:SetText("|cfff0c45cTwiz|r|cff7cc4ffAH|r")   -- 2.17.0: two-tone name
    -- 2.18.0: your gold, and what your auctions bring in after the AH cut
    frame.gold = CreateFrame("Button", nil, frame)
    frame.gold:SetPoint("LEFT", frame.title, "RIGHT", 18, 0); frame.gold:SetHeight(18)
    frame.gold.text = ns.Skin.Text(frame.gold, "small"); frame.gold.text:SetPoint("LEFT"); frame.gold.text:SetPoint("RIGHT")
    frame.gold:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
        GameTooltip:SetText("Gold")
        GameTooltip:AddDoubleLine("On this character", ns.Money(GetMoney()), 1, 1, 1, 1, 1, 1)
        local net, gross, n, old
        if ns.OwnedWorth then net, gross, n, old = ns.OwnedWorth() end
        if net then
            GameTooltip:AddDoubleLine(("%d auction%s at buyout"):format(n, n == 1 and "" or "s"), ns.Money(gross), 0.8, 0.8, 0.8, 0.8, 0.8, 0.8)
            GameTooltip:AddDoubleLine("AH cut (5%)", "-" .. ns.Money(gross - net), 0.8, 0.8, 0.8, 1, 0.45, 0.45)
            GameTooltip:AddDoubleLine("If they all sell", ns.Money(net), 0.56, 0.88, 0.56, 0.56, 0.88, 0.56)
            GameTooltip:AddDoubleLine("Gold + auctions", ns.Money(GetMoney() + net), 0.94, 0.77, 0.36, 0.94, 0.77, 0.36)
            GameTooltip:AddLine("Deposits were paid when you posted and come back when an item sells.", 0.6, 0.6, 0.6, true)
            if old then GameTooltip:AddLine("From the last time the AH was open.", 0.6, 0.6, 0.6, true) end
        else
            GameTooltip:AddLine("Open the AH once to count your auctions.", 0.6, 0.6, 0.6, true)
        end
        GameTooltip:Show()
    end)
    frame.gold:SetScript("OnLeave", GameTooltip_Hide)

    -- 2.13.0: when TwizAH stands in for the AH window, closing it closes the AH
    local close = ns.Skin.IconButton(frame, "x", "Close", function()
        if ns.ahOpen and ns.ahView == "TWIZ" and ns.CloseAH then ns.CloseAH() else frame:Hide() end
    end)
    close:SetPoint("TOPRIGHT", -8, -8)
    frame.closeBtn = close
    -- 2.13.0: switch to the game's own AH window
    frame.toDefault = ns.Skin.Button(frame, "Default AH", nil, 92, 22, function() if ns.ShowDefaultAH then ns.ShowDefaultAH() end end)
    frame.toDefault:SetPoint("RIGHT", close, "LEFT", -34, 0)   -- room for the ? button
    frame.gold:SetPoint("RIGHT", close, "LEFT", -136, 0)   -- 2.21.0: stops before Default AH and ?
    frame.toDefault:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
        GameTooltip:SetText("Switch to the game's Auction House window")
        GameTooltip:AddLine("Its TwizAH button (top right) brings you back.", 0.7, 0.7, 0.7, true)
        GameTooltip:Show()
    end)
    frame.toDefault:SetScript("OnLeave", GameTooltip_Hide)
    frame.toDefault:Hide()

    -- 2.15.0: every tab on one row of its own (no "More +" dropdown)
    local items = {}
    for _, k in ipairs(MAIN_TABS) do items[#items + 1] = { k, TabLabel(k) } end
    for _, k in ipairs(MORE_TABS) do items[#items + 1] = { k, TabLabel(k) } end
    frame.tabBar = ns.Skin.Segmented(frame, items, function(k) SetTab(k) end, 26)
    frame.tabBar:SetPoint("TOPLEFT", 12, -36)
    -- 2.17.0: a thin gold line under the tabs
    local under = frame:CreateTexture(nil, "ARTWORK")
    under:SetPoint("TOPLEFT", frame.tabBar, "BOTTOMLEFT", 0, -4); under:SetPoint("RIGHT", frame, "RIGHT", -12, 0); under:SetHeight(1)
    under:SetColorTexture(1, 1, 1, 1)
    if under.SetGradient and CreateColor then
        pcall(under.SetGradient, under, "HORIZONTAL", CreateColor(0.94, 0.77, 0.36, 0.65), CreateColor(0.49, 0.77, 1.00, 0.05))
    else under:SetColorTexture(0.94, 0.77, 0.36, 0.4) end
    frame.helpBtn = ns.Skin.IconButton(frame, "?", "Settings help (/dw help)", function() SlashCmdList.DEPOSITWISE("help") end)
    frame.helpBtn:SetPoint("RIGHT", close, "LEFT", -4, 0)
    frame.tabs = {} -- old name kept for anything that still looks
    for _, b in ipairs(frame.tabBar.buttons) do frame.tabs[b.key] = b end

    frame.summary = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    frame.summary:SetPoint("TOPLEFT", 14, -42 - TOP)
    frame.summary:SetPoint("RIGHT", -14, 0)
    frame.summary:SetJustifyH("LEFT")

    frame.listTop = CreateFrame("Frame", nil, frame)
    frame.listTop:SetPoint("TOPLEFT", 12, -64 - TOP)
    frame.listTop:SetSize(1, 1)

    -- category filter bar (Deals tab)
    frame.filterBar = CreateFrame("Frame", nil, frame)
    frame.filterBar:SetPoint("TOPLEFT", 12, -60 - TOP)
    frame.filterBar:SetSize(WIDTH - 24, 24)
    frame.filterButtons = {}
    local prevF
    for _, c in ipairs(ns.CATEGORIES) do
        local label = c.short or c.label
        local b = ns.Skin.Button(frame.filterBar, label, "seg", math.max(32, #label * 6 + 10), 20)   -- 2.21.0: fits at the narrowest window
        if prevF then b:SetPoint("LEFT", prevF, "RIGHT", 2, 0) else b:SetPoint("LEFT", 0, 0) end
        b:SetScript("OnClick", function() ns.S.dealFilter = c.key; offset = 0; UI.Refresh() end)
        frame.filterButtons[c.key] = b
        prevF = b
    end
    frame.quick = CreateFrame("CheckButton", nil, frame.filterBar, "UICheckButtonTemplate")
    frame.quick:SetSize(22, 22)
    frame.quick:SetPoint("LEFT", prevF, "RIGHT", 6, 0)
    frame.quick.label = frame.quick:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    frame.quick.label:SetPoint("LEFT", frame.quick, "RIGHT", 0, 1)
    frame.quick.label:SetText("Quick flips")
    frame.quick:SetScript("OnClick", function(self) ns.S.quickOnly = self:GetChecked() and true or false; offset = 0; UI.Refresh() end)
    frame.quick:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetText("Quick flips")
        GameTooltip:AddLine("Only deals that turn around fast: vendor flips (instant), or relists the learned sell rate says will clear within about 24 hours.", 1, 1, 1, true)
        GameTooltip:AddLine("Items with no learned sell rate are hidden while this is on.", 0.7, 0.7, 0.7, true)
        GameTooltip:Show()
    end)
    frame.quick:SetScript("OnLeave", GameTooltip_Hide)

    frame.headers = {}
    frame.headerBtns = {}
    for i = 1, 9 do
        local h = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        h:SetTextColor(unpack(ns.Skin.C.faint))
        frame.headers[i] = h
        -- 2.12.0: click a Craft column title to sort by it
        local b = CreateFrame("Button", nil, frame)
        b:SetPoint("TOPLEFT", h, "TOPLEFT", -2, 3)
        b:SetPoint("BOTTOMRIGHT", h, "BOTTOMRIGHT", 2, -3)
        b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
        b:SetScript("OnClick", function(_, button) UI.SortBy(i, button) end)
        b:SetScript("OnEnter", function(self)
            local c = ColsFor(tab)[i]
            GameTooltip:SetOwner(self, "ANCHOR_TOP")
            GameTooltip:SetText("Sort by " .. (c and c.title or "this column"))
            GameTooltip:AddLine("Click again to reverse. Right-click: back to the usual order.", 0.7, 0.7, 0.7, true)
            GameTooltip:Show()
            h:SetTextColor(1, 1, 1)
        end)
        b:SetScript("OnLeave", function() GameTooltip:Hide(); UI.PaintHeaders() end)
        b:Hide()
        frame.headerBtns[i] = b
    end
    CreateRows()

    frame.text = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    frame.text:SetPoint("TOPLEFT", frame.listTop, "TOPLEFT", 4, 0)
    frame.text:SetWidth(WIDTH - 36)
    frame.text:SetJustifyH("LEFT"); frame.text:SetJustifyV("TOP")
    frame.text:SetSpacing(6)

    frame:EnableMouseWheel(true)
    frame:SetScript("OnMouseWheel", function(_, delta)
        local n = #ListFor(tab)
        offset = math.max(0, math.min(math.max(0, n - visible), offset - delta * 3))
        UI.Refresh()
    end)

    -- Page buttons: shown whenever a list has more items than fit in the window
    local function PageInfo()
        local n = #ListFor(tab)
        local pages = math.max(1, math.ceil(n / math.max(1, visible)))
        return n, pages
    end
    frame.pager = CreateFrame("Frame", nil, frame)
    frame.pager:SetSize(130, 24)
    frame.pager:SetPoint("BOTTOMRIGHT", -26, 12)   -- 2.21.0: clear of the resize grip
    frame.pagePrev = MakeButton(frame.pager, "<", 28, function()
        offset = math.max(0, offset - visible); UI.Refresh()
    end)
    frame.pagePrev:SetPoint("LEFT", 0, 0)
    frame.pageNext = MakeButton(frame.pager, ">", 28, function()
        local _, pages = PageInfo()
        offset = math.min(offset + visible, (pages - 1) * visible); UI.Refresh()
    end)
    frame.pageNext:SetPoint("RIGHT", 0, 0)
    frame.pageText = frame.pager:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    frame.pageText:SetPoint("CENTER", 0, 0)
    frame.PageInfo = PageInfo

    frame.status = frame:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    frame.status:SetPoint("BOTTOMLEFT", 14, 44)
    frame.status:SetPoint("RIGHT", frame, "RIGHT", -14, 0)
    frame.status:SetJustifyH("LEFT")

    frame.scanBags = MakeButton(frame, "Rescan", 80, function() ns.StartBagScan() end)
    frame.postBest = MakeButton(frame, "Post Next Best", 120, function() ns.PostNextBest() end)
    frame.postBest:SetPoint("LEFT", frame.scanBags, "RIGHT", 6, 0)
    frame.postSel = MakeButton(frame, "Post Selected", 100, function()
        if selected and not selected.posted then ns.Post(selected) else ns.Print("Select an item first.") end
    end)
    frame.postSel:SetPoint("LEFT", frame.scanBags, "RIGHT", 6, 0)
    frame.postMarg = MakeButton(frame, "Post Marginal", 122, function() ns.PostNextMarginal() end)
    frame.postMarg:SetPoint("LEFT", frame.postSel, "RIGHT", 6, 0)
    frame.postMarg:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetText("Post Marginal")
        GameTooltip:AddLine("Posts the next item that beats the vendor but by less than your minimum gain. Only items that still turn a profit.", 1, 1, 1, true)
        GameTooltip:AddLine("The game allows one post per click - keep clicking, or bind a key in Options > Keybindings > AddOns > TwizAH.", 0.7, 0.7, 0.7, true)
        GameTooltip:Show()
    end)
    frame.postMarg:SetScript("OnLeave", GameTooltip_Hide)
    frame.postAll = MakeButton(frame, "Post All", 124, function() ns.PostAll() end, "primary")
    frame.postAll:SetPoint("BOTTOMLEFT", 12, 12)
    frame.scanBags:SetPoint("LEFT", frame.postAll, "RIGHT", 6, 0)
    frame.postMore = ns.Skin.Button(frame, "Post one...", "secondary", 96, 24)
    frame.postMore:SetPoint("LEFT", frame.scanBags, "RIGHT", 6, 0)
    ns.Skin.Menu(frame.postMore, function()
        local mq = #ns.MarginalQueue()
        return {
            { "Post next best", function() ns.PostNextBest() end },
            { "Post selected", function()
                if selected and not selected.posted then ns.Post(selected) else ns.Print("Select an item first.") end
            end, nil, not (selected and not selected.posted) },
            { ("Post marginal (%d)"):format(mq), function() ns.PostNextMarginal() end, nil, mq == 0 },
        }
    end)
    frame.postAll:EnableMouseWheel(true)
    frame.postAll:SetScript("OnMouseWheel", function() ns.PostAll() end)
    frame.postAll:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetText("Post All")
        GameTooltip:AddLine("Works down everything in your bags worth posting: the best items first, then the marginal ones that still turn a profit. Skips items that are worth more at a vendor, quest items and tools.", 1, 1, 1, true)
        GameTooltip:AddLine("Fastest: spin your mouse wheel - each notch posts the next item. The game needs a real click, key or wheel notch for every post, so fully automatic posting isn't possible.", 0.4, 1, 0.4, true)
        GameTooltip:Show()
    end)
    frame.postAll:SetScript("OnLeave", GameTooltip_Hide)
    frame.fullScan = MakeButton(frame, "Full AH Scan", 110, function() ns.StartFullScan() end)
    frame.fullScan:SetPoint("BOTTOMLEFT", 12, 12)
    frame.lowBids = MakeButton(frame, "Low Bids", 130, function()
        ns.dealView = (ns.dealView == "BIDS") and "BUYOUT" or "BIDS"
        offset = 0; BuildHeader(); UI.Refresh()
    end)
    frame.lowBids:SetPoint("LEFT", frame.fullScan, "RIGHT", 6, 0)
    frame.lowBids:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetText("Low Bids")
        GameTooltip:AddLine(("Auctions whose next bid is at most %d%% of what the item is worth - vendor value or what you'd net relisting it - and that are safe or likely to pay off."):format(ns.S.bidMaxPct * 100), 1, 1, 1, true)
        GameTooltip:AddLine("Click again to go back to buyout deals.", 0.7, 0.7, 0.7)
        GameTooltip:Show()
    end)
    frame.lowBids:SetScript("OnLeave", GameTooltip_Hide)

    -- 2.9.0: Buy Supplies = only the crafts you picked (click rows). There's no "buy everything" button.
    frame.buySel = MakeButton(frame, "Buy Supplies", 210, function() ns.BuySupplies() end, "primary")
    frame.buySel:SetPoint("LEFT", frame.fullScan, "RIGHT", 6, 0)
    frame.buySel:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetText("Buy Supplies")
        GameTooltip:AddLine("Buys only what the crafts you picked are missing, minus what's already in your bags, bank and mailbox.", 1, 1, 1, true)
        GameTooltip:AddLine("Click a row to pick it (a check mark shows); click again to unpick. Shift-click a row to see its listings.", 0.7, 0.7, 0.7, true)
        GameTooltip:AddLine("Two clicks per reagent: one gets the price, one confirms. A red price means over 1.5x its usual market price.", 0.7, 0.7, 0.7, true)
        local ah, ahCost, vend, vendCost = ns.SupplySummary("picked")
        GameTooltip:AddLine(" ")
        GameTooltip:AddDoubleLine(("Picked crafts: %d"):format(ns.CraftPickCount()), "", 1, 1, 1)
        GameTooltip:AddDoubleLine(("From the AH (%d)"):format(ah), ns.Money(ahCost), 1, 1, 1)
        GameTooltip:AddDoubleLine(("From vendors (%d)"):format(vend), ns.Money(vendCost), 1, 1, 1)
        GameTooltip:Show()
    end)
    frame.buySel:SetScript("OnLeave", GameTooltip_Hide)
    frame.cancelBuy = MakeButton(frame, "Cancel", 70, function() ns.CancelSupplyPurchase() end)
    frame.cancelBuy:SetPoint("LEFT", frame.buySel, "RIGHT", 6, 0)

    for _, def in pairs(ns.extraTabs) do
        def.__buttons = {}
        local prevB
        for _, bd in ipairs(def.buttons or {}) do
            local b = MakeButton(frame, bd.text, bd.width or 120, function() bd.onClick(); UI.Refresh() end, bd.kind)
            if prevB then b:SetPoint("LEFT", prevB, "RIGHT", 6, 0) else b:SetPoint("BOTTOMLEFT", 12, 12) end
            if bd.tooltip then
                b:SetScript("OnEnter", function(self)
                    GameTooltip:SetOwner(self, "ANCHOR_TOP")
                    bd.tooltip()
                    GameTooltip:Show()
                end)
                b:SetScript("OnLeave", GameTooltip_Hide)
            end
            b.def = bd
            b:Hide()
            def.__buttons[#def.__buttons + 1] = b
            prevB = b
        end
        def.__widgets = {}
        if def.build then
            local ok, ws = pcall(def.build, frame, prevB)
            if ok and type(ws) == "table" then
                def.__widgets = ws
                for _, w in ipairs(ws) do w:Hide() end
            elseif not ok then ns.Print("tab error: " .. tostring(ws)) end
        end
    end


    local resizing
    ns.resetSize = ns.MakeResizable(frame, ns.S, {
        minW = 696, minH = 420,   -- below this the tab bar and filters can't fit
        maxW = 1600, maxH = 1100, defaultW = WIDTH, defaultH = HEIGHT,
        onResize = function()
            if resizing then return end
            resizing = true; Layout(); UI.Refresh(); resizing = false
        end })
    SetTab("SEARCH")
end

------------------------------------------------------------------------
-- Refresh
------------------------------------------------------------------------
-- the item a row is about (ID or link), for its rarity border
RowItem = function(t, d)
    if type(d) ~= "table" then return nil end
    if t == "CRAFT" and d.r then return d.r.out end
    if t == "SMELT" then return d.bar or d.itemID end
    if d.kind == "BID" and d.itemID then return d.itemID end
    return d.link or d.itemID
end

local function FillBagRow(row, it)
    Resolve(it)
    local r = it.result or {}
    local verdict = it.posted and "POSTED" or r.verdict or "NOPRICE"
    row.icon:SetTexture(it.icon)
    local c = row.cells
    c[1]:SetText(ItemLabel(it.link, nil, it.itemID))
    c[2]:SetText(it.qty)
    c[3]:SetText(r.postUnit and ns.Money(r.postUnit) or (it.noListings and "|cff40c0ffnone|r" or "..."))
    local demand = ns.MarketStats(it.itemID)
    c[4]:SetText(demand and ("%.1f"):format(demand * 24) or "|cff808080?|r")
    c[5]:SetText(r.bestEV and ns.Money(r.bestEV) or "")
    c[6]:SetText(ns.VERDICT_TEXT[verdict])
    row.sel:SetShown(selected == it)
end

local function FillBidRow(row, d)
    Resolve(d)
    row.icon:SetTexture(d.icon or 134400)
    local c = row.cells
    c[1]:SetText(ItemLabel(d.link, d.name, d.itemID))
    c[2]:SetText(CONF_TEXT[d.conf])
    c[3]:SetText(d.qty)
    c[4]:SetText(ns.Money(d.bid))
    c[5]:SetText(ns.Money(d.worth))
    local BAND = { [0] = "|cff40ff40<30m|r", [1] = "|cffffd100<2h|r", [2] = "<12h", [3] = "|cff808080>12h|r" }
    c[6]:SetText(BAND[d.timeLeft] or "?")
    c[7]:SetText(d.speed and ("%.1f"):format(d.speed * 24) or "|cff808080?|r")
    c[8]:SetText(ns.Money(d.profit))
    c[9]:SetText(("%.0f%%"):format(d.roi * 100))
    row.sel:Hide()
end

local function FillDealRow(row, d)
    if d.kind == "BID" then return FillBidRow(row, d) end
    Resolve(d)
    row.icon:SetTexture(d.icon or 134400)
    local c = row.cells
    c[1]:SetText(ItemLabel(d.link, d.name, d.itemID))
    c[2]:SetText(KIND_TEXT[d.kind] or d.kind)
    c[3]:SetText(d.qty)
    c[4]:SetText(ns.Money(d.buyBelow))
    c[5]:SetText(ns.Money(d.cost))
    c[6]:SetText(ns.Money(d.target))
    c[7]:SetText(d.kind == "VENDOR" and "|cff808080n/a|r" or (d.speed and ("%.1f"):format(d.speed * 24) or "|cff808080?|r"))
    c[8]:SetText(ns.Money(d.profit))
    c[9]:SetText(("%.0f%%"):format((d.roi or 0) * 100))
    row.sel:Hide()
end

local function FillSmeltRow(row, c)
    local name, link, icon = LookUp(c.ore)
    LookUp(c.bar)
    row.icon:SetTexture(icon or 134400)
    local x = row.cells
    x[1]:SetText(ItemLabel(link, name, c.ore))
    x[2]:SetText(c.perStack and "|cff808080(20)|r" or c.qty)
    x[3]:SetText(c.bars)
    x[4]:SetText(c.oreUnit and ns.Money(c.oreUnit) or "|cff808080?|r")
    x[5]:SetText(c.barUnit and ns.Money(c.barUnit) or "|cff808080?|r")
    x[6]:SetText(c.sellValue and ns.Money(c.sellValue) or "")
    x[7]:SetText(c.smeltValue and ns.Money(c.smeltValue) or "")
    if c.diff then
        x[8]:SetText((c.diff >= 0 and "|cff40ff40+" or "|cffffd100-") .. ns.Money(math.abs(c.diff)) .. "|r")
    else
        x[8]:SetText("")
    end
    x[9]:SetText(ns.SMELT_TEXT[c.verdict] or "")
    row.sel:Hide()
end

local function FillCraftRow(row, c)
    local name, link, icon = LookUp(c.r.out)
    row.icon:SetTexture(icon or 134400)
    local x = row.cells
    local picked = ns.IsCraftPicked(c)
    x[1]:SetText((picked and "|TInterface\\Buttons\\UI-CheckBox-Check:14:14|t" or "") .. ItemLabel(link, name or c.r.name, c.r.out))
    x[2]:SetText("|cffaaaaaa" .. (c.r.prof or "") .. "|r")
    x[3]:SetText(c.kind == "FLIP" and ("|cff40c0ff%d|r"):format(c.n * c.r.made) or tostring(c.n * c.r.made))
    x[4]:SetText(c.kind == "FLIP" and "|cff808080-|r" or ns.Money(c.matsValue or 0))
    -- 2.27.0: cost to make = the materials you're missing for these crafts, at today's prices
    local toMake, _, unpriced = ns.CostToMake(c)
    x[5]:SetText(toMake > 0 and (ns.Money(math.floor(toMake)) .. (unpriced and "|cffff7070+?|r" or ""))
        or (unpriced and "|cffff7070?|r" or "|cff8fe08fHave all|r"))
    x[6]:SetText(c.product and ns.Money(c.product) or "")
    if c.diff then
        x[7]:SetText((c.diff >= 0 and "|cff40ff40+" or "|cffffd100-") .. ns.Money(math.abs(c.diff)) .. "|r")
    else
        x[7]:SetText("")
    end
    x[8]:SetText(ns.CRAFT_TEXT[c.verdict] or "")
    row.sel:SetShown(picked)
end

local function FillMoverRow(row, m)
    Resolve(m)
    row.icon:SetTexture(m.icon or 134400)
    local c = row.cells
    c[1]:SetText(ItemLabel(m.link, m.name, m.itemID))
    c[2]:SetText(ns.Money(m.before))
    c[3]:SetText(ns.Money(m.now))
    c[4]:SetText(("%s%+.0f%%|r"):format(m.change > 0 and "|cff40ff40" or "|cffff4040", m.change * 100))
    c[5]:SetText(m.q or "")
    local demand = ns.MarketStats(m.itemID)
    c[6]:SetText(demand and ("%.1f"):format(demand * 24) or "|cff808080?|r")
    row.sel:Hide()
end

------------------------------------------------------------------------
-- 2.20.0: sort ANY list by clicking its column title. The sort value is what the cell shows
-- (gold, counts, percents, time, names), read through a hidden probe row filled the same way.
------------------------------------------------------------------------
local probe
local sortCache = setmetatable({}, { __mode = "k" })   -- data -> { t = time, tab = tab, [col] = value }
local function SortValue(text)
    if type(text) == "number" then return text end
    local s = tostring(text or "")
    -- money icons -> g/s/c, then drop colors, textures and atlases
    s = s:gsub("|T[^|]-GoldIcon[^|]-|t", "g"):gsub("|T[^|]-SilverIcon[^|]-|t", "s"):gsub("|T[^|]-CopperIcon[^|]-|t", "c")
    s = s:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|T.-|t", ""):gsub("|A.-|a", ""):gsub("|H.-|h", ""):gsub("|h", "")
    s = s:gsub("^%s+", ""):gsub("%s+$", "")
    if s == "" or s == "?" or s == "-" then return nil end
    local neg = s:match("^%-") and -1 or 1
    -- gold: "12g 34s 5c" (any part may be missing)
    local g, sv, c = s:match("([%d,]+)%s*g"), s:match("(%d+)%s*s"), s:match("(%d+)%s*c")
    if (g or sv or c) and not s:find("%a%a") then
        return neg * ((tonumber(((g or "0"):gsub(",", ""))) or 0) * 10000 + (tonumber(sv) or 0) * 100 + (tonumber(c) or 0))
    end
    -- time "1:30" / "2h" / "30m" / "3d"
    local m1, s1 = s:match("^(%d+):(%d%d)$")
    if m1 then return tonumber(m1) * 60 + tonumber(s1) end
    local tn, tu = s:match("^(%d+)%s*([dhm])$")
    if tn then return tonumber(tn) * ({ d = 86400, h = 3600, m = 60 })[tu] end
    -- a number at the start: "+18%", "1,234", "x20", "3.5"
    local num = s:match("^[%+%-x~]?%s*([%d,]*%.?%d+)")
    if num then return neg * (tonumber((num:gsub(",", ""))) or 0) end
    return s:lower()
end

local function FillFor(t)
    if t == "BAGS" then return FillBagRow
    elseif t == "DEALS" then return ns.dealView == "BIDS" and FillBidRow or FillDealRow
    elseif t == "SMELT" then return FillSmeltRow
    elseif t == "MOVERS" then return FillMoverRow
    elseif ns.extraTabs[t] and ns.extraTabs[t].fill then
        local def = ns.extraTabs[t]
        return function(row, d) Resolve(d); def.fill(row, d, row.cells, ItemLabel) end
    end
end

local function CellValues(t, d, fill, now)
    local c = sortCache[d]
    if c and c.tab == t and now - c.t < 2 then return c end
    c = { tab = t, t = now }
    for _, fs in ipairs(probe.cells) do fs:SetText("") end
    local ok = pcall(fill, probe, d)
    if ok then for i, fs in ipairs(probe.cells) do c[i] = SortValue(fs:GetText()) end end
    sortCache[d] = c
    return c
end

UI.SortValue = SortValue
function UI.GenericSort(t, list)
    local sort = ns.S.sorts and ns.S.sorts[t]
    if not sort or t == "CRAFT" or TEXT_TABS[t] then return list end
    local fill = FillFor(t)
    if not fill or #list < 2 then return list end
    if not probe then probe = UI.MakeRow(0); probe:ClearAllPoints(); probe:Hide() end
    local now, col, out, vals = GetTime(), sort.col, {}, {}
    for i, d in ipairs(list) do out[i] = d; vals[d] = CellValues(t, d, fill, now) end
    local pos = {}
    for i, d in ipairs(list) do pos[d] = i end
    table.sort(out, function(a, b)
        local va, vb = vals[a][col], vals[b][col]
        if va == vb then return pos[a] < pos[b] end
        if va == nil then return false end          -- blanks always last
        if vb == nil then return true end
        local na, nb = type(va) == "number", type(vb) == "number"
        if na ~= nb then return na end               -- numbers before words
        if sort.desc then return va > vb else return va < vb end
    end)
    return out
end

-- click: sort by that column; again: reverse; right-click: back to the tab's own order
function UI.SortBy(i, button)
    if tab == "CRAFT" then
        if button == "RightButton" then ns.S.craftSort = nil; offset = 0; BuildHeader(); UI.Refresh(); return end
        return UI.SortCraftBy(i)
    end
    local cols = ColsFor(tab)
    local c = cols[i]
    if not c or (c.title or "") == "" then return end
    ns.S.sorts = ns.S.sorts or {}
    if button == "RightButton" then ns.S.sorts[tab] = nil
    else
        local cur = ns.S.sorts[tab]
        if cur and cur.col == i then cur.desc = not cur.desc
        else
            -- numbers start biggest first, words A-Z: look at what the column holds
            local desc = true
            local fill = FillFor(tab)
            local raw = ns.S.sorts[tab]; ns.S.sorts[tab] = nil
            local list = ListFor(tab)
            ns.S.sorts[tab] = raw
            if fill and list[1] then
                if not probe then probe = UI.MakeRow(0); probe:ClearAllPoints(); probe:Hide() end
                for k = 1, math.min(#list, 5) do
                    local v = CellValues(tab, list[k], fill, GetTime())[i]
                    if v ~= nil then desc = type(v) == "number"; break end
                end
            end
            ns.S.sorts[tab] = { col = i, desc = desc }
        end
    end
    offset = 0
    BuildHeader()
    UI.Refresh()
end

local function Ago(t)
    if not t or t == 0 then return "never" end
    local s = time() - t
    if s < 3600 then return ("%dm ago"):format(s / 60) end
    if s < 86400 then return ("%dh ago"):format(s / 3600) end
    return ("%dd ago"):format(s / 86400)
end

-- Values your bags even when the AH is closed, from remembered prices
local function BagSnapshot()
    if #ns.items > 0 then
        local ah, vend, vendorBetter, toPost, ev, evVendor, risk = 0, 0, 0, 0, 0, 0, 0
        for _, it in ipairs(ns.items) do
            local r = it.result
            if r and not it.posted then
                vend = vend + (r.vendorTotal or 0)
                if r.netIfSold then ah = ah + r.netIfSold end
                if r.verdict == "VENDOR" then vendorBetter = vendorBetter + 1 end
                if r.verdict == "POST" then
                    toPost = toPost + 1; ev = ev + r.bestEV; evVendor = evVendor + r.vendorTotal
                    risk = risk + (r.deposit or 0)
                end
            end
        end
        return ah, vend, vendorBetter, toPost, ev, evVendor, risk, true
    end
    local ah, vend, vendorBetter = 0, 0, 0
    for bag = 0, (NUM_TOTAL_EQUIPPED_BAG_SLOTS or 4) do
        for slot = 1, (C_Container.GetContainerNumSlots(bag) or 0) do
            local info = C_Container.GetContainerItemInfo(bag, slot)
            if info and info.itemID and not info.isBound then
                local qty = info.stackCount or 1
                local v = (select(11, C_Item.GetItemInfo(info.itemID)) or 0) * qty
                local p = ns.KnownPrice(info.itemID)
                vend = vend + v
                if p then
                    local net = math.floor(p * qty * (1 - ns.S.ahCut))
                    ah = ah + net
                    if v > net then vendorBetter = vendorBetter + 1 end
                end
            end
        end
    end
    return ah, vend, vendorBetter
end

local function BriefingText()
    local L = {}
    local now, fresh, tracked = time(), 0, 0
    local seen = {}
    for id, m in pairs(ns.db.market) do
        seen[id] = true; tracked = tracked + 1
        if now - (m.t or 0) < 86400 then fresh = fresh + 1 end
    end
    for id, p in pairs(ns.db.prices) do
        if not seen[id] then
            tracked = tracked + 1
            if now - (p.t or 0) < 86400 then fresh = fresh + 1 end
        end
    end
    L[#L + 1] = ("Tracking %d items, %d with a price from the last 24 hours. Last full scan %s."):format(
        tracked, fresh, Ago(ns.db.lastFullScan))
    if ns.fullScanFailed then
        L[#L] = L[#L] .. " |cffff6060" .. (ns.fullScanStatus or "The last full scan didn't finish.") .. "|r"
    end

    if ns.OwnedSummary and ns.ownedQueried then
        local active, under, worth = ns.OwnedSummary()
        if under > 0 then
            L[#L + 1] = ("|cffff6060%d of your %d auctions are undercut|r%s (Auctions tab)."):format(under, active,
                worth > 0 and (" - %d worth cancelling and reposting"):format(worth) or "")
        elseif active > 0 then
            L[#L + 1] = ("All %d of your auctions are the cheapest of their kind."):format(active)
        end
    end

    -- how your own auctions have actually done
    local mr, s, e = ns.db.myRates or {}, 0, 0
    local parts = {}
    for d = 1, 3 do
        local m = mr[d]
        if m and (m.s + m.e) > 0 then
            s, e = s + m.s, e + m.e
            parts[#parts + 1] = ("%s %d/%d"):format(ns.DURATION_LABEL[d], m.s, m.s + m.e)
        end
    end
    local pending = 0
    for _, list in pairs(ns.db.pendingPosts or {}) do pending = pending + #list end
    if s + e > 0 then
        L[#L + 1] = ("Your auctions: |cff40ff40%d sold|r, %d expired (%.0f%% sell-through; by length %s)%s."):format(
            s, e, 100 * s / (s + e), table.concat(parts, ", "),
            pending > 0 and (", %d still listed or waiting in the mail"):format(pending) or "")
    elseif pending > 0 then
        L[#L + 1] = ("%d of your auctions are still listed or waiting in the mail. Results are learned from AH mail - open your mailbox now and then."):format(pending)
    end

    if not ns.hasTrendData then
        L[#L + 1] = "No market trend yet: it needs full scans from two different days."
    elseif #(ns.movers or {}) == 0 then
        L[#L + 1] = "The market is steady: nothing moved 10% or more since the last day scanned."
    else
        local up, down
        for _, m in ipairs(ns.movers) do
            if m.change > 0 and not up then up = m end
            if m.change < 0 and not down then down = m end
        end
        local parts = { ("%d items moved 10%%+."):format(#ns.movers) }
        if up then parts[#parts + 1] = ("Biggest riser: %s %+.0f%%."):format(ItemLabel(up.link, up.name, up.itemID), up.change * 100) end
        if down then parts[#parts + 1] = ("Biggest drop: %s %+.0f%%."):format(ItemLabel(down.link, down.name, down.itemID), down.change * 100) end
        L[#L + 1] = table.concat(parts, " ")
    end

    local okS, slist = pcall(ns.SmeltList)
    if okS and ns.smeltFromBags then
        local sm, g, so = 0, 0, 0
        for _, c in ipairs(slist) do
            if c.verdict == "SMELT" then sm = sm + 1; g = g + c.diff elseif c.verdict == "ORE" then so = so + 1 end
        end
        if sm > 0 then
            L[#L + 1] = ("Ore: smelting %d type%s into bars is worth |cff40ff40+%s|r over selling the ore (Smelt tab)."):format(sm, sm == 1 and "" or "s", ns.Money(g))
        elseif so > 0 then
            L[#L + 1] = "Ore: selling it as ore pays more than smelting right now (Smelt tab)."
        end
    end

    local okC, clist = pcall(ns.CraftList)
    if okC then
        local cn, cg, fn, fg = 0, 0, 0, 0
        for _, c in ipairs(clist) do
            if c.verdict == "CRAFT" then cn = cn + 1; cg = cg + c.diff
            elseif c.verdict == "FLIP" then fn = fn + 1; fg = fg + c.diff end
        end
        if cn > 0 or fn > 0 then
            L[#L + 1] = ("Crafting: %d recipe%s worth |cff40ff40+%s|r over selling your materials; %d buy-and-craft flip%s worth about |cff40c0ff+%s|r (Craft tab)."):format(
                cn, cn == 1 and "" or "s", ns.Money(cg), fn, fn == 1 and "" or "s", ns.Money(fg))
        end
    end

    local learned, sold, expired = ns.RatesSummary()
    if learned == 0 then
        L[#L + 1] = "Sell rates: still on starting guesses. Run full scans 15+ minutes apart (within 6 hours) and they'll be learned from what actually sells."
    else
        local own = (sold + expired) > 0 and ("; your auctions sold %d of %d (%.0f%%)"):format(sold, sold + expired, 100 * sold / (sold + expired)) or ""
        L[#L + 1] = ("Sell rates learned for %d items from the market%s."):format(learned, own)
    end

    local ah, vend, vendorBetter, toPost, ev, evVendor, risk, researched = BagSnapshot()
    L[#L + 1] = ("Your bags: %s on the auction house (after the cut), %s at a vendor. %d item%s worth more at a vendor."):format(
        ns.Money(ah), ns.Money(vend), vendorBetter, vendorBetter == 1 and " is" or "s are")
    if vendorBetter > 0 then
        local fresh = ns.lastBagResearch and (time() - ns.lastBagResearch) < ns.S.freshMinutes * 60
        if not ns.S.autoVendor then
            L[#L] = L[#L] .. " Auto-vendor is off (/dw autovendor on)."
        elseif fresh then
            L[#L] = L[#L] .. " Open any merchant and they'll be sold for you."
        else
            L[#L] = L[#L] .. (" Auto-vendor needs AH prices from the last %d minutes: open the AH first."):format(ns.S.freshMinutes)
        end
    end
    if researched then
        if toPost > 0 then
            L[#L + 1] = ("Post the %d recommended item%s: expect %s, |cff40ff40%s|r more than vendoring. Deposits up front: %s (you get them back when they sell)."):format(
                toPost, toPost == 1 and "" or "s", ns.Money(ev), ns.Money(ev - evVendor), ns.Money(risk))
        else
            L[#L + 1] = "Nothing in your bags beats the vendor after the cut and deposit risk right now."
        end
    else
        L[#L + 1] = "Open the Auction House to research your bags with live prices and real deposits."
    end

    if #ns.deals > 0 then
        local total, counts = 0, {}
        for _, d in ipairs(ns.deals) do total = total + d.profit; counts[d.kind] = (counts[d.kind] or 0) + 1 end
        L[#L + 1] = ("%d ways to profit right now, about %s in total: %d to vendor, %d flips, %d dips, %d from vendors. Best:"):format(
            #ns.deals, ns.Money(total), counts.VENDOR or 0, counts.FLIP or 0, counts.DIP or 0, counts.MERCHANT or 0)
        for i = 1, math.min(3, #ns.deals) do
            local d = ns.deals[i]
            L[#L] = L[#L] .. ("\n   %d. %s %s: spend %s, make %s"):format(i, KIND_TEXT[d.kind], ItemLabel(d.link, d.name, d.itemID),
                ns.Money(d.cost), ns.Money(d.profit))
        end
    end
    if #ns.bidDeals > 0 then
        local b = ns.bidDeals[1]
        L[#L + 1] = ("%d extremely low bids. Best: %s - bid %s, worth %s (%s)."):format(#ns.bidDeals,
            ItemLabel(b.link, b.name, b.itemID), ns.Money(b.bid), ns.Money(b.worth), CONF_TEXT[b.conf])
    end
    if #ns.deals > 0 then
    elseif ns.db.lastFullScan > 0 then
        L[#L + 1] = "No profitable buys in the last scan above your minimums (/dw minprofit, /dw minroi)."
    else
        L[#L + 1] = "Run a full AH scan to find profitable buys."
    end

    local s = ns.session
    if s.startMoney then
        L[#L + 1] = ("This session: %s gold change, %d posted."):format(ns.Money(GetMoney() - s.startMoney), s.posts)
    end
    return table.concat(L, "\n\n")
end

local function SessionText()
    local s = ns.session
    if not s.startMoney then return "Session starts at login." end
    local mins = math.max(1, (time() - s.start) / 60)
    local delta = GetMoney() - s.startMoney
    local L = {
        ("Playing for %dh %02dm."):format(mins / 60, mins % 60),
        ("Gold change: %s  (%s per hour)."):format(ns.Money(delta), ns.Money(delta / mins * 60)),
        ("Auctions posted: %d, worth %s after the cut if they all sell."):format(s.posts, ns.Money(s.postedValue)),
        ("Vendor value of those items: %s, so posting instead could add |cff40ff40%s|r."):format(
            ns.Money(s.vendorAvoided), ns.Money(s.postedValue - s.vendorAvoided)),
        ("Deposits paid this session: %s. You get these back on each sale; expired listings keep them."):format(ns.Money(s.deposits)),
        ("Auto-vendored: %d items for %s."):format(s.vendored, ns.Money(s.vendoredGold)),
    }
    return table.concat(L, "\n\n")
end

-- Many events ask for a redraw; draw at most ~10 times a second and only while visible.
local refreshQueued, lastRefresh = false, -1
local RefreshNow
-- 2.11.0: while a scan runs, results arrive constantly - redraw the list at most twice a second
-- (it used to redraw up to 10x a second and the rows flickered)
function UI.UpdateGold()
    if not (frame and frame.gold) then return end
    local s = "|cff9aa1abGold|r " .. ns.Money(GetMoney())
    local net, _, n, old
    if ns.OwnedWorth then net, _, n, old = ns.OwnedWorth() end
    if net and n and n > 0 then
        s = s .. "   |cff9aa1abAuctions|r |cff8fe08f+" .. ns.Money(net) .. "|r" .. (old and " |cff7c838d(last seen)|r" or "")
    end
    frame.gold.text:SetText(s)
end
do
    local m = CreateFrame("Frame")
    pcall(m.RegisterEvent, m, "PLAYER_MONEY")
    m:SetScript("OnEvent", function() UI.UpdateGold() end)
end

function UI.Refresh()
    if not frame or not frame:IsShown() then return end
    if refreshQueued then return end
    refreshQueued = true
    local gap = (ns.scanning or ns.fullScanProcessing) and 0.5 or 0.1
    local wait = math.max(0, gap - (GetTime() - lastRefresh))
    C_Timer.After(wait, function()
        refreshQueued = false
        lastRefresh = GetTime()
        RefreshNow()
    end)
end

RefreshNow = function()
    UI.UpdateGold()   -- 2.18.0
    if not frame or not frame:IsShown() then return end
    local list = ListFor(tab)
    -- 2.21.0: a tab can hide the column titles (Upgrades' slot view draws its own layout there)
    local xd = ns.extraTabs[tab]
    local hideH = (xd and xd.headersHidden and xd.headersHidden()) and true or false
    if hideH ~= frame.__hdrHidden then
        if hideH then
            for i = 1, 9 do frame.headers[i]:Hide(); if frame.headerBtns then frame.headerBtns[i]:Hide() end end
            frame.__hdrHidden = true
        else
            BuildHeader()
        end
    end
    -- keep the page in range when the list shrinks (posting, vendoring) or the window resizes
    local pages = math.max(1, math.ceil(#list / math.max(1, visible)))
    offset = math.max(0, math.min(offset, (pages - 1) * visible))
    if frame.pager then
        local show = pages > 1 and not TEXT_TABS[tab]
        frame.pager:SetShown(show)
        if show then
            local page = (offset + visible >= #list) and pages or (math.floor(offset / visible) + 1)
            frame.pageText:SetText(("Page %d/%d"):format(page, pages))
            frame.pagePrev:SetEnabled(offset > 0)
            frame.pageNext:SetEnabled(page < pages)
        end
    end
    for i, row in ipairs(rows) do
        local data = (i <= visible) and list[i + offset] or nil
        row.data = data
        if not row.__steady then
            -- 2.11.0: a cell or icon only redraws when its text or texture really changes
            row.__steady = true
            for _, fs in ipairs(row.cells or {}) do
                local set = fs.SetText
                fs.SetText = function(self, t) if self.__t ~= t then self.__t = t; set(self, t) end end
            end
            if row.icon then
                local tex = row.icon.SetTexture
                row.icon.SetTexture = function(self, t) if self.__tex ~= t then self.__tex = t; tex(self, t) end end
            end
        end
        if data then
            if tab == "BAGS" then FillBagRow(row, data)
            elseif tab == "DEALS" then FillDealRow(row, data)
            elseif tab == "SMELT" then FillSmeltRow(row, data)
            elseif tab == "CRAFT" then FillCraftRow(row, data)
            elseif ns.extraTabs[tab] then
                Resolve(data)
                row.icon:SetTexture(data.icon or 134400)
                row.sel:Hide()
                ns.extraTabs[tab].fill(row, data, row.cells, ItemLabel)
            else FillMoverRow(row, data) end
            -- 2.14.0: the item's rarity as a colored border around its icon
            if row.qborder then row.qborder:SetQuality(ns.Skin.QualityOf(RowItem(tab, data))) end
            if not row:IsShown() then row:Show() end
        else
            if row:IsShown() then row:Hide() end
        end
    end

    if frame.filterButtons then
        for key, b in pairs(frame.filterButtons) do b.selected = key == (ns.S.dealFilter or "ALL"); ns.Skin.Paint(b) end
        frame.quick:SetChecked(ns.S.quickOnly)
    end
    if frame.lowBids then
        frame.lowBids:SetText(ns.dealView == "BIDS" and "Buyout Deals" or ("Low Bids (%d)"):format(#ns.bidDeals))
    end
    if frame.postMarg then
        local mq = ns.MarginalQueue()
        local mev = 0
        for _, it in ipairs(mq) do mev = mev + it.result.gain end
        frame.postMarg:SetText(("Post Marginal (%d)"):format(#mq))
        frame.postMarg:SetEnabled(#mq > 0)
        local all = #ns.PostAllQueue()
        frame.postAll:SetText(("Post All (%d)"):format(all))
        frame.postAll:SetEnabled(all > 0)
        if ns.UpdateWheelPost then ns.UpdateWheelPost() end
    end
    if tab == "BAGS" then
        local n, ev, vend, all = 0, 0, 0, 0
        for _, it in ipairs(ns.items) do
            local r = it.result
            if r then all = all + (r.vendorTotal or 0) end
            if r and not it.posted and r.verdict == "POST" then
                n = n + 1; ev = ev + r.bestEV; vend = vend + r.vendorTotal
            end
        end
        frame.summary:SetText(UI.Stats({ { "TO POST", n }, { "EXPECTED", ns.Money(ev), "gold" },
            { "VENDOR", ns.Money(vend) }, { "GAIN", ns.Money(ev - vend), "green" } }))
        if ns.scanning then
            frame.status:SetText(("Researching the AH... %d / %d"):format(ns.scanProgress or 0, #ns.items))
        else
            local learnedHere = 0
            for _, it in ipairs(ns.items) do
                if it.rateInfo and it.rateInfo.source ~= "default" then learnedHere = learnedHere + 1 end
            end
            frame.status:SetText(("Undercut 1c to be first in Buyout  |  cut %.0f%%  |  learned sell rates for %d of %d items"):format(
                ns.S.ahCut * 100, learnedHere, #ns.items))
        end
    elseif tab == "BRIEF" then
        frame.summary:SetText("|cffffd100Briefing|r - what's worth doing right now")
        frame.text:SetText(BriefingText())
        local left = ns.FullScanCooldownLeft()
        frame.status:SetText(left > 0 and ("Next full scan in %d:%02d"):format(left / 60, left % 60) or "Full scan ready (AH must be open)")
    elseif tab == "SESSION" then
        frame.summary:SetText("|cffffd100Session|r")
        frame.text:SetText(SessionText())
        frame.status:SetText("Resets each time you log in.")
    elseif tab == "CRAFT" then
        local craft, gain, flips, fgain = 0, 0, 0, 0
        for _, c in ipairs(list) do
            if c.verdict == "CRAFT" then craft = craft + 1; gain = gain + c.diff
            elseif c.verdict == "FLIP" then flips = flips + 1; fgain = fgain + c.diff end
        end
        if #ns.KnownRecipes() == 0 then
            frame.summary:SetText("No recipes yet - open your profession windows once (TwizCraft and TwizChef record them).")
        else
            frame.summary:SetText(UI.Stats({ { "FROM BAGS", ("%d  +%s"):format(craft, ns.Money(gain)), "green" },
                { "BUY & CRAFT", ("%d  +%s"):format(flips, ns.Money(fgain)), "blue" }, { "PICKED", ns.CraftPickCount(), "gold" } }))
        end
        frame.buySel:SetText(ns.BuyButtonText("picked"))
        frame.cancelBuy:SetEnabled(ns.buy ~= nil)
        local ah, ahCost, vend, vendCost = ns.SupplySummary()
        if ah + vend > 0 then
            frame.status:SetText(("Supplies to buy: %d from the AH (%s), %d from vendors (%s)."):format(ah, ns.Money(ahCost), vend, ns.Money(vendCost)))
        else
            frame.status:SetText("Product prices are looked up with your bag scan; a full scan prices everything.")
        end
    elseif tab == "SMELT" then
        local smelt, gain, sell, total = 0, 0, 0, 0
        for _, c in ipairs(list) do
            total = total + 1
            if c.verdict == "SMELT" then smelt = smelt + 1; gain = gain + c.diff
            elseif c.verdict == "ORE" then sell = sell + 1 end
        end
        if total == 0 then
            frame.summary:SetText("No ore in your bags, and no ore prices known yet.")
        elseif ns.smeltFromBags then
            frame.summary:SetText(("|cff7c838dSMELT|r  |cff8fe08f%d  +%s|r      |cff7c838dSELL AS ORE|r  %d"):format(
                smelt, ns.Money(gain), sell))
        else
            frame.summary:SetText("No ore in your bags - showing what 20 of each ore is worth smelted vs sold.")
        end
        frame.status:SetText("Bar prices are looked up with your bag scan. Open your Mining window once so it knows your exact recipes.")
    elseif ns.extraTabs[tab] then
        local def = ns.extraTabs[tab]
        local okS, summary, status = pcall(def.summary)
        local chips = def.stats and select(2, pcall(def.stats))
        if type(chips) == "table" then
            local t = UI.Stats(chips)
            if okS and summary and summary ~= "" then t = t .. "     |cff7c838d" .. summary .. "|r" end
            frame.summary:SetText(t)
        else
            frame.summary:SetText(okS and summary or "")
        end
        frame.status:SetText(okS and status or "")
        for _, b in ipairs(def.__buttons or {}) do
            if b.def.label then b:SetText(b.def.label()) end
            if b.def.enabled then b:SetEnabled(b.def.enabled()) end
        end
    elseif tab == "MOVERS" then
        frame.summary:SetText(UI.Stats({ { "MOVED 10%+", #(ns.movers or {}) } }))
        frame.status:SetText(ns.hasTrendData and "Medians from full scans. Run one each day to keep trends fresh."
            or "Needs full scans on two different days.")
    else
        local total = 0
        for _, d in ipairs(ns.deals) do total = total + d.profit end
        local shown = FilteredDeals()
        local st = 0
        for _, d in ipairs(shown) do st = st + d.profit end
        local filterNote = ""
        if (ns.S.dealFilter or "ALL") ~= "ALL" or ns.S.quickOnly then
            local label = "All"
            for _, c in ipairs(ns.CATEGORIES) do if c.key == ns.S.dealFilter then label = c.label end end
            filterNote = ("  |cff808080[%s%s]|r"):format(label, ns.S.quickOnly and ", quick flips" or "")
        end
        if ns.dealView == "BIDS" then
            local safe = 0
            for _, d in ipairs(shown) do if d.conf == "SAFE" then safe = safe + 1 end end
            frame.summary:SetText(UI.Stats({ { "LOW BIDS", #shown }, { "SAFE", safe, "green" }, { "PROFIT", ns.Money(st), "gold" } }) .. (filterNote ~= "" and ("     |cff7c838d" .. filterNote .. "|r") or ""))
        else
            if #shown == 0 and #ns.deals > 0 and filterNote ~= "" then
                frame.summary:SetText(("Nothing matches your filter%s, but there are |cff40ff40%d deals|r (%s) in total - click |cffffd100All|r%s."):format(
                    filterNote, #ns.deals, ns.Money(total), ns.S.quickOnly and " or untick Quick flips" or ""))
            else
                frame.summary:SetText(UI.Stats({ { "DEALS", #shown }, { "PROFIT", ns.Money(st), "gold" } }) .. (filterNote ~= "" and ("     |cff7c838d" .. filterNote .. "|r") or ""))
            end
        end
        local left = ns.FullScanCooldownLeft()
        local cd = left > 0 and ("  |  next full scan in %d:%02d"):format(left / 60, left % 60) or "  |  full scan ready"
        frame.status:SetText((ns.fullScanStatus or "Run a full scan to find deals.") .. cd)
    end
end

-- just the status line (full scan progress), without touching the list
function UI.RefreshStatus()
    if not frame or not frame:IsShown() or not frame.status then return end
    if tab == "DEALS" or tab == "MOVERS" or tab == "BRIEF" then
        local left = ns.FullScanCooldownLeft()
        local cd = left > 0 and ("  |  next full scan in %d:%02d"):format(left / 60, left % 60) or "  |  full scan ready"
        frame.status:SetText((ns.fullScanStatus or "") .. cd)
    end
end

local itemEvents = CreateFrame("Frame")
itemEvents:RegisterEvent("GET_ITEM_INFO_RECEIVED")
itemEvents:RegisterEvent("ITEM_KEY_ITEM_INFO_RECEIVED")
local refreshPending, rebuildTimer
itemEvents:SetScript("OnEvent", function(_, event, itemID)
    if event == "ITEM_KEY_ITEM_INFO_RECEIVED" then
        if not refreshPending then
            refreshPending = true
            C_Timer.After(0.2, function() refreshPending = false; UI.Refresh() end)
        end
        return
    end
    if not requested[itemID] then return end
    requested[itemID] = nil
    if not refreshPending then
        refreshPending = true
        C_Timer.After(0.2, function() refreshPending = false; UI.Refresh() end)
    end
    if ns.rawScan or ns.db and ns.db.merchant then
        if rebuildTimer then rebuildTimer:Cancel() end
        rebuildTimer = C_Timer.NewTimer(2, function()
            rebuildTimer = nil
            ns.BuildDeals()
            UI.Refresh()
        end)
    end
end)

function UI.SetTab(t)
    if not frame then Create() end
    SetTab(t)
end
function UI.CurrentTab() return tab end
function UI.IsOpen() return frame ~= nil and frame:IsShown() end

function UI.Show()
    if not frame then Create() end
    frame:ClearAllPoints()
    if AuctionHouseFrame and AuctionHouseFrame:IsShown() then
        frame:SetPoint("TOPLEFT", AuctionHouseFrame, "TOPRIGHT", 4, 0)
    else
        frame:SetPoint("CENTER")
    end
    frame:Show()
    UI.Refresh()
end

function UI.Hide()
    if frame then frame:Hide() end
end

function UI.Toggle()
    if frame and frame:IsShown() then UI.Hide() else UI.Show() end
end

UI.RefreshNow = function() if RefreshNow then RefreshNow() end end
function UI._rows() return rows end
function UI._frame() return frame end

-- tabs defined in other files (they load before this one)
for _, register in ipairs(ns.UI_RegisterLater or {}) do register(UI) end
