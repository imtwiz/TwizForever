-- TwizAH 2.26.0: profit & loss on what you craft to sell.
--   * Every material you buy is remembered with what you paid: on the AH (stacks and single
--     auctions) and from vendors - whoever's window or button made the purchase.
--   * Each craft uses up those bought materials first, at what you paid; materials you farmed
--     or already had count at their market value (what you could have sold them for).
--   * When a crafted item sells on the AH, its share of that cost is set against what you got
--     after the 5% cut; deposits lost on auctions that expired count against it too.
local _, ns = ...

local CUT = 0.05
local function DB()
    ns.db.ledger = ns.db.ledger or { stock = {}, items = {}, since = time() }
    local L = ns.db.ledger
    L.stock, L.items = L.stock or {}, L.items or {}
    return L
end

-- what a material you didn't buy is worth: its market value, else the AH low, else a vendor's price
local function MarketValue(id)
    local m = ns.db.market and ns.db.market[id]
    if type(m) == "table" and m.med then return m.med end
    local p = ns.KnownPrice and ns.KnownPrice(id)
    if p then return p end
    local v = ns.db.merchant and ns.db.merchant[id]
    if v and v.cost then return v.cost end
    return 0
end
ns.LedgerMarketValue = MarketValue

------------------------------------------------------------------------
-- purchases
------------------------------------------------------------------------
function ns.LedgerBought(id, qty, total, where)
    if not (ns.db and id and qty and qty > 0 and total and total >= 0) then return end
    local st = DB().stock
    local s = st[id] or { q = 0, c = 0 }
    s.q, s.c = s.q + qty, s.c + total
    s.t, s.src = time(), where
    st[id] = s
end

-- vendor (any addon's or your own click)
if BuyMerchantItem and hooksecurefunc then
    hooksecurefunc("BuyMerchantItem", function(index, qty)
        local id = GetMerchantItemID and GetMerchantItemID(index)
        if not id then return end
        local price, stack, ext
        if C_MerchantFrame and C_MerchantFrame.GetItemInfo then
            local info = C_MerchantFrame.GetItemInfo(index)
            if info then price, stack, ext = info.price, info.stackCount, info.hasExtendedCost end
        else
            local _, _, p, q, _, _, _, e = GetMerchantItemInfo(index)
            price, stack, ext = p, q, e
        end
        if not price or price <= 0 or ext then return end
        stack = math.max(1, stack or 1)
        local n = qty or stack
        ns.LedgerBought(id, n, price / stack * n, "vendor")
    end)
end

-- AH: stacks (commodities) and single auctions
local commodity, bids, lastKey = nil, {}, nil
if C_AuctionHouse and hooksecurefunc then
    if C_AuctionHouse.StartCommoditiesPurchase then
        hooksecurefunc(C_AuctionHouse, "StartCommoditiesPurchase", function(id, qty) commodity = { id = id, qty = qty } end)
    end
    if C_AuctionHouse.ConfirmCommoditiesPurchase then
        hooksecurefunc(C_AuctionHouse, "ConfirmCommoditiesPurchase", function(id, qty)
            if commodity and commodity.id == id then commodity.qty, commodity.sent = qty or commodity.qty, true
            else commodity = { id = id, qty = qty, sent = true } end
        end)
    end
    if C_AuctionHouse.SendSearchQuery then
        hooksecurefunc(C_AuctionHouse, "SendSearchQuery", function(key) if type(key) == "table" then lastKey = key end end)
    end
    if C_AuctionHouse.PlaceBid then
        hooksecurefunc(C_AuctionHouse, "PlaceBid", function(auctionID, amount)
            if auctionID and amount and lastKey and lastKey.itemID then bids[auctionID] = { id = lastKey.itemID, amount = amount } end
        end)
    end
end
local buyEv = CreateFrame("Frame")
for _, e in ipairs({ "COMMODITY_PRICE_UPDATED", "COMMODITY_PURCHASE_SUCCEEDED", "COMMODITY_PURCHASE_FAILED",
    "AUCTION_HOUSE_PURCHASE_COMPLETED", "UNIT_SPELLCAST_SUCCEEDED" }) do
    if not (e:find("^UNIT_SPELLCAST") and buyEv.RegisterUnitEvent and pcall(buyEv.RegisterUnitEvent, buyEv, e, "player")) then pcall(buyEv.RegisterEvent, buyEv, e) end   -- your casts only
end
buyEv:SetScript("OnEvent", function(_, event, a1, a2, a3)
    if not ns.db then return end
    if event == "COMMODITY_PRICE_UPDATED" then
        if commodity then commodity.unit, commodity.total = a1, a2 end
    elseif event == "COMMODITY_PURCHASE_SUCCEEDED" then
        local c = commodity; commodity = nil
        if c and c.qty then
            local total = c.total or (c.unit and c.unit * c.qty)
            if total then ns.LedgerBought(c.id, c.qty, total, "AH") end
        end
    elseif event == "COMMODITY_PURCHASE_FAILED" then
        commodity = nil
    elseif event == "AUCTION_HOUSE_PURCHASE_COMPLETED" then
        local b = a1 and bids[a1]
        if b then bids[a1] = nil; ns.LedgerBought(b.id, 1, b.amount, "AH") end
    elseif event == "UNIT_SPELLCAST_SUCCEEDED" then
        if a1 == "player" and type(a3) == "number" then ns.LedgerCast(a3) end
    end
end)

------------------------------------------------------------------------
-- crafting
------------------------------------------------------------------------
-- what a recipe makes and uses: TwizCraft's recipe book first, else the game's
local function Recipe(spellID)
    local tc = TwizCraft
    if tc and tc.Char then
        local ok, c = pcall(tc.Char)
        if ok and c and c.profs then
            for _, p in pairs(c.profs) do
                local r = p.recipes and p.recipes[spellID]
                if r and r.out and r.reagents then
                    local list = {}
                    for _, g in ipairs(r.reagents) do list[#list + 1] = { id = g.id, qty = g.qty or 1 } end
                    return r.out, r.made or 1, list
                end
            end
        end
    end
    if C_TradeSkillUI and C_TradeSkillUI.GetRecipeSchematic then
        local ok, s = pcall(C_TradeSkillUI.GetRecipeSchematic, spellID, false)
        if ok and s and s.outputItemID then
            local list = {}
            for _, slot in ipairs(s.reagentSlotSchematics or {}) do
                local first = slot.reagents and slot.reagents[1]
                if first and first.itemID and (slot.reagentType == nil or slot.reagentType == 1) then
                    list[#list + 1] = { id = first.itemID, qty = slot.quantityRequired or 1 }
                end
            end
            return s.outputItemID, s.quantityMin or 1, list
        end
    end
end

function ns.LedgerCrafted(prod, made, reagents)
    if not (ns.db and prod and reagents) then return end
    local L = DB()
    local paid, own = 0, 0
    for _, g in ipairs(reagents) do
        local need = g.qty
        local s = L.stock[g.id]
        if s and s.q > 0 then
            -- bought stock can't be more than you still own (some may have been sold or used elsewhere)
            local have = (C_Item.GetItemCount(g.id, true) or 0) + need
            if s.q > have then s.c = s.c * have / s.q; s.q = have end
            local use = math.min(need, s.q)
            local unit = s.c / s.q
            paid = paid + use * unit
            s.q, s.c = s.q - use, s.c - use * unit
            if s.q <= 0 then L.stock[g.id] = nil end
            need = need - use
        end
        if need > 0 then own = own + need * MarketValue(g.id) end
    end
    local it = L.items[prod] or { made = 0, sold = 0, rev = 0, cogsPaid = 0, cogsOwn = 0, dep = 0, inQ = 0, inPaid = 0, inOwn = 0 }
    it.made, it.inQ = it.made + made, it.inQ + made
    it.inPaid, it.inOwn = it.inPaid + paid, it.inOwn + own
    it.t = time()
    L.items[prod] = it
    ns.ledgerChanged = true
end

function ns.LedgerCast(spellID)
    local prod, made, reagents = Recipe(spellID)
    if prod and reagents and #reagents > 0 then ns.LedgerCrafted(prod, made, reagents) end
end

------------------------------------------------------------------------
-- sales (called from Rates when a posted auction is sold or expires)
------------------------------------------------------------------------
function ns.LedgerSold(id, qty, net)
    local it = ns.db and DB().items[id]
    if not (it and it.inQ > 0 and qty and qty > 0) then return end
    local n = math.min(qty, it.inQ)
    local f = n / it.inQ
    local paid, own = it.inPaid * f, it.inOwn * f
    it.inQ, it.inPaid, it.inOwn = it.inQ - n, it.inPaid - paid, it.inOwn - own
    it.sold = it.sold + n
    it.rev = it.rev + (net or 0) * n / qty
    it.cogsPaid, it.cogsOwn = it.cogsPaid + paid, it.cogsOwn + own
    ns.ledgerChanged = true
end
function ns.LedgerExpired(id, deposit)
    local it = ns.db and DB().items[id]
    if it and deposit and deposit > 0 then it.dep = it.dep + deposit; ns.ledgerChanged = true end
end

------------------------------------------------------------------------
-- the numbers
------------------------------------------------------------------------
local function Verdict(e)
    if e.sold == 0 then return "|cff9aa1abNot sold yet|r", 0 end
    if e.margin >= 0.25 then return "|cff8fe08fGood|r", 1 end
    if e.margin >= 0.10 then return "|cfff0c45cOK|r", 2 end
    if e.margin >= 0 then return "|cffffb066Thin|r", 3 end
    return "|cffff7070Loss|r", 4
end

function ns.LedgerRows()
    local out = {}
    if not ns.db then return out end
    for id, it in pairs(DB().items) do
        local e = { itemID = id, made = it.made, sold = it.sold, rev = it.rev, paid = it.cogsPaid, own = it.cogsOwn,
            dep = it.dep, inQ = it.inQ, inCost = it.inPaid + it.inOwn }
        e.cost = e.paid + e.own
        e.profit = e.rev - e.cost - e.dep
        e.cashProfit = e.rev - e.paid - e.dep
        e.margin = e.rev > 0 and (e.profit / e.rev) or 0
        e.verdict, e.rank = Verdict(e)
        out[#out + 1] = e
    end
    table.sort(out, function(a, b)
        if (a.sold > 0) ~= (b.sold > 0) then return a.sold > 0 end
        return a.profit > b.profit
    end)
    return out
end

function ns.LedgerTotals()
    local t = { rev = 0, cost = 0, dep = 0, profit = 0, tied = 0, n = 0 }
    for _, e in ipairs(ns.LedgerRows()) do
        t.rev, t.cost, t.dep, t.profit = t.rev + e.rev, t.cost + e.cost, t.dep + e.dep, t.profit + e.profit
        t.tied, t.n = t.tied + e.inCost, t.n + 1
    end
    t.margin = t.rev > 0 and t.profit / t.rev or 0
    return t
end

ns.UI_RegisterLater = ns.UI_RegisterLater or {}
table.insert(ns.UI_RegisterLater, function(UI)
    UI.RegisterTab("PNL", {
        cols = {
            { title = "Crafted item", w = 180, j = "LEFT" },
            { title = "Made",   w = 42, j = "RIGHT" },
            { title = "Sold",   w = 42, j = "RIGHT" },
            { title = "Sales",  w = 82, j = "RIGHT" },
            { title = "Cost",   w = 82, j = "RIGHT" },
            { title = "Profit", w = 82, j = "RIGHT" },
            { title = "Margin", w = 54, j = "RIGHT" },
            { title = "Verdict", w = 80, j = "CENTER" },
        },
        list = function() return ns.LedgerRows() end,
        fill = function(row, e, c, ItemLabel)
            c[1]:SetText(ItemLabel(nil, nil, e.itemID))
            c[2]:SetText(e.made)
            c[3]:SetText(e.sold)
            if e.sold > 0 then
                c[4]:SetText(ns.Money(math.floor(e.rev)))
                c[5]:SetText(ns.Money(math.floor(e.cost + e.dep)))
                c[6]:SetText((e.profit >= 0 and "|cff8fe08f" or "|cffff7070-") .. ns.Money(math.floor(math.abs(e.profit))) .. "|r")
                c[7]:SetText(("%d%%"):format(math.floor(e.margin * 100 + 0.5)))
            else
                c[4]:SetText(""); c[5]:SetText(""); c[6]:SetText(""); c[7]:SetText("")
            end
            c[8]:SetText(e.verdict)
        end,
        tooltip = function(e)
            GameTooltip:AddLine(" ")
            if e.sold > 0 then
                GameTooltip:AddDoubleLine(("Sold %d - you got (after the 5%% cut)"):format(e.sold), ns.Money(math.floor(e.rev)), 1, 1, 1, 1, 1, 1)
                GameTooltip:AddDoubleLine("Materials you bought (AH / vendor)", "-" .. ns.Money(math.floor(e.paid)), 0.8, 0.8, 0.8, 1, 0.6, 0.6)
                GameTooltip:AddDoubleLine("Your own materials (at market value)", "-" .. ns.Money(math.floor(e.own)), 0.8, 0.8, 0.8, 1, 0.6, 0.6)
                if e.dep > 0 then GameTooltip:AddDoubleLine("Deposits lost on expired auctions", "-" .. ns.Money(math.floor(e.dep)), 0.8, 0.8, 0.8, 1, 0.6, 0.6) end
                GameTooltip:AddDoubleLine("Profit", ns.Money(math.floor(math.abs(e.profit))), 1, 0.82, 0, e.profit >= 0 and 0.56 or 1, e.profit >= 0 and 0.88 or 0.44, e.profit >= 0 and 0.56 or 0.44)
                GameTooltip:AddDoubleLine("Cash profit (own materials free)", ns.Money(math.floor(math.abs(e.cashProfit))), 0.7, 0.7, 0.7, 0.7, 0.7, 0.7)
                GameTooltip:AddLine("Good: 25%+ margin. OK: 10-25%. Thin: under 10%. Loss: below cost.", 0.6, 0.6, 0.6, true)
            end
            if e.inQ > 0 then
                GameTooltip:AddDoubleLine(("%d not sold yet - cost in them"):format(e.inQ), ns.Money(math.floor(e.inCost)), 0.7, 0.7, 0.7, 0.7, 0.7, 0.7)
            end
        end,
        stats = function()
            local t = ns.LedgerTotals()
            return {
                { "SALES", ns.Money(math.floor(t.rev)) },
                { "COST", ns.Money(math.floor(t.cost + t.dep)) },
                { "PROFIT", (t.profit < 0 and "-" or "") .. ns.Money(math.floor(math.abs(t.profit))), t.profit >= 0 and "green" or "red" },
                { "MARGIN", ("%d%%"):format(math.floor(t.margin * 100 + 0.5)) },
                { "UNSOLD", ns.Money(math.floor(t.tied)) },
            }
        end,
        summary = function()
            if #ns.LedgerRows() == 0 then
                return "Nothing tracked yet. Buy materials (AH or vendor), craft, post - each sale shows here with its profit and margin."
            end
        end,
    })
end)
