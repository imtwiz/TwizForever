-- TwizAH 2.5.0: ammo and class reagents are never auto-vendored or posted on the AH
-- 2.30.0: crafting reagents (Linen Cloth) sell as usual; /dw reagents on keeps them; poison vials are class reagents
local REPO = REPO
SIM.items[2512] = { name = "Rough Arrow", vendor = 1, classID = 6 }
SIM.items[17020] = { name = "Arcane Powder", vendor = 250, classID = 15 }
SIM.items[6265] = { name = "Soul Shard", vendor = 0, classID = 15 }
SIM.items[17031] = { name = "Rune of Teleportation", vendor = 250, classID = 5 }
SIM.items[2589] = { name = "Linen Cloth", vendor = 13, classID = 7 }
SIM.items[4306] = { name = "Burnt Shield", vendor = 40, classID = 4 }
SIM.items[3372] = { name = "Leaded Vial", vendor = 32, classID = 7 }
local ns = SIM.LoadAddon(REPO .. "/TwizAH", "TwizAH")
SIM.Fire("ADDON_LOADED", "TwizAH"); SIM.Fire("PLAYER_LOGIN"); SIM.Advance(2)
local function why(id) return tostring(ns.KeepSupply(id)) end
SIM.log[#SIM.log + 1] = ("arrow=%s powder=%s shard=%s rune=%s linen=%s"):format(why(2512), why(17020), why(6265), why(17031), why(2589))
assert(ns.KeepSupply(2512) == "ammo" and ns.KeepSupply(17020) == "class reagent"
    and ns.KeepSupply(17031) == "class reagent" and ns.KeepSupply(2589) == nil and ns.KeepSupply(3372) == "class reagent" and ns.KeepSupply(4306) == nil, "KeepSupply")
ns.S.keepSupplies = false
assert(ns.KeepSupply(2512) == nil, "setting off")
ns.S.keepSupplies = true
-- auto-vendor at a merchant: nothing has AH data, so everything with vendor value is a candidate
SIM.PutInBags(2512, 200); SIM.PutInBags(17020, 20); SIM.PutInBags(17031, 5); SIM.PutInBags(2589, 4); SIM.PutInBags(4306, 1); SIM.PutInBags(3372, 5)
for _, id in ipairs({ 2512, 17020, 17031, 2589, 4306, 3372 }) do ns.db.prices[id] = { p = 0, t = time() } end -- AH worthless: vendor wins
SIM.OpenMerchant(); SIM.Advance(3)
local sold = {}
for _, c in ipairs(SIM.calls) do
    if c[1] == "UseContainerItem" then
        local info = C_Container.GetContainerItemInfo(c[2], c[3])
        sold[#sold + 1] = info and SIM.items[info.itemID].name or (c[2] .. ":" .. c[3])
    end
end
SIM.log[#SIM.log + 1] = "vendored: " .. table.concat(sold, ", ")
for _, n in ipairs(sold) do assert(n ~= "Rough Arrow" and n ~= "Arcane Powder" and n ~= "Rune of Teleportation" and n ~= "Leaded Vial", "sold " .. n) end
local all = table.concat(SIM.log, "\n")
assert(#sold == 2 and all:find("Sold .-Linen Cloth") and all:find("Sold .-Burnt Shield"), "linen (crafting reagent) and the shield sell")
assert(all:find("Not vendored.-Leaded Vial.-%(class reagent%)"), "poison vials kept")
-- a class reagent is never posted, even if something asks ns.Post for it directly
ns.ahOpen = true
SIM.calls = {}
ns.Post({ itemID = 17020, qty = 20, isCommodity = true, locs = {}, result = { postUnit = 50, duration = 1 } })
for _, c in ipairs(SIM.calls) do assert(c[1] ~= "PostCommodity" and c[1] ~= "PostItem", "posted arcane powder") end
assert(table.concat(SIM.log, "\n"):find("Not posting .-class reagent"), "says why")
-- /dw reagents on keeps crafting reagents too; off again lets them sell
SlashCmdList.DEPOSITWISE("reagents on")
assert(ns.KeepSupply(2589) == "crafting reagent", "reagents on")
SlashCmdList.DEPOSITWISE("reagents off")
assert(ns.KeepSupply(2589) == nil and ns.KeepSupply(17020) == "class reagent", "reagents off; class reagents still kept")
assert(all:find("Not vendored.-Rough Arrow.-%(ammo%)"), "arrows kept")
