-- TwizWardrobe 1.3.0: Fishing and Gathering sets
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
local SPELL = { [7620] = "Fishing", [2366] = "Herb Gathering", [2575] = "Mining", [100] = "Fireball" }
C_Spell = C_Spell or {}
C_Spell.GetSpellName = function(id) return SPELL[id] end
local channeling = false
UnitChannelInfo = function() return channeling and "Fishing" or nil end
UnitCastingInfo = function() return nil end
local function mh() return GetInventoryItemID("player", 16) end
local function head() return GetInventoryItemID("player", 1) end
-- fishing set: pole 216 in main hand; gathering set: head 201
worn[16], bags[0][3] = bags[0][3], worn[16]; SlashCmdList.TWIZWARDROBE("save fish"); worn[16], bags[0][3] = bags[0][3], worn[16]
worn[1], bags[0][1] = bags[0][1], worn[1]; SlashCmdList.TWIZWARDROBE("save gathering"); worn[1], bags[0][1] = bags[0][1], worn[1]
assert(mh() == 116 and head() == 101, "start in normal gear")
-- another spell: nothing
SIM.Fire("UNIT_SPELLCAST_SENT", "player", "", "g", 100); SIM.Advance(1); assert(mh() == 116, "fireball: nothing")
-- cast Fishing (fails without pole): pole goes on
SIM.Fire("UNIT_SPELLCAST_FAILED", "player", "g", 7620); SIM.Advance(1)
L("fishing: main hand " .. tostring(mh())); assert(mh() == 216, "pole on")
-- keep fishing: stays on past a minute while casting every 30 s
for _ = 1, 3 do SIM.Advance(30); SIM.Fire("UNIT_SPELLCAST_CHANNEL_START", "player", "g", 7620) end
assert(mh() == 216, "still fishing")
-- still channeling past the minute: stays
channeling = true; SIM.Advance(65); assert(mh() == 216, "channeling keeps it"); channeling = false
-- stop: back to the old weapon a minute later
SIM.Advance(70); L("after fishing: main hand " .. tostring(mh())); assert(mh() == 116, "weapon back")
-- gathering by tooltip: a herb under the mouse
GameTooltip.NumLines = function() return 2 end
GameTooltipTextLeft2 = { GetText = function() return "Herbalism" end }
GameTooltip.GetName = function() return "GameTooltip" end
GameTooltip.GetItem = function() return nil end
GameTooltip.__scripts.OnShow(GameTooltip); SIM.Advance(1)
L("herb hover: head " .. tostring(head())); assert(head() == 201, "gathering head on")
SIM.Fire("UNIT_SPELLCAST_START", "player", "g", 2366); SIM.Advance(15); assert(head() == 201, "still gathering")
SIM.Advance(25); assert(head() == 101, "back after 20 s")
-- a form set wins when it ends: caster set saved -> caster set goes on
SlashCmdList.TWIZWARDROBE("save caster")
SIM.Fire("UNIT_SPELLCAST_SENT", "player", "", "g", 2575); SIM.Advance(1); assert(head() == 201)
SIM.Advance(30); assert(head() == 101, "caster set back")
-- shapeshift while fishing: form set (none for cat) -> old gear back
SIM.Fire("UNIT_SPELLCAST_SENT", "player", "", "g", 7620); SIM.Advance(1); assert(mh() == 216)
formID = 1; SIM.Fire("UPDATE_SHAPESHIFT_FORM"); SIM.Advance(2); assert(mh() == 116, "cat ends fishing")
-- in cat: casting fishing doesn't start it
SIM.Fire("UNIT_SPELLCAST_SENT", "player", "", "g", 7620); SIM.Advance(1); assert(mh() == 116, "not in cat")
formID = nil; SIM.Fire("UPDATE_SHAPESHIFT_FORM"); SIM.Advance(2)
-- fight starts while fishing: gear changes when it ends
SIM.Fire("UNIT_SPELLCAST_SENT", "player", "", "g", 7620); SIM.Advance(1); assert(mh() == 216)
combat = true; SIM.Advance(70); assert(mh() == 216, "nothing in a fight")
combat = false; SIM.Fire("PLAYER_REGEN_ENABLED"); SIM.Advance(2); assert(mh() == 116, "after the fight")
-- /tw fish by hand on and off
SlashCmdList.TWIZWARDROBE("fish"); SIM.Advance(1); assert(mh() == 216)
SlashCmdList.TWIZWARDROBE("fish"); SIM.Advance(1); assert(mh() == 116)
assert(ns.SetItems()[216] and ns.SetItems()[201], "marked")
assert(not cursor, "cursor clean")
L("ok")
