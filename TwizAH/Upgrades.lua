-- TwizAH 2.10.0: Upgrades tab - cheap gear upgrades for your spec, from the Cheap Upgrades addon.
--
-- Cheap Upgrades (by KanIkkeKodeUI, All Rights Reserved) does all the scoring - stat weights for your
-- spec, Pawn, weapon pairs. TwizAH only shows the list it already worked out (CheapUpgrades.results)
-- inside the TwizAH window; nothing of Cheap Upgrades is copied or changed. Cheap Upgrades reads
-- TwizAH's full AH scan by itself, so one scan feeds both.
-- If Cheap Upgrades is installed but turned off, the tab has a button to turn it on and reload.
local ADDON, ns = ...

local CU_NAME = "CheapUpgrades"

local function CU() return _G.CheapUpgrades end

local function Installed()
    local get = (C_AddOns and C_AddOns.GetAddOnInfo) or GetAddOnInfo
    if not get then return false end
    local ok, name = pcall(get, CU_NAME)
    return ok and name ~= nil
end

local function Loaded()
    local f = (C_AddOns and C_AddOns.IsAddOnLoaded) or IsAddOnLoaded
    return (f and f(CU_NAME)) and CU() ~= nil
end

local SLOT = {
    INVTYPE_HEAD = "Head", INVTYPE_NECK = "Neck", INVTYPE_SHOULDER = "Shoulder", INVTYPE_CLOAK = "Back",
    INVTYPE_CHEST = "Chest", INVTYPE_ROBE = "Chest", INVTYPE_WRIST = "Wrist", INVTYPE_HAND = "Hands",
    INVTYPE_WAIST = "Waist", INVTYPE_LEGS = "Legs", INVTYPE_FEET = "Feet", INVTYPE_FINGER = "Ring",
    INVTYPE_TRINKET = "Trinket", INVTYPE_WEAPON = "One-hand", INVTYPE_2HWEAPON = "Two-hand",
    INVTYPE_WEAPONMAINHAND = "Main hand", INVTYPE_WEAPONOFFHAND = "Off hand", INVTYPE_HOLDABLE = "Off hand",
    INVTYPE_SHIELD = "Shield", INVTYPE_RANGED = "Ranged", INVTYPE_RANGEDRIGHT = "Ranged", INVTYPE_THROWN = "Thrown",
    INVTYPE_RELIC = "Relic",
}

-- Cheap Upgrades' results, one row each (a weapon pair is one row)
local function Rows()
    local cu = CU()
    local out = {}
    if not cu then return out end
    local results = (cu.altMode and cu.view and cu.view.results) or cu.results or {}
    for i, r in ipairs(results) do
        if type(r) == "table" then
            local row = { idx = i, pct = r.pct, gain = r.gain, price = r.price or r.cost }
            if r.pair and r.main then
                row.link, row.name, row.icon = r.main.link, r.main.name, r.main.icon
                row.other = r.off and (r.off.name or r.off.link)
                row.slot = "Weapons"
                row.reqLevel = r.main.reqLevel
                row.pair = r
            else
                row.link, row.name, row.icon = r.link, r.name, r.icon
                row.slot = SLOT[r.equipLoc or ""] or r.slot and tostring(r.slot) or ""
                row.reqLevel = r.reqLevel
            end
            out[#out + 1] = row
        end
    end
    return out
end
ns.UpgradeRows = Rows

local function TurnOnAndReload()
    local enable = (C_AddOns and C_AddOns.EnableAddOn) or EnableAddOn
    if not enable then ns.Print("Turn on Cheap Upgrades in the AddOns list, then /reload."); return end
    pcall(enable, CU_NAME, UnitName("player"))
    ns.Print("Cheap Upgrades turned on for this character - reloading...")
    if ReloadUI then ReloadUI() end
end
ns.TurnOnCheapUpgrades = TurnOnAndReload

ns.UI_RegisterLater = ns.UI_RegisterLater or {}
table.insert(ns.UI_RegisterLater, function(UI)
    UI.RegisterTab("UPGRADES", {
        cols = {
            { title = "Item",    w = 230, j = "LEFT" },
            { title = "Slot",    w = 90,  j = "LEFT" },
            { title = "Better",  w = 70,  j = "RIGHT" },
            { title = "Price",   w = 95,  j = "RIGHT" },
            { title = "Level",   w = 50,  j = "RIGHT" },
        },
        list = function() return Rows() end,
        fill = function(row, d, c, ItemLabel)
            if d.icon then row.icon:SetTexture(d.icon) end
            local label = d.link or d.name or "?"
            if d.other then label = label .. " |cff9aa1ab+ " .. d.other .. "|r" end
            c[1]:SetText(label)
            c[2]:SetText("|cff9aa1ab" .. (d.slot or "") .. "|r")
            c[3]:SetText(d.pct and ("|cff40ff40+%d%%|r"):format(math.floor(d.pct + 0.5)) or "")
            c[4]:SetText(d.price and ns.Money(d.price) or "")
            local lvl = d.reqLevel
            local me = UnitLevel("player") or 1
            c[5]:SetText(lvl and ((lvl > me and "|cffffb040" or "") .. lvl .. (lvl > me and "|r" or "")) or "")
            row.sel:Hide()
        end,
        tooltip = function(d)
            if d.link then GameTooltip:SetHyperlink(d.link) end
            GameTooltip:AddLine(" ")
            if d.pct then GameTooltip:AddLine(("About %d%% better than what you wear in that slot (Cheap Upgrades)."):format(math.floor(d.pct + 0.5)), 0.4, 1, 0.4, true) end
            if d.other then GameTooltip:AddLine("Weapon pair with " .. d.other .. ".", 1, 1, 1, true) end
            if d.reqLevel and d.reqLevel > (UnitLevel("player") or 1) then
                GameTooltip:AddLine(("You can wear it at level %d."):format(d.reqLevel), 1, 0.7, 0.25, true)
            end
            GameTooltip:AddLine("Click to find it on the AH.", 0.6, 0.6, 0.6)
        end,
        onClick = function(d)
            if not ns.ahOpen then ns.Print("Open the Auction House first."); return end
            ns.SearchAHFor({ name = d.name or (d.link and C_Item.GetItemInfo(d.link)) })
        end,
        summary = function()
            if not Loaded() then
                if Installed() then return "Cheap Upgrades is turned off for this character. Click Turn On (it reloads your UI)." end
                return "Cheap Upgrades isn't installed. This tab shows its gear upgrades for your spec once it is."
            end
            local cu = CU()
            local list = Rows()
            local spec = cu.GetSpec and select(2, pcall(cu.GetSpec, cu))
            local budget = cu.GetBudget and select(2, pcall(cu.GetBudget, cu))
            local specText = type(spec) == "string" and spec or "your spec"
            if #list == 0 then
                return ("No upgrades yet for %s. Run a Full AH Scan - Cheap Upgrades reads it too."):format(specText)
            end
            return ("%d cheap upgrade%s for %s%s, from Cheap Upgrades. Click a row to find it on the AH."):format(
                #list, #list == 1 and "" or "s", specText,
                type(budget) == "number" and budget > 0 and (" (up to %s each)"):format(ns.Money(budget)) or "")
        end,
        buttons = {
            { text = "Full AH Scan", width = 110, onClick = function() ns.StartFullScan() end,
              tooltip = function() GameTooltip:SetText("One full AH scan feeds TwizAH and Cheap Upgrades (it reads the scan by itself).") end },
            { text = "Turn On Cheap Upgrades", width = 190, kind = "primary",
              onClick = function()
                  if Loaded() then
                      if SlashCmdList and SlashCmdList.CHEAPUPGRADES then SlashCmdList.CHEAPUPGRADES("") end
                  else TurnOnAndReload() end
              end,
              label = function() return Loaded() and "Cheap Upgrades window" or "Turn On Cheap Upgrades" end,
              tooltip = function()
                  if Loaded() then
                      GameTooltip:SetText("Open Cheap Upgrades' own window: spec, stat weights, max price, alts.")
                  else
                      GameTooltip:SetText("Turn Cheap Upgrades on for this character and reload your UI.")
                  end
              end },
        },
    })
end)
