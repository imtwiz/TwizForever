-- TwizAH 2.28.0: Craft tab icons don't flip between "?" and the real icon, and no row or tooltip
-- ever says "item 1234" - an item's name, icon and link are kept once known, loads asked once.
local L = function(s) SIM.log[#SIM.log + 1] = s end
local S_ = 100
SIM.items[2589] = { name = "Linen Cloth", vendor = 13, classID = 7, icon = 132903 }
SIM.items[2996] = { name = "Bolt of Linen Cloth", vendor = 25, classID = 7, icon = 132889 }
SIM.items[2321] = { name = "Fine Thread", vendor = 25, classID = 7, icon = 132891, uncached = true }
SIM.ah[2589] = { commodity = true, listings = { { unit = 10 * S_, qty = 100, owner = "A" } } }
local ns = SIM.LoadAddon(REPO .. "/TwizAH", "TwizAH")
SIM.Fire("ADDON_LOADED", "TwizAH"); SIM.Fire("PLAYER_LOGIN"); SIM.Advance(1)
ns.S.autoFullScan = false
ns.db.market[2589] = { min = 10 * S_, med = 10 * S_, t = time(), s = 3 }
local rows = {
  { kind = "FLIP", verdict = "FLIP", n = 5, diff = 500,
    parts = { { id = 2589, n = 10, how = "AH", value = 100 }, { id = 2321, n = 5, how = "vendor", value = 125 } },
    r = { out = 2996, name = "Bolt of Linen Cloth", spell = 1, made = 1, reagents = { { id = 2589, qty = 2 }, { id = 2321, qty = 1 } } } },
}
ns.CraftList = function() return rows end
AuctionHouseFrame.__shown = true
SIM.Fire("AUCTION_HOUSE_SHOW"); SIM.Advance(2)
ns.UI.Show(); ns.UI.SetTab("CRAFT"); ns.UI.Refresh(); SIM.Advance(1)
-- the game forgets items now and then: every other GetItemInfo answers "not loaded"
local real, flip = C_Item.GetItemInfo, false
C_Item.GetItemInfo = function(id) flip = not flip; if flip then return nil end return real(id) end
GetItemInfo = C_Item.GetItemInfo
local asks = {}
local realAsk = C_Item.RequestLoadItemDataByID
C_Item.RequestLoadItemDataByID = function(id) asks[id] = (asks[id] or 0) + 1; return realAsk(id) end
local row = ns.UI.Rows()[1]
local seen = {}
for i = 1, 12 do
  ns.UI.Refresh(); SIM.Advance(0.5)
  seen[#seen + 1] = tostring(row.icon:GetTexture())
end
L("icons over 12 refreshes: " .. table.concat(seen, ","))
for _, t in ipairs(seen) do assert(t == "132889", "icon flipped to " .. t) end
for id, n in pairs(asks) do assert(n <= 1, ("item %d asked to load %d times"):format(id, n)) end
-- the row and its tooltip name things - never "item 2321"
local txt = row.cells[1]:GetText() or ""
assert(not txt:find("item %d"), "row: " .. txt)
local lines = {}
GameTooltip.AddDoubleLine = function(_, a, b) lines[#lines + 1] = (a or "") end
GameTooltip.AddLine = function(_, a) lines[#lines + 1] = (a or "") end
local ok, err = pcall(row:GetScript("OnEnter"), row); L("onenter: " .. tostring(ok) .. " " .. tostring(err))
local all = table.concat(lines, "\n"); for _, x in ipairs(lines) do L("tip: " .. x) end
assert(not all:find("item %d"), "tooltip says item ####:\n" .. all)
assert(all:find("Linen Cloth") and (all:find("Fine Thread") or all:find("Loading")), "tooltip names the materials:\n" .. all)
L("ok")
