-- TwizAH 2.5.0: ammo and class reagents are never auto-vendored or posted on the AH
local REPO = REPO
SIM.items[2512] = { name = "Rough Arrow", vendor = 1, classID = 6 }
SIM.items[17020] = { name = "Arcane Powder", vendor = 250, classID = 15 }
SIM.items[6265] = { name = "Soul Shard", vendor = 0, classID = 15 }
SIM.items[17031] = { name = "Rune of Teleportation", vendor = 250, classID = 5 }
SIM.items[2589] = { name = "Linen Cloth", vendor = 13, classID = 7 }
local ns = SIM.LoadAddon(REPO .. "/TwizAH", "TwizAH")
SIM.Fire("ADDON_LOADED", "TwizAH"); SIM.Fire("PLAYER_LOGIN"); SIM.Advance(2)
local function why(id) return tostring(ns.KeepSupply(id)) end
SIM.log[#SIM.log + 1] = ("arrow=%s powder=%s shard=%s rune=%s linen=%s"):format(why(2512), why(17020), why(6265), why(17031), why(2589))
assert(ns.KeepSupply(2512) == "ammo" and ns.KeepSupply(17020) == "class reagent"
    and ns.KeepSupply(17031) == "class reagent" and ns.KeepSupply(2589) == nil, "KeepSupply")
ns.S.keepSupplies = false
assert(ns.KeepSupply(2512) == nil, "setting off")
ns.S.keepSupplies = true
-- auto-vendor at a merchant: nothing has AH data, so everything with vendor value is a candidate
SIM.PutInBags(2512, 200); SIM.PutInBags(17020, 20); SIM.PutInBags(17031, 5); SIM.PutInBags(2589, 4)
for _, id in ipairs({ 2512, 17020, 17031, 2589 }) do ns.db.prices[id] = { p = 0, t = time() } end -- AH worthless: vendor wins
SIM.OpenMerchant(); SIM.Advance(3)
local sold = {}
for _, c in ipairs(SIM.calls) do
    if c[1] == "UseContainerItem" then
        local info = C_Container.GetContainerItemInfo(c[2], c[3])
        sold[#sold + 1] = info and SIM.items[info.itemID].name or (c[2] .. ":" .. c[3])
    end
end
SIM.log[#SIM.log + 1] = "vendored: " .. table.concat(sold, ", ")
for _, n in ipairs(sold) do assert(n ~= "Rough Arrow" and n ~= "Arcane Powder" and n ~= "Rune of Teleportation", "sold " .. n) end
local all = table.concat(SIM.log, "\n")
assert(#sold == 1 and all:find("Sold .-Linen Cloth"), "linen should still sell")
assert(all:find("Not vendored.-Rough Arrow.-%(ammo%)"), "arrows kept")
