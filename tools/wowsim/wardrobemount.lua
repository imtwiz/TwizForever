-- TwizWardrobe 1.4.0: riding gear on while mounted, off after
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
-- like the game: an empty cursor picks up what you're wearing, and dropping it on a worn slot trades places
PickupInventoryItem = function(slot)
  local old = worn[slot]
  if not cursor then
    if old then worn[slot] = nil; cursor = { l = old, inv = slot } end
    return
  end
  worn[slot] = cursor.l
  if cursor.inv then worn[cursor.inv] = old elseif old then bags[cursor.from[1]][cursor.from[2]] = old end
  cursor = nil
end
ClearCursor = function()
  if cursor and cursor.inv then worn[cursor.inv] = cursor.l elseif cursor then bags[cursor.from[1]][cursor.from[2]] = cursor.l end
  cursor = nil
end
local mounted = false
IsMounted = function() return mounted end
local SPELL = { [2366] = "Herb Gathering" }
C_Spell = C_Spell or {}
C_Spell.GetSpellName = function(id) return SPELL[id] end
UnitChannelInfo = function() end
UnitCastingInfo = function() end
for i = 1, 16 do bags[0][i] = false end
-- normal: boots 108, gloves 110, trinkets 113 / 114. riding: boots 208, gloves 210, carrot 213. cat: chest 305, boots 308
-- gather: gloves 410
worn = { [5] = link(105), [8] = link(108), [10] = link(110), [13] = link(113), [14] = link(114), [16] = link(116) }
local function W(s) return worn[s] and tonumber(worn[s]:match("item:(%d+)")) end
local function is(b, g, t1, t2, why)
  local got = ("%s %s %s %s"):format(tostring(W(8)), tostring(W(10)), tostring(W(13)), tostring(W(14)))
  L(why .. ": " .. got); assert(got == ("%d %d %d %d"):format(b, g, t1, t2), why .. " got " .. got)
end
local function mount(on, t) mounted = on; SIM.Fire("PLAYER_MOUNT_DISPLAY_CHANGED"); SIM.Advance(t or 3) end
local function form(id, t) formID = id; SIM.Fire("UPDATE_SHAPESHIFT_FORM"); SIM.Advance(t or 4) end
local tw = SlashCmdList.TWIZWARDROBE
local normal = worn
local function put(t) local o = {}; for k, v in pairs(worn) do o[k] = v end; for k, v in pairs(t) do o[k] = link(v) end; worn = o end
-- no mount set: mounting does nothing
mount(true); is(108, 110, 113, 114, "no set"); mount(false)
-- save the sets
put({ [8] = 208, [10] = 210, [13] = 213 }); tw("save mount")
local n = 0; for _ in pairs(ns.db.sets.mount) do n = n + 1 end; assert(n == 4, "only boots, gloves, trinkets")
put({ [8] = 308, [5] = 305, [13] = 113 }); worn[10] = nil; worn[13] = nil; tw("save cat")   -- cat set without gloves or trinket 1
put({ [10] = 410 }); local w = worn; worn = { [10] = link(410) }; tw("save gather")
worn = normal
for i, id in ipairs({ 208, 210, 213, 308, 305, 410 }) do bags[0][i] = link(id) end
-- on and off
mount(true); is(208, 210, 213, 114, "mounted"); mount(false); is(108, 110, 113, 114, "dismounted")
-- no event: the two-second check catches it
mounted = true; SIM.Advance(5); is(208, 210, 213, 114, "polled on"); mounted = false; SIM.Advance(5); is(108, 110, 113, 114, "polled off")
-- dismount and remount at once: the gear on its way back is what counts as yours
mount(true); mount(false, 0.2); mount(true); is(208, 210, 213, 114, "remounted"); mount(false); is(108, 110, 113, 114, "quick remount")
-- riding past a herb changes nothing; dismounting to pick it, the gather set goes on, then the normal gear
GameTooltip.NumLines = function() return 2 end
GameTooltipTextLeft2 = { GetText = function() return "Herbalism" end }
GameTooltip.GetName = function() return "GameTooltip" end
GameTooltip.GetItem = function() return nil end
mount(true); GameTooltip.__scripts.OnShow(GameTooltip); SIM.Advance(2); is(208, 210, 213, 114, "herb while riding")
mount(false, 0.2); SIM.Fire("UNIT_SPELLCAST_START", "player", "g", 2366); SIM.Advance(4); assert(W(10) == 410, "gather gloves, " .. tostring(W(10)))
SIM.Advance(30); is(108, 110, 113, 114, "after the herb")
-- gathering, then mounting before the 20 seconds are up
SIM.Fire("UNIT_SPELLCAST_START", "player", "g", 2366); SIM.Advance(2); mount(true); SIM.Advance(30); is(208, 210, 213, 114, "gather then ride")
mount(false); is(108, 110, 113, 114, "gather then ride, off")
-- shifting to cat straight off the mount: cat set, and the slots it lacks get the old gear, not riding gear
mount(true); mounted = false; form(1); is(308, 110, 113, 114, "cat off the mount"); assert(W(5) == 305)
form(nil); put({ [5] = 105, [8] = 108 }); bags[0] = { link(208), link(210), link(213), link(308), link(305), link(410) }; for i = 7, 16 do bags[0][i] = false end
-- knocked off in a fight, shift cat, back to caster: riding gear comes off when it ends
mount(true); combat = true; mount(false); is(208, 210, 213, 114, "in a fight"); form(1); form(nil)
combat = false; SIM.Fire("PLAYER_REGEN_ENABLED"); SIM.Advance(4); is(108, 110, 113, 114, "after the fight")
-- fight starts halfway through the change back
mount(true); mounted = false; SIM.Fire("PLAYER_MOUNT_DISPLAY_CHANGED"); SIM.Advance(0.15); combat = true; SIM.Advance(3)
combat = false; SIM.Fire("PLAYER_REGEN_ENABLED"); SIM.Advance(4); is(108, 110, 113, 114, "fight mid-change")
-- switched off while riding: the gear still comes back, and the next ride changes nothing
mount(true); tw("off"); mount(false); is(108, 110, 113, 114, "off while riding"); mount(true); is(108, 110, 113, 114, "switched off"); mount(false); tw("on")
-- the carrot in slot 1 pushed your first trinket to slot 2
ns.db.sets.mount[14] = link(113)
mount(true); is(208, 210, 213, 113, "trinkets moved over"); mount(false); is(108, 110, 113, 114, "trinkets back in their own slots")
tw("save riding all"); n = 0; for _ in pairs(ns.db.sets.mount) do n = n + 1 end; assert(n == 6, "all slots " .. n)
ns.db.sets.mount = { [8] = link(208), [10] = link(210), [13] = link(213), [14] = link(114) }
-- /reload while riding (last: here the old copy keeps running too)
mount(true); assert(ns.db.mountBefore, "kept for a reload")
ns = SIM.LoadAddon(REPO .. "/TwizWardrobe", "TwizWardrobe")
SIM.Fire("ADDON_LOADED", "TwizWardrobe"); SIM.Fire("PLAYER_LOGIN"); SIM.Fire("PLAYER_ENTERING_WORLD"); SIM.Advance(3)
is(208, 210, 213, 114, "reloaded riding"); mount(false); is(108, 110, 113, 114, "reloaded, off"); assert(not ns.db.mountBefore)
assert(not cursor, "cursor clean")
L("ok")
