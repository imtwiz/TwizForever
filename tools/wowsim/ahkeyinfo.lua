-- TwizAH 2.32.1: never search for an item before the game has its details (the game's own sell
-- panel errors "attempt to index local 'itemKeyInfo'" when results arrive for an unloaded item)
local L = function(s) SIM.log[#SIM.log + 1] = s end
local S_ = 100
SIM.items[2589] = { name = "Linen Cloth", vendor = 13, classID = 7 }
SIM.items[4306] = { name = "Silk Cloth", vendor = 38, classID = 7 }
SIM.ah[2589] = { commodity = true, listings = { { unit = 10 * S_, qty = 100, owner = "A" } } }
SIM.ah[4306] = { commodity = true, listings = { { unit = 40 * S_, qty = 100, owner = "A" } } }
local ns = SIM.LoadAddon(REPO .. "/TwizAH", "TwizAH")
SIM.Fire("ADDON_LOADED", "TwizAH"); SIM.Fire("PLAYER_LOGIN"); SIM.Advance(1)
ns.S.autoFullScan = false
AuctionHouseFrame.__shown = true
SIM.Fire("AUCTION_HOUSE_SHOW"); SIM.Advance(2)
-- Silk Cloth's details aren't loaded on the first ask
local loaded = { [4306] = false }
local askedAt = {}
local realInfo = C_AuctionHouse.GetItemKeyInfo
C_AuctionHouse.GetItemKeyInfo = function(key)
  if loaded[key.itemID] == false then
    askedAt[key.itemID] = askedAt[key.itemID] or GetTime()
    if GetTime() - askedAt[key.itemID] < 0.25 then return nil end
    loaded[key.itemID] = true
  end
  return realInfo(key)
end
local order = {}
local realSend = C_AuctionHouse.SendSearchQuery
C_AuctionHouse.SendSearchQuery = function(key, ...)
  local ready = not (loaded[key.itemID] == false) or (askedAt[key.itemID] and GetTime() - askedAt[key.itemID] >= 0.25)
  order[#order + 1] = key.itemID .. (ready and "" or "(unloaded!)")
  return realSend(key, ...)
end
local got = {}
ns.QueueLookup(4306, C_AuctionHouse.MakeItemKey(4306), true, function(r) got[4306] = r end)
ns.QueueLookup(2589, C_AuctionHouse.MakeItemKey(2589), true, function(r) got[2589] = r end)
SIM.Advance(6)
L("search order: " .. table.concat(order, ", "))
assert(not table.concat(order, ","):find("unloaded"), "searched an item the game hadn't loaded")
assert(order[1] == "2589" and order[2] == "4306", "Silk waits for its details, Linen goes first: " .. table.concat(order, ","))
assert(got[4306] and got[2589], "both still get their prices")
L("ok")
-- 2.34.1: a lookup a purchase is waiting on (Auto Flip's price check) isn't sent behind the whole queue
-- while its details load
loaded[4306], askedAt[4306] = false, nil
order = {}; got = {}
for i = 1, 30 do ns.QueueLookup(2589, C_AuctionHouse.MakeItemKey(2589), true, function() end) end
local doneAt
ns.QueueLookup(4306, C_AuctionHouse.MakeItemKey(4306), true, function(r) got[4306] = r; doneAt = doneAt or GetTime() end, true)
local t0 = GetTime()
SIM.Advance(60)
local pos; for i, v in ipairs(order) do if v:match("^4306") then pos = i; break end end
L(("urgent check searched at position %s, answered after %.1fs"):format(tostring(pos), (doneAt or 999) - t0))
assert(pos and pos <= 3 and not order[pos]:find("unloaded"), "urgent check goes first once loaded: " .. tostring(pos))
assert(doneAt and doneAt - t0 < 3, "answered in seconds")
L("ok2")
