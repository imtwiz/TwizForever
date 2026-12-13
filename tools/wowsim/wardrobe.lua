-- TwizWardrobe 1.0.0 / 1.1.0 (set items marked red in bags): a gear set per druid form
local L = function(s) SIM.log[#SIM.log + 1] = s end
local function link(id, ench) return ("|cff1eff00|Hitem:%d:%d:::::::60:::::|h[Item %d]|h|r"):format(id, ench or 0, id) end
-- gear on, bags, cursor
local worn = { [1] = link(101), [5] = link(105), [16] = link(116) }
local bags = { [0] = {} }
for i = 1, 16 do bags[0][i] = false end
bags[0][1] = link(201); bags[0][2] = link(205); bags[0][3] = link(216); bags[0][4] = link(205, 999)  -- same chest, enchanted
local cursor
C_Container = C_Container or {}
C_Container.GetContainerNumSlots = function(b) return bags[b] and #bags[b] or 0 end
C_Container.GetContainerItemInfo = function(b, s) local l = bags[b] and bags[b][s]; if l then return { itemID = tonumber(l:match("item:(%d+)")), hyperlink = l } end end
C_Container.PickupContainerItem = function(b, s) local l = bags[b][s]; if cursor then bags[b][s] = cursor.l; cursor = nil; if not l then return end end; bags[b][s] = false; cursor = { l = l, from = { b, s } } end
GetInventoryItemLink = function(_, slot) return worn[slot] or nil end
GetInventoryItemID = function(_, slot) return worn[slot] and tonumber(worn[slot]:match("item:(%d+)")) or nil end
PickupInventoryItem = function(slot)
  local old = worn[slot]; worn[slot] = cursor and cursor.l or nil
  if old and cursor then bags[cursor.from[1]][cursor.from[2]] = old end
  cursor = nil
end
ClearCursor = function() if cursor then bags[cursor.from[1]][cursor.from[2]] = cursor.l; cursor = nil end end
CursorHasItem = function() return cursor ~= nil end
local formID
GetShapeshiftFormID = function() return formID end
GetShapeshiftForm = function() return formID and 1 or 0 end
local combat = false
InCombatLockdown = function() return combat end
-- a mock Bagnon (BagBrother) item class: buttons call UpdateBorder when they redraw
BagBrother = { Item = { UpdateBorder = function(self) self.borderDrawn = true end } }
local function NewBagnonButton(id)
  local f = CreateFrame("Button")
  f.info = { itemID = id }
  f.UpdateBorder = function(self) return BagBrother.Item.UpdateBorder(self) end
  return f
end
local ns = SIM.LoadAddon(REPO .. "/TwizWardrobe", "TwizWardrobe")
SIM.Fire("ADDON_LOADED", "TwizWardrobe"); SIM.Fire("PLAYER_LOGIN"); SIM.Fire("PLAYER_ENTERING_WORLD"); SIM.Advance(1)
-- save caster set (what's on now), then put the bear gear on by hand and save it
SlashCmdList.TWIZWARDROBE("save caster")
worn, bags[0][1], bags[0][2], bags[0][3] = { [1] = link(201), [5] = link(205, 999), [16] = link(216) }, link(101), link(105), link(116)
bags[0][4] = link(205)
formID = 5; SIM.Fire("UPDATE_SHAPESHIFT_FORM"); SIM.Advance(1); SlashCmdList.TWIZWARDROBE("save bear")
-- shift to caster: caster set goes on
formID = nil; SIM.Fire("UPDATE_SHAPESHIFT_FORM"); SIM.Advance(3)
L(("caster: head %s chest %s weapon %s"):format(GetInventoryItemID("player", 1), GetInventoryItemID("player", 5), GetInventoryItemID("player", 16)))
assert(GetInventoryItemID("player", 1) == 101 and GetInventoryItemID("player", 5) == 105 and GetInventoryItemID("player", 16) == 116, "caster set on")
-- bear: the ENCHANTED chest (exact link) is picked over the plain one with the same ID
formID = 5; SIM.Fire("UPDATE_SHAPESHIFT_FORM"); SIM.Advance(3)
L("bear chest: " .. GetInventoryItemLink("player", 5))
assert(GetInventoryItemID("player", 1) == 201 and GetInventoryItemLink("player", 5):find("item:205:999") and GetInventoryItemID("player", 16) == 216, "bear set on, enchanted chest")
-- in a fight, shift to caster: weapon now, armor when the fight ends
combat = true; formID = nil; SIM.Fire("UPDATE_SHAPESHIFT_FORM"); SIM.Advance(3)
L(("in a fight (no change): head %s weapon %s"):format(GetInventoryItemID("player", 1), GetInventoryItemID("player", 16)))
assert(GetInventoryItemID("player", 16) == 216 and GetInventoryItemID("player", 1) == 201, "1.1.1: nothing changes in combat, weapons included")
combat = false; SIM.Fire("PLAYER_REGEN_ENABLED"); SIM.Advance(3)
assert(GetInventoryItemID("player", 1) == 101 and GetInventoryItemID("player", 5) == 105 and GetInventoryItemID("player", 16) == 116, "whole set after the fight")
L("after the fight: caster armor on")
-- travel form (another form ID): gear stays
formID = 3; GetShapeshiftFormInfo = function() return nil, true, true, 783 end
SIM.Fire("UPDATE_SHAPESHIFT_FORM"); SIM.Advance(3)
assert(GetInventoryItemID("player", 1) == 101, "travel form: nothing changes")
-- no cat set: shifting to cat changes nothing
formID = 1; SIM.Fire("UPDATE_SHAPESHIFT_FORM"); SIM.Advance(3)
assert(GetInventoryItemID("player", 1) == 101, "no cat set saved")
-- /ward off stops it
SlashCmdList.TWIZWARDROBE("off"); formID = 5; SIM.Fire("UPDATE_SHAPESHIFT_FORM"); SIM.Advance(3)
assert(GetInventoryItemID("player", 1) == 101, "off")
SlashCmdList.TWIZWARDROBE("list")
assert(not cursor, "cursor left clean")

-- 1.1.0: items in a set are marked red in Bagnon; others aren't; clearing the sets unmarks them
SlashCmdList.TWIZWARDROBE("on")
local inSet, notInSet = NewBagnonButton(201), NewBagnonButton(999)
inSet:UpdateBorder(); notInSet:UpdateBorder()
assert(inSet.borderDrawn and ns.MarkOf(inSet) and ns.MarkOf(inSet)[1]:IsShown(), "bear head marked red")
assert(not (ns.MarkOf(notInSet) and ns.MarkOf(notInSet)[1]:IsShown()), "other item not marked")
L("marks: bear head red, other item plain")
local sets = ns.SetItems()[201]
assert(sets and sets[1] == "Bear", "set name for the tooltip")
SlashCmdList.TWIZWARDROBE("mark")
assert(not ns.MarkOf(inSet)[1]:IsShown(), "/tw mark off hides them")
SlashCmdList.TWIZWARDROBE("mark")
assert(ns.MarkOf(inSet)[1]:IsShown(), "/tw mark on shows them")
SlashCmdList.TWIZWARDROBE("clear bear")
assert(not ns.MarkOf(inSet)[1]:IsShown(), "cleared set: mark gone")
local ok = ns.SetItems()[101] ~= nil
assert(ok, "caster items still marked")
