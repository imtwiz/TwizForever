-- Layout check: every TwizAH tab with data in it; reports overlapping or out-of-window text.
local LC = dofile(REPO .. "/tools/wowsim/layoutcheck.lua")
math.randomseed(7)
for id = 100000, 100400 do
    SIM.items[id] = { name = (id % 5 == 0) and ("Exceptionally Long Item Name Of The Bear " .. id) or ("Item " .. id), vendor = math.random(1, 500), classID = (id % 3 == 0) and 2 or 7, subID = id % 13, quality = 2, gear = (id % 3 == 0) }
    local ls = {}
    local base = math.random(10, 5000000)
    for k = 1, math.random(1, 12) do ls[#ls + 1] = { unit = math.floor(base * (0.4 + math.random())), qty = (id % 3 == 0) and 1 or math.random(1, 40), timeLeft = math.random(0, 3) } end
    SIM.ah[id] = { commodity = (id % 3 ~= 0), listings = ls }
end
for i = 1, 30 do SIM.PutInBags(100000 + i * 7, 5) end
-- the game's real money format: digits + coin icons
GetMoneyString = function(c, sep)
    local g, s, k = math.floor(c / 10000), math.floor(c / 100) % 100, c % 100
    local gs = tostring(g); if sep then gs = gs:reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", "") end
    local out = {}
    if g > 0 then out[#out + 1] = gs .. "|TInterface\\MoneyFrame\\UI-GoldIcon:0:0:2:0|t" end
    if s > 0 then out[#out + 1] = s .. "|TInterface\\MoneyFrame\\UI-SilverIcon:0:0:2:0|t" end
    if k > 0 or #out == 0 then out[#out + 1] = k .. "|TInterface\\MoneyFrame\\UI-CopperIcon:0:0:2:0|t" end
    return table.concat(out, " ")
end
local ns = SIM.LoadAddon(REPO .. "/TwizAH", "TwizAH")
SIM.Fire("ADDON_LOADED", "TwizAH"); SIM.Fire("PLAYER_LOGIN"); SIM.Advance(1)
GetMoney = function() return 98765432 end
AuctionHouseFrame.__shown = true
SIM.Fire("AUCTION_HOUSE_SHOW"); SIM.Advance(40)
SlashCmdList.DEPOSITWISE("fullscan"); SIM.Advance(60)
ns.ownedQueried = true
for i, k in ipairs({ "vendor", "hold", "x", "y" }) do
    ns.FlipDB().lots["f" .. i] = { id = 100000 + i * 5, name = "Exceptionally Long Item Name Of The Bear", gear = true, q = i % 2, n = 5, c = 123456789, target = 98765432, vend = 1234567,
        [k] = k == "vendor" and true or 98765432, low = 87654321, exp = 1, t = time(), posts = {} }
end
ns.FlipInvest(1234567)
ns.flipRun = { spent = 0, buys = 0, posts = 0 }
ns.owned = { { status = "CHECK", unit = 1234567, qty = 2, itemID = 100007, link = "[Item 100007]" } }
CheapUpgrades = { GetSpec = function() return { key = "CAT" } end, GetBudget = function() return 250000 end, results = {
  { link = "|cff1eff00|Hitem:1::::::|h[Exceptionally Long Leather Vest of the Monkey]|h|r", name = "Vest", equipLoc = "INVTYPE_CHEST", pct = 18.4, price = 1234567, reqLevel = 30 },
  { link = "[Belt]", name = "Belt", equipLoc = "INVTYPE_WAIST", pct = 7, price = 99999, reqLevel = 22 } } }
C_AddOns = C_AddOns or {}; C_AddOns.IsAddOnLoaded = function() return true end; C_AddOns.GetAddOnInfo = function() return "CheapUpgrades" end
GetInventoryItemTexture = function(_, s) return 100 + s end
GetInventoryItemLink = function(_, s) if s == 5 then return "|cff0070dd|Hitem:2::::::|h[Robe of the Long Name Archmagus]|h|r" end end
GetInventoryItemQuality = function() return 3 end
local VEST = "|cff1eff00|Hitem:1::::::|h[Exceptionally Long Leather Vest of the Monkey]|h|r"
local TIPS = {
  [VEST] = { "x", "Item Level 32", "121 Armor", "+11 Agility", "+3 Stamina", "+5 Intellect", "+12 Critical Strike Rating", "+7 Haste", "Use: Increases your movement speed by 50% for 10 sec while you are out of combat.", "Requires Level 30" },
  ["|cff0070dd|Hitem:2::::::|h[Robe of the Long Name Archmagus]|h|r"] = { "x", "Item Level 25", "88 Armor", "+6 Agility", "+4 Stamina", "+9 Spirit", "Equip: Restores 4 mana per 5 sec.", "Requires Level 20" },
}
C_TooltipInfo.GetHyperlink = function(link) local t = TIPS[link]; if not t then return nil end
  local out = {}; for _, x in ipairs(t) do out[#out + 1] = { leftText = x } end; return { lines = out } end
local f = TwizAHFrame
ns.UI.Show()
local seen, total = {}, 0
local function check(label)
    SIM.Advance(1)
    local n = 0
    for _, o in ipairs(SIM.allStubs) do if o.__kind == "FontString" and o.__text ~= "" then n = n + 1 end end
    for _, p in ipairs(LC.Check(f, SIM.allStubs)) do
        local key = label .. p
        if not seen[p] then seen[p] = true; total = total + 1; SIM.log[#SIM.log + 1] = (("[%s] %s"):format(label, p)) end
    end
end
local function checkAll(label)
for _, b in ipairs(f.tabBar.buttons) do
    ns.UI.SetTab(b.key); ns.UI.Refresh(); check(b.key .. label)
end
end
checkAll("")
do
  ns.UI.SetTab("UPGRADES"); ns.UI.Refresh(); SIM.Advance(1)
  local okF, errF = pcall(ns.FillUpgradePanel); SIM.log[#SIM.log+1] = "FILL " .. tostring(okF) .. " " .. tostring(errF)
  local P = ns.extraTabs.UPGRADES.__widgets[1]
  local d = P.detail
  local function show(n, o) local r = LC.Rect(o); SIM.log[#SIM.log+1] = ("RECT %-14s l=%d r=%d t=%d b=%d  %q"):format(n, r.l, r.r, r.t, r.b, LC.Plain(o.__text or "")) end
  show("frame", f); show("panel", P); show("card", d); show("cmp.left.name", d.cmp.left.name); show("cmp.right.sub", d.cmp.right.sub)
  show("row1.name", d.cmp.rows[1].name); show("row1.a", d.cmp.rows[1].a); show("row1.ch", d.cmp.rows[1].ch)
  show("line1.name", d.lines[1].name); show("line1.pct", d.lines[1].pct); show("line1.price", d.lines[1].price); show("line6", d.lines[6])
  show("gold", f.gold.text); show("toDefault", f.toDefault)
end
ns.UI.SetTab("DEALS"); ns.dealView = "BIDS"; ns.UI.Refresh(); check("DEALS/bids"); ns.dealView = nil
ns.UI.SetTab("UPGRADES"); ns.extraTabs.UPGRADES.buttons[1].onClick(); ns.UI.Refresh(); check("UPGRADES/list")
-- the item page sits 30 levels above the tab (opaque), so check it on its own
ns.db.merchant = ns.db.merchant or {}; ns.db.merchant[100005] = { cost = 123456, npc = "Exceptionally Long Vendor Name the Third" }
for _, sz in ipairs({ { 696, 420 }, { 720, 548 } }) do f:SetSize(sz[1], sz[2]); if f.__scripts.OnSizeChanged then f.__scripts.OnSizeChanged(f) end
ns.UI.SetTab("SEARCH"); ns.OpenItemPage({ itemID = 100005 }); SIM.Advance(3)
for _, p in ipairs(LC.Check(ns.ItemPageFrame(), SIM.allStubs)) do total = total + 1; SIM.log[#SIM.log + 1] = "[ITEM PAGE] " .. p end
ns.CloseItemPage()
end
ns.UI.SetTab("UPGRADES"); ns.OpenUpgrade(CheapUpgrades.results[1], 5); SIM.Advance(3)
for _, p in ipairs(LC.Check(ns.ItemPageFrame(), SIM.allStubs)) do total = total + 1; SIM.log[#SIM.log + 1] = "[UPGRADE PAGE] " .. p end
ns.CloseItemPage()
-- smallest window the grip allows, and a big one
for _, sz in ipairs({ { 696, 420 }, { 700, 480 }, { 1100, 800 } }) do
    f:SetSize(sz[1], sz[2]); if f.__scripts.OnSizeChanged then f.__scripts.OnSizeChanged(f) end
    checkAll((" @%dx%d"):format(sz[1], sz[2]))
end
SIM.log[#SIM.log + 1] = ("problems: " .. total)
local bad = {}
for _, l in ipairs(SIM.log) do if l:find("^%[") then bad[#bad + 1] = l end end
assert(total == 0, "layout problems: " .. total .. "\n" .. table.concat(bad, "\n"))
