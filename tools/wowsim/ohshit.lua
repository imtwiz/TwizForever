-- TwizOhShit 1.0.0: one key = best healthstone + best healing potion + class defensives
local L = function(s) SIM.log[#SIM.log + 1] = s end
combat = false
InCombatLockdown = function() return combat end
SIM.class = "DRUID"; SIM.level = 30
local lv = { [858] = 3, [929] = 12, [1710] = 21, [3928] = 35, [5512] = 1, [5511] = 1, [19004] = 12, [3827] = 22, [2589] = 1 }
SIM.items[858] = { name = "Lesser Healing Potion" }
SIM.items[929] = { name = "Healing Potion" }
SIM.items[1710] = { name = "Greater Healing Potion" }
SIM.items[3928] = { name = "Superior Healing Potion" }      -- too high level for now
SIM.items[5512] = { name = "Minor Healthstone" }
SIM.items[19004] = { name = "Lesser Healthstone" }
SIM.items[3827] = { name = "Mana Potion" }
SIM.items[2589] = { name = "Linen Cloth" }
local real = C_Item.GetItemInfo
C_Item.GetItemInfo = function(id)
  local r = { real(id) }
  if r[1] then r[4] = 10 + (lv[id] or 0); r[5] = lv[id] or 1 end
  return unpack(r, 1, 14)
end
GetItemInfo = C_Item.GetItemInfo
local known = { Barkskin = 22812, ["Frenzied Regeneration"] = 22842 }
C_Spell = C_Spell or {}
C_Spell.GetSpellInfo = function(n) if known[n] then return { spellID = known[n], iconID = 136097 } end end
IsPlayerSpell = function(id) for _, v in pairs(known) do if v == id then return true end end return false end
for _, id in ipairs({ 858, 929, 1710, 3928, 5512, 19004, 3827, 2589 }) do SIM.PutInBags(id, 3) end
local ns = SIM.LoadAddon(REPO .. "/TwizOhShit", "TwizOhShit")
SIM.Fire("ADDON_LOADED", "TwizOhShit"); SIM.Fire("PLAYER_LOGIN"); SIM.Advance(1)
local m = TwizOhShitButton:GetAttribute("macrotext")
L(m:gsub("\n", " | "))
assert(m:find("/use item:19004") and m:find("/use item:1710"), "best stone and best usable potion")
assert(not m:find("item:3928") and not m:find("item:929\n") and not m:find("item:3827"), "not too-high, not worse, no mana by default")
assert(m:find("/cast Barkskin") and m:find("/cast Frenzied Regeneration") and not m:find("Survival"), "known defensives only")
assert(TwizOhShitButton:GetAttribute("type") == "macro" and #m <= 255, "macro under 255")
assert(m:find("^#showtooltip\n/use item:19004"), "stone first")
-- level up: superior potion now
SIM.level = 35; SIM.Fire("PLAYER_LEVEL_UP"); SIM.Advance(1)
assert(TwizOhShitButton:GetAttribute("macrotext"):find("item:3928"), "better potion after level up")
-- used the last greater... bags change in a fight: wait for the end
combat = true
SIM.bags = {}; SIM.PutInBags(858, 2); SIM.Fire("BAG_UPDATE_DELAYED"); SIM.Advance(1)
assert(TwizOhShitButton:GetAttribute("macrotext"):find("item:3928"), "not rebuilt in a fight")
combat = false; SIM.Fire("PLAYER_REGEN_ENABLED"); SIM.Advance(1)
m = TwizOhShitButton:GetAttribute("macrotext")
assert(m:find("item:858") and not m:find("item:3928") and not m:find("Healthstone"), "rebuilt after: " .. m)
-- mana + extra
SlashCmdList.TWIZOHSHIT("mana"); SIM.PutInBags(3827, 2); SIM.Fire("BAG_UPDATE_DELAYED"); SIM.Advance(1)
assert(TwizOhShitButton:GetAttribute("macrotext"):find("item:3827"), "mana potion")
known["Nature's Grasp"] = 16689
SlashCmdList.TWIZOHSHIT("add Nature's Grasp")
assert(TwizOhShitButton:GetAttribute("macrotext"):find("/cast Nature's Grasp"), "extra spell")
SlashCmdList.TWIZOHSHIT("remove nature's grasp")
assert(not TwizOhShitButton:GetAttribute("macrotext"):find("Grasp"), "removed")
-- priest: shield on yourself
SIM.class = "PRIEST"; known["Power Word: Shield"] = 17; SIM.Fire("SPELLS_CHANGED"); SIM.Advance(1)
assert(TwizOhShitButton:GetAttribute("macrotext"):find("/cast %[@player%] Power Word: Shield"), "@player")
SlashCmdList.TWIZOHSHIT("hide"); assert(not TwizOhShitButton:IsShown())
SlashCmdList.TWIZOHSHIT("")
L("ok")
