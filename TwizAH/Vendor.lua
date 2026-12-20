-- TwizAH 2.24.0: vendor prices on every item tooltip and the item page:
--   what a vendor pays you, what a vendor charges (learned when you visit merchants),
--   and whether buying from that vendor to sell on the AH makes a profit.
local _, ns = ...

-- { pays, cost, npc, zone, avail, ah, net, profit } or nil when there's nothing to say
function ns.VendorFlip(itemID)
    if not itemID then return nil end
    local out = {}
    local sell = select(11, C_Item.GetItemInfo(itemID))
    if sell and sell > 0 then out.pays = sell end
    local m = ns.db and ns.db.merchant and ns.db.merchant[itemID]
    if not m and TwizCraftDB and TwizCraftDB.merchant then m = TwizCraftDB.merchant[itemID] end
    if m and m.cost and m.cost > 0 then
        out.cost, out.npc, out.zone, out.avail = m.cost, m.npc, m.zone, m.avail
    end
    -- what the AH would really pay: the lowest price, never above the market value (same as Deals)
    local ah = ns.KnownPrice and ns.KnownPrice(itemID)
    local mkt = ns.db and ns.db.market and ns.db.market[itemID]
    if ah and type(mkt) == "table" and mkt.med then ah = math.min(ah, mkt.med) end
    if ah and ah > 0 then
        out.ah = ah
        local resale = math.max(1, ah - 1)
        out.net = math.floor(resale * (1 - ((ns.S and ns.S.ahCut) or 0.05)))
        if out.cost then out.profit = out.net - math.ceil(out.cost) end
    end
    if not (out.pays or out.cost) then return nil end
    return out
end

-- lines for a tooltip or the item page: { {left, right}, ... }
function ns.VendorLines(itemID)
    local v = ns.VendorFlip(itemID)
    if not v then return {} end
    local L = {}
    if v.pays then L[#L + 1] = { "Vendor pays you", ns.Money(v.pays) } end
    if v.cost then
        local who = v.npc and (" |cff7c838d" .. v.npc .. "|r") or ""
        L[#L + 1] = { "Vendor sells it for" .. who, ns.Money(math.ceil(v.cost)) }
        if v.net then
            if v.profit > 0 then
                L[#L + 1] = { "|cff8fe08fBuy from vendor, sell on AH|r", "|cff8fe08f+" .. ns.Money(v.profit) .. " each|r" }
            else
                L[#L + 1] = { "|cffff7070Vendor to AH: no profit|r", "|cffff7070-" .. ns.Money(-v.profit) .. " each|r" }
            end
        else
            L[#L + 1] = { "|cff7c838dVendor to AH: no AH price yet|r", "" }
        end
    end
    return L
end
