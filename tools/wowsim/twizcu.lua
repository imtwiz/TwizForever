-- TwizForever 1.4.0: Cheap Upgrades follows your talents (Balance points -> Balance upgrades)
local L = function(s) SIM.log[#SIM.log + 1] = s end
local tree = 1
local specs = { BALANCE = "Balance", CAT = "Cat", BEAR = "Bear", RESTO = "Restoration" }
CheapUpgrades = {
  chardb = { spec = "RESTO" },
  Talents = { MainTree = function() return tree end },
  TalentData = { specs = { ["DRUID.BALANCE"] = { tree = 1 }, ["DRUID.CAT"] = { tree = 2 }, ["DRUID.BEAR"] = { tree = 2 }, ["DRUID.RESTO"] = { tree = 3 }, ["PRIEST.HOLY"] = { tree = 2 } } },
}
local CU = CheapUpgrades
function CU:GetClass() return "DRUID" end
function CU:GetSpec() return { key = self.chardb.spec, name = specs[self.chardb.spec] } end
function CU:SetSpec(k) self.chardb.spec = k end
local NS = SIM.LoadAddon(REPO .. "/TwizForever", "TwizForever")
SIM.Fire("ADDON_LOADED", "TwizForever"); SIM.Fire("PLAYER_LOGIN"); SIM.Fire("PLAYER_ENTERING_WORLD"); SIM.Advance(2)
L("Balance talents -> " .. CU.chardb.spec)
assert(CU.chardb.spec == "BALANCE" and CU.chardb.watchSpecs.BALANCE, "Balance talents: Balance upgrades")
assert(table.concat(SIM.log, "\n"):find("Cheap Upgrades now shows upgrades for Balance"), "says so")
tree = 3; SIM.Fire("ACTIVE_TALENT_GROUP_CHANGED"); SIM.Advance(2)
L("Restoration talents -> " .. CU.chardb.spec); assert(CU.chardb.spec == "RESTO")
CU.chardb.spec = "BEAR"; tree = 2; SIM.Fire("ACTIVE_TALENT_GROUP_CHANGED"); SIM.Advance(2)
L("Feral talents, you had Bear -> " .. CU.chardb.spec); assert(CU.chardb.spec == "BEAR", "Feral keeps Bear")
tree = 3; SIM.Fire("ACTIVE_TALENT_GROUP_CHANGED"); SIM.Advance(2); assert(CU.chardb.spec == "RESTO")
tree = 2; SIM.Fire("ACTIVE_TALENT_GROUP_CHANGED"); SIM.Advance(2)
L("Feral from Resto -> " .. CU.chardb.spec); assert(CU.chardb.spec == "CAT", "Feral from elsewhere: Cat")
-- /twiz cu: off - your own choice stays
SlashCmdList.TWIZFOREVER("cu"); tree = 1; SIM.Fire("ACTIVE_TALENT_GROUP_CHANGED"); SIM.Advance(2)
assert(CU.chardb.spec == "CAT", "off: no change")
SlashCmdList.TWIZFOREVER("cu"); SIM.Advance(0.1)
assert(CU.chardb.spec == "BALANCE", "on again: follows right away")
L("ok")
