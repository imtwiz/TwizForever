-- TwizAH: Protect - things auto-vendor must never sell, even when a vendor
-- pays more than the AH:
--   * anything you bought (vendor or AH) in the last 2 hours - you bought it for a reason
--   * materials your profitable crafts need (Craft tab: Craft / Buy & craft)
--   * TwizCraft's current leveling plan (what you have and what you're buying)
--   * TwizChef's recipe ingredients
--   * ammo and class reagents (2.5.0) - never sold to a vendor or posted on the AH
-- (Quest items, profession tools and /dw exclude are handled elsewhere and still apply.)
local ADDON, ns = ...

local RECENT_SECONDS = 2 * 3600

local function Recent()
    ns.db.recentBuys = ns.db.recentBuys or {} -- [itemID] = time
    return ns.db.recentBuys
end

function ns.NoteBought(itemID)
    if itemID then Recent()[itemID] = time() end
end

local function CharKey()
    return (UnitName("player") or "?") .. "-" .. (GetRealmName() or "?")
end

-- 2.5.0: ammo and class reagents are your supplies, not loot: never vendored, never posted.
-- Class reagents: the game's "Reagent" item class plus the ones filed elsewhere.
local CLASS_REAGENTS = {
    [6265] = true,  -- Soul Shard
    [5565] = true, [16583] = true,                                   -- Infernal Stone, Demonic Figurine
    [17031] = true, [17032] = true, [17020] = true,                  -- Runes of Teleportation / Portals, Arcane Powder
    [17056] = true, [17028] = true, [17029] = true,                  -- Light Feather, Holy / Sacred Candle
    [17033] = true, [21177] = true,                                  -- Symbol of Divinity, Symbol of Kings
    [17030] = true, [17057] = true, [17058] = true,                  -- Ankh, Shiny Fish Scales, Fish Oil
    [17034] = true, [17035] = true, [17036] = true, [17037] = true, [17038] = true, -- rebirth seeds
    [17021] = true, [17026] = true, [22148] = true,                  -- Wild Berries, Wild Thornroot, Wild Quillvine
    [5140] = true, [5530] = true,                                    -- Flash Powder, Blinding Powder
    [2928] = true, [8924] = true, [2930] = true, [8923] = true, [5173] = true, -- poison reagents
    [3371] = true, [3372] = true, [8925] = true, [18256] = true,     -- 2.30.0: poison vials (filed as trade goods)
}
ns.CLASS_REAGENTS = CLASS_REAGENTS
local CLASS_REAGENT, CLASS_PROJECTILE, CLASS_TRADEGOODS = 5, 6, 7
-- 2.29.0 / 2.30.0: crafting reagents (cloth, herbs, ore, bars, leather...) sell as usual; turn
-- on /dw reagents to keep them too. Class reagents and ammo are kept either way (/dw supplies).
function ns.IsCraftingReagent(itemID)
    if not itemID then return false end
    local classID
    if C_Item and C_Item.GetItemInfoInstant then classID = select(6, C_Item.GetItemInfoInstant(itemID))
    elseif GetItemInfoInstant then classID = select(6, GetItemInfoInstant(itemID)) end
    if classID == CLASS_TRADEGOODS then return true end
    local info = C_Item and C_Item.GetItemInfo
    if info and select(17, info(itemID)) then return true end   -- isCraftingReagent
    if ns.RecipeUsesReagent and ns.RecipeUsesReagent(itemID) then return true end
    return false
end

function ns.KeepSupply(itemID)
    if not itemID then return nil end
    local S = ns.S
    if not (S and S.keepSupplies == false) then
        if CLASS_REAGENTS[itemID] then return "class reagent" end
        local classID
        if C_Item and C_Item.GetItemInfoInstant then classID = select(6, C_Item.GetItemInfoInstant(itemID))
        elseif GetItemInfoInstant then classID = select(6, GetItemInfoInstant(itemID)) end
        if classID == CLASS_PROJECTILE then return "ammo" end
        if classID == CLASS_REAGENT then return "class reagent" end
    end
    if S and S.keepCraftReagents == true and ns.IsCraftingReagent(itemID) then return "crafting reagent" end
    return nil
end

-- Built fresh for each merchant visit (cheap enough, and always current)
function ns.ProtectedSet()
    local set = {}
    local now = time()
    for id, t in pairs(Recent()) do
        if now - t <= RECENT_SECONDS then set[id] = "bought recently" else Recent()[id] = nil end
    end
    -- profitable crafts on the Craft tab
    if ns.SupplyNeeds then
        local ok, needs = pcall(ns.SupplyNeeds)
        for _, e in ipairs(ok and needs or {}) do set[e.itemID] = set[e.itemID] or "needed for a profitable craft" end
    end
    -- TwizCraft leveling plan
    local plan = TwizCraft and TwizCraft.currentPlan
    for _, e in ipairs(plan and plan.shop or {}) do
        if e.id then set[e.id] = set[e.id] or "in your TwizCraft plan" end
    end
    -- TwizChef recipes
    local ac = AutoChefDB and AutoChefDB.chars
    local char = ac and (ac[CharKey()] or nil)
    if not char and ac then
        -- TwizChef keys characters as "Name-Realm"; fall back to any character with your name
        local me = UnitName("player") or "?"
        for k, v in pairs(ac) do if k:sub(1, #me + 1) == me .. "-" then char = v; break end end
    end
    for _, r in pairs(char and char.recipes or {}) do
        for _, slot in ipairs(r.reagents or {}) do
            for _, id in ipairs(slot.ids or {}) do set[id] = set[id] or "an TwizChef ingredient" end
            if slot.id then set[slot.id] = set[slot.id] or "an TwizChef ingredient" end
        end
    end
    return set
end

------------------------------------------------------------------------
-- Watch purchases
------------------------------------------------------------------------
if BuyMerchantItem and hooksecurefunc then
    hooksecurefunc("BuyMerchantItem", function(index)
        local id = GetMerchantItemID and GetMerchantItemID(index)
        if id and ns.db then ns.NoteBought(id) end
    end)
end

local ev = CreateFrame("Frame")
pcall(ev.RegisterEvent, ev, "COMMODITY_PURCHASE_SUCCEEDED")
ev:SetScript("OnEvent", function()
    if not ns.db then return end
    -- whoever was buying: TwizAH's supplies or TwizCraft's shopping
    if ns.buy and ns.buy.itemID then ns.NoteBought(ns.buy.itemID) end
    local cr = TwizCraft and TwizCraft.ah
    if cr and cr.item and cr.item.id then ns.NoteBought(cr.item.id) end
end)
