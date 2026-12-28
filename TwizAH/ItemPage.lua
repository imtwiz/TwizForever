-- TwizAH 2.16.0: the item page - an item's details and its listings, inside TwizAH, with Buy buttons.
-- Opened by clicking a result on Search or an upgrade; nothing jumps to the game's AH window.
--   * details: the item's own tooltip text drawn in the page (no pop-up)
--   * single auctions (gear): every listing with its own Buy (one click per purchase - the game's rule)
--   * stackables: how many to buy, then Buy (gets the price) and Confirm
-- ns.ItemInfoLines(link or itemID) is shared with the Upgrades panel's hover preview.
local ADDON, ns = ...

local page
local cur            -- { itemID, link, itemKey, commodity, note, back }
local rows = {}      -- listings shown
local status = ""

------------------------------------------------------------------------
-- an item's tooltip as lines of text (no GameTooltip involved)
------------------------------------------------------------------------
local function Hex(c)
    if type(c) ~= "table" then return "e8e4da" end
    local r, g, b = c.r or c[1] or 1, c.g or c[2] or 1, c.b or c[3] or 1
    return ("%02x%02x%02x"):format(math.floor(r * 255), math.floor(g * 255), math.floor(b * 255))
end
function ns.ItemInfoLines(item)
    local data
    if C_TooltipInfo then
        local f = type(item) == "string" and C_TooltipInfo.GetHyperlink or C_TooltipInfo.GetItemByID
        if f then local ok, d = pcall(f, item); if ok then data = d end end
    end
    local out = {}
    for _, l in ipairs(data and data.lines or {}) do
        local left = l.leftText
        if type(left) == "string" and not (issecretvalue and issecretvalue(left)) then
            out[#out + 1] = { left = ("|cff%s%s|r"):format(Hex(l.leftColor), left),
                right = type(l.rightText) == "string" and ("|cff%s%s|r"):format(Hex(l.rightColor), l.rightText) or nil }
        end
    end
    if #out == 0 then
        local name, link = C_Item.GetItemInfo(item)
        out[1] = { left = link or name or "Loading..." }
    end
    return out
end

-- one auction-house key for this exact item (gear: suffix and item level matter)
local function KeyFor(itemID, link)
    if not link or not C_AuctionHouse.MakeItemKey then return C_AuctionHouse.MakeItemKey and C_AuctionHouse.MakeItemKey(itemID) end
    local fields = {}
    local s = link:match("item:([%-%d:]+)")
    for v in ((s or "") .. ":"):gmatch("([^:]*):") do fields[#fields + 1] = v end
    local suffix = tonumber(fields[7]) or 0
    local ilvl = C_Item.GetDetailedItemLevelInfo and C_Item.GetDetailedItemLevelInfo(link) or 0
    local ok, key = pcall(C_AuctionHouse.MakeItemKey, itemID, ilvl or 0, suffix)
    return ok and key or C_AuctionHouse.MakeItemKey(itemID)
end

ns.ItemKeyFor = KeyFor

local function IsCommodity(itemID)
    local stack = (C_Item.GetItemMaxStackSizeByID and C_Item.GetItemMaxStackSizeByID(itemID)) or select(8, C_Item.GetItemInfo(itemID)) or 1
    return stack > 1
end

------------------------------------------------------------------------
-- listings
------------------------------------------------------------------------
local function Look()
    if not cur or not ns.ahOpen then return end
    status = "Looking up listings..."
    rows = {}
    local want = cur
    ns.QueueLookup(cur.itemID, cur.itemKey, cur.commodity, function(r)
        if cur ~= want then return end
        rows = {}
        for _, x in ipairs(r or {}) do if not x.own then rows[#rows + 1] = x end end
        status = #rows == 0 and "None listed right now." or ""
        ns.ItemPageRefresh()
    end, true)
    ns.ItemPageRefresh()
end

local function Buy(row)
    if not cur or not ns.ahOpen then return end
    if cur.commodity then
        local b = ns.buy
        if b and b.page and b.itemID == cur.itemID and b.stage == "ready" then
            if b.total > GetMoney() then ns.Print("Not enough gold for that."); pcall(C_AuctionHouse.CancelCommoditiesPurchase); ns.buy = nil
            else b.stage = "buying"; C_AuctionHouse.ConfirmCommoditiesPurchase(b.itemID, b.qty) end
            ns.ItemPageRefresh(); return
        end
        if b and (b.stage == "quote" or b.stage == "buying") then return end
        local qty = math.max(1, math.floor(tonumber(page.qty:GetText()) or 1))
        ns.buy = { itemID = cur.itemID, qty = qty, stage = "quote", at = GetTime(), page = true }
        C_AuctionHouse.StartCommoditiesPurchase(cur.itemID, qty)
    elseif row and row.auctionID then
        local price = row.buyout or (row.unit * (row.qty or 1))
        if price > GetMoney() then ns.Print("Not enough gold for that."); return end
        C_AuctionHouse.PlaceBid(row.auctionID, price)
        status = ("Buying for %s..."):format(ns.Money(price))
        C_Timer.After(1, Look)
    end
    ns.ItemPageRefresh()
end

------------------------------------------------------------------------
-- the page
------------------------------------------------------------------------
local INFO_LINES, LIST_ROWS = 18, 9

local function Build()
    local frame = ns.UI._frame()
    page = CreateFrame("Frame", nil, frame, "BackdropTemplate")
    ns.Skin.Card(page)
    page:SetPoint("TOPLEFT", frame, "TOPLEFT", 12, -66)
    page:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -12, 12)
    page:SetFrameLevel(frame:GetFrameLevel() + 30)
    page:EnableMouse(true)
    page.back = ns.Skin.Button(page, "< Back", nil, 70, 22, function() ns.CloseItemPage() end)
    page.back:SetPoint("TOPLEFT", 10, -10)
    page.icon = page:CreateTexture(nil, "ARTWORK"); page.icon:SetSize(36, 36); page.icon:SetPoint("TOPLEFT", 10, -40)
    page.q = ns.Skin.QualityBorder(page, page.icon, 2)
    page.name = ns.Skin.Text(page, "title"); page.name:SetPoint("TOPLEFT", page.icon, "TOPRIGHT", 10, -2); page.name:SetPoint("RIGHT", page, "CENTER", -10, 0)
    page.note = ns.Skin.Text(page, "muted"); page.note:SetPoint("TOPLEFT", page.name, "BOTTOMLEFT", 0, -4); page.note:SetPoint("RIGHT", page, "CENTER", -10, 0)
    -- left: details
    page.info = {}
    for i = 1, INFO_LINES do
        local l = ns.Skin.Text(page, "small")
        l:SetPoint("TOPLEFT", 12, -84 - (i - 1) * 15); l:SetPoint("RIGHT", page, "CENTER", -14, 0); l:SetJustifyH("LEFT")
        local r = ns.Skin.Text(page, "small"); r:SetPoint("TOP", l, "TOP"); r:SetPoint("RIGHT", page, "CENTER", -14, 0); r:SetJustifyH("RIGHT")
        page.info[i] = { l = l, r = r }
    end
    page.wearing = ns.Skin.Text(page, "muted"); page.wearing:SetPoint("BOTTOMLEFT", 12, 12); page.wearing:SetPoint("RIGHT", page, "CENTER", -14, 0)
    -- 2.24.0: vendor prices and the vendor -> AH flip, above "Wearing"
    page.vendor = {}
    for i = 1, 3 do
        local l = ns.Skin.Text(page, "small"); l:SetPoint("BOTTOMLEFT", 12, 30 + (3 - i) * 15); l:SetPoint("RIGHT", page, "CENTER", -110, 0); l:SetJustifyH("LEFT")
        local r = ns.Skin.Text(page, "small"); r:SetPoint("TOP", l, "TOP"); r:SetPoint("RIGHT", page, "CENTER", -14, 0); r:SetWidth(94); r:SetJustifyH("RIGHT")
        page.vendor[i] = { l = l, r = r }
    end
    -- right: listings
    local x0 = 10
    page.head = ns.Skin.Text(page, "faint"); page.head:SetPoint("TOPLEFT", page, "TOP", x0, -44); page.head:SetText("LISTINGS")
    page.status = ns.Skin.Text(page, "muted"); page.status:SetPoint("TOPLEFT", page.head, "BOTTOMLEFT", 0, -6); page.status:SetPoint("RIGHT", -12, 0)
    page.list = {}
    for i = 1, LIST_ROWS do
        local r = CreateFrame("Frame", nil, page)
        r:SetHeight(26)
        r:SetPoint("TOPLEFT", page, "TOP", x0, -66 - (i - 1) * 28); r:SetPoint("RIGHT", -12, 0)
        local stripe = r:CreateTexture(nil, "BACKGROUND"); stripe:SetAllPoints(); stripe:SetColorTexture(1, 1, 1, i % 2 == 0 and 0.025 or 0)
        r.qty = ns.Skin.Text(r, "small"); r.qty:SetPoint("LEFT", 6, 0)
        r.price = ns.Skin.Text(r, "small"); r.price:SetPoint("LEFT", 50, 0)
        r.buy = ns.Skin.Button(r, "Buy", "primary", 58, 22, function(self) Buy(self:GetParent().data) end)
        r.buy:SetPoint("RIGHT", -2, 0)
        page.list[i] = r
    end
    -- stackables: how many
    page.qtyLabel = ns.Skin.Text(page, "muted"); page.qtyLabel:SetPoint("BOTTOMLEFT", page, "BOTTOM", x0, 18); page.qtyLabel:SetText("How many")
    page.qty = CreateFrame("EditBox", nil, page, "BackdropTemplate")
    ns.Skin.Card(page.qty)
    page.qty:SetSize(56, 24); page.qty:SetPoint("LEFT", page.qtyLabel, "RIGHT", 8, 0)
    page.qty:SetFontObject("GameFontHighlight"); page.qty:SetTextInsets(6, 6, 0, 0); page.qty:SetAutoFocus(false); page.qty:SetNumeric(true)
    page.qty:SetText("1")
    page.qty:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
    page.buyStack = ns.Skin.Button(page, "Buy", "primary", 150, 26, function() Buy() end)
    page.buyStack:SetPoint("LEFT", page.qty, "RIGHT", 8, 0)
    page:Hide()
end

function ns.ItemPageRefresh()
    if not page or not page:IsShown() or not cur then return end
    local name, link, _, _, _, _, _, _, _, icon = C_Item.GetItemInfo(cur.link or cur.itemID)
    page.icon:SetTexture(icon or cur.icon or 134400)
    page.q:SetQuality(ns.Skin.QualityOf(cur.link or cur.itemID))
    page.name:SetText(cur.link or link or name or "...")
    page.note:SetText(cur.note or "")
    local lines = ns.ItemInfoLines(cur.link or cur.itemID)
    for i, w in ipairs(page.info) do
        local l = lines[i + 1]     -- line 1 is the name, already shown
        w.l:SetText(l and l.left or ""); w.r:SetText(l and l.right or "")
    end
    page.wearing:SetText(cur.wearing and ("Wearing: " .. cur.wearing) or "")
    local vl = ns.VendorLines(cur.itemID or (cur.link and C_Item.GetItemInfoInstant(cur.link)))
    local first = 4 - #vl   -- bottom-aligned
    for i, w in ipairs(page.vendor) do
        local l = vl[i - first + 1]
        w.l:SetText(l and l[1] or ""); w.r:SetText(l and l[2] or "")
    end
    -- keep the item's details clear of the vendor block
    -- 2.24.0: only as many detail lines as fit above the vendor block / "Wearing" in this window size
    -- the page fills the window from 66 px under its top to 12 px above its bottom
    local fh = page:GetParent() and page:GetParent():GetHeight() or 0
    local H = (fh > 150) and (fh - 78) or 470
    local bottom = (#vl > 0 and (30 + 3 * 15) or 28) + 4
    for i, w in ipairs(page.info) do
        if 84 + i * 15 > H - bottom then w.l:SetText(""); w.r:SetText("") end
    end
    page.status:SetText(status)
    local b = ns.buy
    local listBottom = cur.commodity and 52 or 12   -- room for "How many" + Buy
    for i, r in ipairs(page.list) do
        local x = (not cur.commodity) and rows[i] or (cur.commodity and rows[i])
        if x and 66 + i * 28 > H - listBottom then x = nil end   -- doesn't fit this window
        r.data = x
        if x then
            r.qty:SetText(("%dx"):format(x.qty or 1))
            local total = x.buyout or (x.unit * (x.qty or 1))
            r.price:SetText(cur.commodity and (ns.Money(x.unit) .. " |cff7c838deach|r") or ns.Money(total))
            r.buy:SetShown(not cur.commodity)
            r:Show()
        else
            r:Hide()
        end
    end
    page.qtyLabel:SetShown(cur.commodity); page.qty:SetShown(cur.commodity); page.buyStack:SetShown(cur.commodity)
    if cur.commodity then
        if b and b.page and b.itemID == cur.itemID and b.stage == "ready" then
            page.buyStack:SetText(("%sConfirm %s|r"):format(b.expensive and "|cffff6060" or "", ns.Money(b.total)))
        elseif b and b.page and (b.stage == "quote" or b.stage == "buying") then
            page.buyStack:SetText("Working...")
        else
            page.buyStack:SetText("Buy")
        end
    end
end

-- d: { itemID, link?, icon?, note?, wearing? }
function ns.OpenItemPage(d)
    if not d or not (d.itemID or d.link) then return end
    if not page then Build() end
    local itemID = d.itemID or (d.link and C_Item.GetItemInfoInstant(d.link))
    cur = { itemID = itemID, link = d.link, icon = d.icon, note = d.note, wearing = d.wearing }
    cur.commodity = d.commodity
    if cur.commodity == nil then cur.commodity = IsCommodity(itemID) end
    cur.itemKey = d.itemKey or (cur.commodity and C_AuctionHouse.MakeItemKey(itemID)) or KeyFor(itemID, d.link)
    page.qty:SetText(tostring(d.qty or 1))
    page:Show()
    rows, status = {}, ns.ahOpen and "" or "Open the Auction House to see listings."
    Look()
    ns.ItemPageRefresh()
end

function ns.CloseItemPage()
    if page then page:Hide() end
    if ns.buy and ns.buy.page and ns.buy.stage == "ready" then pcall(C_AuctionHouse.CancelCommoditiesPurchase); ns.buy = nil end
    cur = nil
    if ns.UI and ns.UI.Refresh then ns.UI.Refresh() end
end
function ns.ItemPageShown() return page and page:IsShown() or false end
function ns.ItemPageFrame() return page end

local ev = CreateFrame("Frame")
for _, e in ipairs({ "COMMODITY_PRICE_UPDATED", "COMMODITY_PURCHASE_SUCCEEDED", "COMMODITY_PURCHASE_FAILED",
    "AUCTION_HOUSE_PURCHASE_COMPLETED", "AUCTION_HOUSE_CLOSED", "GET_ITEM_INFO_RECEIVED" }) do pcall(ev.RegisterEvent, ev, e) end
ev:SetScript("OnEvent", function(_, event)
    if event == "AUCTION_HOUSE_CLOSED" then if page then page:Hide() end cur = nil; return end
    if not (page and page:IsShown()) then return end
    if event == "COMMODITY_PURCHASE_SUCCEEDED" or event == "AUCTION_HOUSE_PURCHASE_COMPLETED" then
        status = "Bought - it's in your mailbox."
        C_Timer.After(1, Look)
    end
    C_Timer.After(0, ns.ItemPageRefresh)
end)
