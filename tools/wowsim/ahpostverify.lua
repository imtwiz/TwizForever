-- TwizAH 2.23.0: "Posted" only once the AH takes it; dropped or refused posts go back on the list
local L = function(s) SIM.log[#SIM.log + 1] = s end
local ns = SIM.LoadAddon(REPO .. "/TwizAH", "TwizAH")
SIM.Fire("ADDON_LOADED", "TwizAH"); SIM.Fire("PLAYER_LOGIN"); SIM.Advance(1)
ns.S.keepReagents = false -- 2.29.0: these test posting with cloth and bars as sample items
ns.S.autoFullScan = false; ns.S.autoScanBags = false
SIM.items[2589] = { name = "Linen Cloth", vendor = 13, classID = 7 }
SIM.PutInBags(2589, 20)
AuctionHouseFrame.__shown = true; SIM.Fire("AUCTION_HOUSE_SHOW"); SIM.Advance(1)
local loc = ItemLocation:CreateFromBagAndSlot(0, 1)
for k, sl in pairs(SIM.bags) do if sl.id == 2589 then local b, s = k:match("(%d+):(%d+)"); loc = ItemLocation:CreateFromBagAndSlot(tonumber(b), tonumber(s)) end end
local function item() return { itemID = 2589, link = "[Linen Cloth]", isCommodity = true, qty = 20, locs = { loc },
  result = { postUnit = 99, duration = 2, deposit = 5, netIfSold = 1800, vendorTotal = 260, verdict = "POST" } } end
local function said(pat) for i = #SIM.log, 1, -1 do if SIM.log[i]:find(pat) then return true end end return false end
-- 1. dropped silently (too fast): no "Posted", back on the list after 4 s
SIM.postDrop = true
local a = item(); ns.Post(a); SIM.Advance(1)
assert(a.posted and not said("Posted"), "waiting, nothing claimed yet")
SIM.Advance(4)
assert(not a.posted and said("Didn't post"), "dropped post is reported and back on the list")
L("dropped: reported")
SIM.postDrop = nil
-- 2. refused with an error
SIM.postError = "You can't post that many."
local b = item(); ns.Post(b); SIM.Advance(1)
assert(not b.posted and said("can't post that many"), "error shown")
SIM.postError = nil
-- an unrelated error while a post is on its way doesn't fail it
SIM.postDrop = true
local e = item(); ns.Post(e); SIM.Advance(0.2)
SIM.Fire("UI_ERROR_MESSAGE", 0, "Not enough energy"); SIM.Advance(0.2)
assert(e.posted, "unrelated error ignored")
SIM.Advance(5); SIM.postDrop = nil
-- 3. goes up: "Posted", items leave the bags
local posts0 = ns.session.posts
local c = item(); ns.Post(c); SIM.Advance(1)
assert(c.posted and said("Posted") and ns.session.posts == posts0 + 1 and C_Item.GetItemCount(2589) == 0, "real post counted once")
-- 4. AH busy: nothing sent
SIM.PutInBags(2589, 5)
SIM.throttleStuckUntil = GetTime() + 2
local d = item(); d.qty = 5; ns.Post(d); SIM.Advance(0.1)
assert(not d.posted and said("still busy"), "busy: not sent")
L("ok")
