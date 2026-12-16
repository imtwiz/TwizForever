-- TwizAH 2.8.0: quest items you still need, looked up on the AH, bought with a click
local L = function(s) SIM.log[#SIM.log + 1] = s end
local G, S_ = 10000, 100
SIM.items[2589] = { name = "Linen Cloth", vendor = 13, classID = 7 }
SIM.items[750] = { name = "Tough Wolf Meat", vendor = 10, classID = 7 }
SIM.items[752] = { name = "Gnoll Paw", vendor = 0, classID = 12, bind = 4 }       -- quest drop: never on the AH
SIM.items[6256] = { name = "Fishing Pole", vendor = 5, classID = 2, bind = 0 }    -- single auctions
SIM.ah[2589] = { commodity = true, listings = { { unit = 10 * S_, qty = 4, owner = "A" }, { unit = 12 * S_, qty = 20, owner = "B" } } }
SIM.ah[750] = { commodity = true, listings = { { unit = 30 * S_, qty = 3, owner = "A" } } }
SIM.ah[6256] = { commodity = false, listings = { { unit = 50 * S_, qty = 1, owner = "A", auctionID = 9001 }, { unit = 70 * S_, qty = 1, owner = "B", auctionID = 9002 } } }
C_Item.GetItemMaxStackSizeByID = function(id) return id == 6256 and 1 or 20 end
SIM.quests = {
  { questID = 1, title = "Cloth for the Poor", objectives = { { type = "item", text = "Linen Cloth: 3/10", numRequired = 10, numFulfilled = 3, finished = false } } },
  { questID = 2, title = "Wolves at the Door", objectives = { { type = "monster", text = "Wolf slain: 2/10", numRequired = 10, numFulfilled = 2 },
      { type = "item", text = "Tough Wolf Meat: 0/8", numRequired = 8, numFulfilled = 0 } } },
  { questID = 3, title = "Gnoll Trouble", objectives = { { type = "item", text = "Gnoll Paw: 1/5", numRequired = 5, numFulfilled = 1 } } },
  { questID = 4, title = "Gone Fishin'", objectives = { { type = "item", text = "Fishing Pole: 0/1", numRequired = 1, numFulfilled = 0 } } },
  { questID = 5, title = "More Linen", objectives = { { type = "item", text = "Linen Cloth: 0/5", numRequired = 5, numFulfilled = 0 } } },
  { questID = 6, title = "Done Already", objectives = { { type = "item", text = "Linen Cloth: 5/5", numRequired = 5, numFulfilled = 5, finished = true } } },
}
-- Questie knows item IDs even for items the game hasn't loaded
QuestieLoader = { ImportModule = function(_, name)
  return { QueryQuestSingle = function(id, f)
    local map = { [1] = { 2589 }, [2] = { 750 }, [3] = { 752 }, [4] = { 6256 }, [5] = { 2589 } }
    if f == "objectives" and map[id] then return { {}, {}, { { map[id][1], "x" } } } end
  end } end }
local ns = SIM.LoadAddon(REPO .. "/TwizAH", "TwizAH")
SIM.Fire("ADDON_LOADED", "TwizAH"); SIM.Fire("PLAYER_LOGIN"); SIM.Advance(1)
ns.S.autoFullScan = false
local list = ns.BuildQuestNeeds()
local by = {}
for _, e in ipairs(list) do by[e.name] = e end
assert(by["Linen Cloth"] and by["Linen Cloth"].need == 12 and #by["Linen Cloth"].quests == 2, "linen: 7 + 5 across two quests")
assert(by["Tough Wolf Meat"] and by["Tough Wolf Meat"].need == 8, "wolf meat")
assert(not by["Gnoll Paw"], "quest drop left out")
assert(#list == 3, "three items: " .. #list)
-- open the AH: looked up automatically
AuctionHouseFrame.__shown = true
SIM.Fire("AUCTION_HOUSE_SHOW"); SIM.Advance(20)
local lin, wolf, pole = by["Linen Cloth"], by["Tough Wolf Meat"], by["Fishing Pole"]
L(("linen: on AH %d, cost %s | wolf: on AH %d for need %d, cost %s | pole %s"):format(lin.avail, ns.Money(lin.cost), wolf.avail, wolf.need, ns.Money(wolf.cost), ns.Money(pole.cost)))
assert(lin.avail == 24 and lin.cost == 4 * 10 * S_ + 8 * 12 * S_, "linen: cheapest 12 units")
assert(wolf.avail == 3 and wolf.cost == 3 * 30 * S_, "wolf: only 3 listed")
assert(pole.cost == 50 * S_, "pole: cheapest one")
-- the tab shows it
ns.UI.Show(); ns.UI.SetTab("QUESTS"); ns.UI.Refresh()
local sum = ns.extraTabs.QUESTS.summary()
L("summary: " .. sum)
assert(sum:find("3 quest items") and sum:find("1 not fully stocked"), "summary")
-- buy linen: click = quote, click = confirm
ns.BuyQuestItem(lin); SIM.Advance(1)
assert(ns.buy and ns.buy.stage == "ready" and ns.buy.qty == 12, "quoted 12 linen")
ns.BuyQuestItem(lin); SIM.Advance(1)
local confirmed
for _, c in ipairs(SIM.calls) do if c[1] == "ConfirmCommoditiesPurchase" and c[2] == 2589 and c[3] == 12 then confirmed = true end end
assert(confirmed and not ns.buy, "bought 12 linen")
-- wolf: buys the 3 there are
ns.BuyQuestItem(wolf); SIM.Advance(1); assert(ns.buy and ns.buy.qty == 3, "buys the 3 listed")
ns.BuyQuestItem(wolf); SIM.Advance(1)
-- pole: one click buys the cheapest auction
ns.BuyQuestItem(pole)
assert(SIM.bids and SIM.bids[1].id == 9001 and SIM.bids[1].amount == 50 * S_, "placed buyout on cheapest pole")
SlashCmdList.DEPOSITWISE("quests"); SIM.Advance(5)
L("ok")
