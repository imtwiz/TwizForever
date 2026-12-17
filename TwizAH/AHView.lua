-- TwizAH 2.13.0: TwizAH replaces the Auction House window.
--
-- When the AH opens, TwizAH takes its place and the game's window is tucked away: it stays open (closing
-- it would close the AH and stop every scan and purchase) but is shrunk to nothing and invisible.
--   * TwizAH's "Default AH" button (top right) switches to the game's window; that window gets a
--     "TwizAH" button (top right) to switch back.
--   * "Find it on the AH" clicks switch to the game's window, because the search shows there.
--   * TwizAH's close button closes the AH; Esc still closes it too.
-- /dw replace off goes back to the old way: the game's window with TwizAH beside it.
local ADDON, ns = ...

ns.ahView = nil      -- "TWIZ" or "BLIZZ" while the AH is open
local saved          -- the game window's scale/alpha before it was tucked away
local backBtn

local function AHF() return _G.AuctionHouseFrame end

local function Tuck(on)
    local f = AHF()
    if not f then return end
    if on then
        if not saved then saved = { scale = f:GetScale(), alpha = f:GetAlpha(), mouse = f:IsMouseEnabled() } end
        f:SetAlpha(0)
        f:SetScale(0.001)
        f:EnableMouse(false)
    elseif saved then
        f:SetScale(saved.scale or 1)
        f:SetAlpha(saved.alpha or 1)
        f:EnableMouse(saved.mouse ~= false)
        saved = nil
    end
end

local function UIFrame() return ns.UI and ns.UI._frame and ns.UI._frame() end

-- the game window's button back to TwizAH
local function BackButton()
    local f = AHF()
    if not f or backBtn then return backBtn end
    backBtn = ns.Skin.Button(f, "TwizAH", "primary", 80, 22, function() ns.ShowTwizAH() end)
    local closeX = f.CloseButton or _G.AuctionHouseFrameCloseButton
    if closeX then backBtn:SetPoint("RIGHT", closeX, "LEFT", -4, 0) else backBtn:SetPoint("TOPRIGHT", f, "TOPRIGHT", -30, -2) end
    backBtn:SetFrameLevel((f:GetFrameLevel() or 1) + 20)
    backBtn:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
        GameTooltip:SetText("Back to TwizAH")
        GameTooltip:Show()
    end)
    backBtn:SetScript("OnLeave", GameTooltip_Hide)
    return backBtn
end

-- TwizAH in the AH window's place
function ns.ShowTwizAH()
    if not ns.ahOpen then return end
    local f = AHF()
    -- where the game's window is on screen (read before it's tucked away)
    local left, top, fes
    if f and not saved and f:IsShown() then left, top, fes = f:GetLeft(), f:GetTop(), f:GetEffectiveScale() end
    ns.ahView = "TWIZ"
    ns.UI.Show()
    local tw = UIFrame()
    if tw and left and top and fes then
        local tes = tw:GetEffectiveScale()
        tw:ClearAllPoints()
        tw:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", left * fes / tes, top * fes / tes)
    end
    Tuck(true)
    if tw and tw.toDefault then tw.toDefault:Show() end
    if backBtn then backBtn:Hide() end
end

-- the game's own window (TwizAH hides; its button on that window brings TwizAH back)
function ns.ShowDefaultAH(quiet)
    if not ns.ahOpen then return end
    ns.ahView = "BLIZZ"
    Tuck(false)
    local b = BackButton()
    if b then b:Show() end
    ns.UI.Hide()
    if not quiet then return end
    if not ns.searchHinted then
        ns.searchHinted = true
        ns.Print("Showing the search in the game's AH window - click TwizAH (top right) to come back.")
    end
end

function ns.AHBackButton() return backBtn end

function ns.CloseAH()
    local f = AHF()
    if f and HideUIPanel then HideUIPanel(f)
    elseif C_AuctionHouse and C_AuctionHouse.CloseAuctionHouse then C_AuctionHouse.CloseAuctionHouse() end
end

local ev = CreateFrame("Frame")
ev:RegisterEvent("AUCTION_HOUSE_SHOW")
ev:RegisterEvent("AUCTION_HOUSE_CLOSED")
ev:SetScript("OnEvent", function(_, event)
    if event == "AUCTION_HOUSE_SHOW" then
        if not (ns.S and ns.S.replaceAH ~= false) then
            ns.ahView = nil
            local tw = UIFrame(); if tw and tw.toDefault then tw.toDefault:Hide() end
            return
        end
        -- the game's window finishes opening first
        C_Timer.After(0, function() if ns.ahOpen then ns.ShowTwizAH() end end)
    else
        ns.ahView = nil
        Tuck(false)
        if backBtn then backBtn:Hide() end
        local tw = UIFrame(); if tw and tw.toDefault then tw.toDefault:Hide() end
    end
end)
