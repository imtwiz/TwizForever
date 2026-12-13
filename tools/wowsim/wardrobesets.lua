-- TwizWardrobe 1.2.0: Heal and Travel sets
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
local function head() return GetInventoryItemID("player", 1) end
-- caster set = 101s (on now); heal set = 201s; travel set = 205 chest only
SlashCmdList.TWIZWARDROBE("save caster")
worn[1], bags[0][1] = bags[0][1], worn[1]                  -- put on head 201
SlashCmdList.TWIZWARDROBE("save heal")
worn[1], bags[0][1] = bags[0][1], worn[1]                  -- back to 101
-- travel form, no travel set yet: nothing
formID = 3; SIM.Fire("UPDATE_SHAPESHIFT_FORM"); SIM.Advance(3)
assert(head() == 101, "no travel set yet")
-- tree of life: heal set
formID = 2; SIM.Fire("UPDATE_SHAPESHIFT_FORM"); SIM.Advance(3)
L("tree: head " .. tostring(head())); assert(head() == 201, "tree wears heal")
-- caster with a caster set and heal mode off: caster set
formID = nil; SIM.Fire("UPDATE_SHAPESHIFT_FORM"); SIM.Advance(3)
assert(head() == 101, "caster wears caster")
-- heal mode on: caster form wears heal straight away
SlashCmdList.TWIZWARDROBE("heal"); SIM.Advance(3)
L("heal mode caster: head " .. tostring(head())); assert(head() == 201, "heal mode")
SlashCmdList.TWIZWARDROBE("heal"); SIM.Advance(3)
assert(head() == 101, "heal mode off")
-- travel set: chest 205 (the enchanted one first in bags? exact link wins)
worn[5], bags[0][2] = bags[0][2], worn[5]
SlashCmdList.TWIZWARDROBE("save travel")
worn[5], bags[0][2] = bags[0][2], worn[5]
assert(GetInventoryItemID("player", 5) == 105)
for _, id in ipairs({ 3, 4, 27, 29 }) do
  formID = nil; SIM.Fire("UPDATE_SHAPESHIFT_FORM"); SIM.Advance(3)
  assert(GetInventoryItemID("player", 5) == 105, "caster chest back")
  formID = id; SIM.Fire("UPDATE_SHAPESHIFT_FORM"); SIM.Advance(3)
  assert(GetInventoryItemID("player", 5) == 205, "travel form " .. id)
end
L("travel/aquatic/flight: chest 205")
-- no caster set: caster form wears heal
SlashCmdList.TWIZWARDROBE("clear caster")
formID = nil; SIM.Fire("UPDATE_SHAPESHIFT_FORM"); SIM.Advance(3)
assert(head() == 201, "no caster set -> heal")
-- marks include heal/travel items
assert(ns.SetItems()[201] and ns.SetItems()[205], "heal/travel items marked")
SlashCmdList.TWIZWARDROBE("list")
assert(not cursor, "cursor clean")
L("ok")
