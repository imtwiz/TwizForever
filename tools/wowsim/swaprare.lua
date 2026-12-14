-- TwizSwap 1.3.0: a dead rare flashes the bar; one click swaps
local L = function(s) SIM.log[#SIM.log + 1] = s end
IsInInstance = function() return false, "none" end
IsInGroup = function() return false end
local units = {}
UnitExists = function(u) return units[u] ~= nil end
UnitClassification = function(u) return units[u] and units[u].c end
UnitIsDead = function(u) return units[u] and units[u].dead end
UnitIsPlayer = function() return false end
UnitName = function(u) if u == "player" then return "Twiz" end return units[u] and units[u].name end
local swaps = 0
LayerSwap_SwapKey = function() swaps = swaps + 1 end
local sounds = 0
PlaySound = function() sounds = sounds + 1 end
SOUNDKIT = { RAID_WARNING = 8959 }
local vigs = {}
C_VignetteInfo = { GetVignettes = function() local t = {} for g in pairs(vigs) do t[#t + 1] = g end return t end,
  GetVignetteInfo = function(g) return vigs[g] end }
local ns = SIM.LoadAddon(REPO .. "/TwizSwap", "TwizSwap")
SIM.Fire("ADDON_LOADED", "TwizSwap"); SIM.Fire("PLAYER_LOGIN"); SIM.Advance(1)
local f = TwizSwapFrame
assert(ns.Short() ~= "Rare dead - swap", "idle")
-- a live rare: nothing
units.target = { c = "rare", dead = false, name = "Ripscale" }
SIM.Fire("PLAYER_TARGET_CHANGED"); assert(not ns.RareAlert(), "alive rare: nothing")
-- a dead normal mob: nothing
units.target = { c = "normal", dead = true, name = "Murloc" }
SIM.Fire("PLAYER_TARGET_CHANGED"); assert(not ns.RareAlert(), "normal mob: nothing")
-- a dead rare: alert, bar says so, sound
units.target = { c = "rare", dead = true, name = "Ripscale" }
SIM.Fire("PLAYER_TARGET_CHANGED")
L("bar: " .. ns.Short() .. ", sounds " .. sounds)
assert(ns.RareAlert() == "Ripscale" and ns.Short() == "Rare dead - swap" and sounds == 1, "alert")
-- same rare again: no second alert
SIM.Fire("PLAYER_TARGET_CHANGED"); assert(sounds == 1, "once per rare")
-- click: swaps, alert cleared
f:Click("LeftButton")
assert(swaps == 1 and not ns.RareAlert(), "click swaps and clears")
-- hidden bar shows for the alert and hides again after
SlashCmdList.TWIZSWAP("hide"); assert(not f:IsShown())
units.nameplate3 = { c = "rareelite", dead = true, name = "Gruff" }
SIM.Fire("NAME_PLATE_UNIT_ADDED", "nameplate3")
assert(f:IsShown() and ns.RareAlert() == "Gruff", "bar shown for the alert")
SIM.Advance(61); ns.Refresh()
assert(not ns.RareAlert() and not f:IsShown(), "alert ends after a minute, bar hidden again")
-- map marker says dead
vigs.v1 = { name = "Old Grizzlegut", isDead = true }
SIM.Fire("VIGNETTES_UPDATED"); assert(ns.RareAlert() == "Old Grizzlegut", "vignette")
ns.ClearRare()
-- new layer: the same rare alerts again
SIM.Fire("SHARD_TRANSFER"); units.target = { c = "rare", dead = true, name = "Ripscale" }
SIM.Fire("PLAYER_TARGET_CHANGED"); assert(ns.RareAlert() == "Ripscale", "again after a layer change")
-- off
SlashCmdList.TWIZSWAP("rares"); assert(not ns.RareAlert())
units.target = { c = "rare", dead = true, name = "Other" }; SIM.Fire("PLAYER_TARGET_CHANGED")
assert(not ns.RareAlert(), "off")
-- in an instance: nothing
SlashCmdList.TWIZSWAP("rares"); IsInInstance = function() return true, "party" end
units.target = { c = "rare", dead = true, name = "Inst" }; SIM.Fire("PLAYER_TARGET_CHANGED")
assert(not ns.RareAlert(), "instance")
L("ok")
