-- TwizSwap 1.0.0 / 1.1.0 (small bar) / 1.2.0 (LayerSwap as the engine): ask, accept, leave; host
local L = function(s) SIM.log[#SIM.log + 1] = s end
local sent, joined, inGroup, leader, members, invited, accepted, declined, left = {}, {}, false, false, 1, {}, 0, 0, 0
GetChannelName = function(n) if n == "layer" then return joined.layer and 5 or 0 end return 0 end
JoinChannelByName = function(n) joined[n] = true end
SendChatMessage = function(msg, kind, _, ch) sent[#sent + 1] = { msg = msg, kind = kind, ch = ch } end
IsInGroup = function() return inGroup end
IsInRaid = function() return false end
UnitIsGroupLeader = function() return leader end
GetNumGroupMembers = function() return members end
IsInInstance = function() return false, "none" end
IsInGuild = function() return true end
C_PartyInfo = { LeaveParty = function() inGroup = false; left = left + 1 end, InviteUnit = function(n) invited[#invited + 1] = n end }
AcceptGroup = function() accepted = accepted + 1 end
DeclineGroup = function() declined = declined + 1 end
local ns = SIM.LoadAddon(REPO .. "/TwizSwap", "TwizSwap")
SIM.Fire("ADDON_LOADED", "TwizSwap"); SIM.Fire("PLAYER_LOGIN"); SIM.Advance(1)
-- first press: not in the layer channel yet -> joins it in the same click and asks
ns.Swap("button")
L("ask 1: " .. tostring(sent[1] and sent[1].msg) .. " -> " .. ns.Status())
assert(joined.layer and sent[1] and sent[1].msg == "inv layer pls" and sent[1].ch == 5, "joined and asked in the same click")
-- a host's invite marked as our own layer: declined, still asking
SIM.Fire("PARTY_INVITE_REQUEST", "Samey", false, false, false, true, false)
assert(declined == 1 and accepted == 0 and ns.Ask() and not ns.Ask().inviter, "same layer declined")
-- another host: accepted, joined, left after the wait
SIM.Fire("PARTY_INVITE_REQUEST", "Hosty", false, false, false, true, true)
assert(accepted == 1 and ns.Ask().inviter == "Hosty", "accepted")
inGroup = true; SIM.Fire("GROUP_JOINED")
assert(ns.Ask().joinedAt, "joined")
SIM.Fire("SHARD_TRANSFER")
SIM.Advance(2.5)
assert(inGroup, "still in the group at 2.5 s")
SIM.Advance(1)
L("after the swap: " .. ns.Status())
assert(not inGroup and left == 1 and not ns.Ask(), "left the host's group")
-- in a group of your own: one click leaves it and asks
inGroup, sent = true, {}
ns.Swap("button")
assert(not inGroup and #sent == 1, "left the group and asked in the same click")
-- no cooldown: ask again at once
sent = {}; ns.Swap("button"); assert(#sent == 1, "again at once, no wait")
SIM.Advance(100)
SIM.Fire("CHAT_MSG_CHANNEL", "x", "y")   -- any event: the old ask expires
-- hosting: someone asks in the layer channel -> invited; a question isn't an ask
SIM.Fire("CHAT_MSG_CHANNEL", "inv layer pls", "Guesty", "", "", "", "", 0, 5, "layer")
SIM.Fire("CHAT_MSG_CHANNEL", "which layer is this?", "Asky", "", "", "", "", 0, 5, "layer")
SIM.Fire("CHAT_MSG_WHISPER", "can i get a layer inv", "Whispy")
L("hosted: " .. table.concat(invited, ", "))
assert(invited[1] == "Guesty" and invited[2] == "Whispy" and #invited == 2, "invited askers, not questions")
-- not while asking yourself, not in someone else's group
ns.Swap("button")
SIM.Fire("CHAT_MSG_CHANNEL", "inv layer", "Other", "", "", "", "", 0, 5, "layer")
assert(#invited == 2, "no hosting while asking")
SlashCmdList.TWIZSWAP("host off"); assert(not ns.db.host)
SlashCmdList.TWIZSWAP("leave off"); assert(ns.db.leaveAfter == false)
SlashCmdList.TWIZSWAP("leave 3"); assert(ns.db.leaveAfter == 3)
SlashCmdList.TWIZSWAP("general on"); sent = {}; ns.Swap("button")
assert(#sent == 2 and sent[2].ch == 1, "General too")
assert(ns.IsAsk("need layer swap pls", "general") and not ns.IsAsk("anyone know what layer the boss is on", "general"))
SlashCmdList.TWIZSWAP("log")

-- 1.1.0: the bar - left-click swaps, right-click toggles hosting
local bar = TwizSwapFrame
assert(bar and bar:GetWidth() <= 120 and bar:GetHeight() <= 22, "small bar")
local h = ns.db.host
bar:GetScript("OnClick")(bar, "RightButton")
assert(ns.db.host ~= h, "right-click: hosting")
inGroup = false; SIM.Advance(100); SIM.Fire("CHAT_MSG_CHANNEL", "x", "y")
sent = {}; bar:GetScript("OnClick")(bar, "LeftButton")
assert(#sent >= 1, "left-click: swap")
L("bar: " .. ns.Short())

-- 1.1.2: an unanswered ask ends by itself after 90 s, no event needed
ns.Swap("button"); assert(ns.Ask())
SIM.Advance(95)
assert(not ns.Ask() and ns.Short() ~= "Asking...", "ask expired on its own")
L("after 95 s: " .. ns.Status())

-- 1.2.0: with LayerSwap installed, a click is LayerSwap's own Swap and its windows stay hidden
local lsSwaps, lsHost = 0, 0
LayerSwapDB = { hosting = false }
local lsPanel = CreateFrame("Frame", "LayerSwapPanel"); lsPanel:Show()
local lsMini = CreateFrame("Button", "LayerSwapMini"); lsMini:Show()
local swapBtn = CreateFrame("Button", "LayerSwapPanelSwapButton")
swapBtn.GetText = function() return "Leave group & swap" end
local hostBtn = CreateFrame("Button", "LayerSwapPanelHostButton")
hostBtn:SetScript("OnClick", function() lsHost = lsHost + 1; LayerSwapDB.hosting = not LayerSwapDB.hosting end)
LayerSwap_SwapKey = function() lsSwaps = lsSwaps + 1 end
ns.KeepHidden()
assert(not lsPanel:IsShown() and not lsMini:IsShown(), "LayerSwap windows hidden")
lsMini:Show(); assert(not lsMini:IsShown(), "and kept hidden")
sent = {}
bar:GetScript("OnClick")(bar, "LeftButton")
assert(lsSwaps == 1 and #sent == 0, "click = LayerSwap's swap, nothing of our own sent")
bar:GetScript("OnClick")(bar, "RightButton")
assert(lsHost == 1 and LayerSwapDB.hosting, "right-click = LayerSwap's hosting")
ns.Refresh(); assert(ns.Short() == "Leave group & swap", "bar shows LayerSwap's button text")
-- no double hosting: TwizSwap's own host stays quiet
local before = #invited
ns.db.host = true
SIM.Fire("CHAT_MSG_CHANNEL", "inv layer pls", "Guest2", "", "", "", "", 0, 5, "layer")
assert(#invited == before, "TwizSwap doesn't host while LayerSwap does")
SlashCmdList.TWIZSWAP("own"); assert(not ns.UseLayerSwap())
SlashCmdList.TWIZSWAP("own"); assert(ns.UseLayerSwap())
L("LayerSwap engine: swaps " .. lsSwaps .. ", host toggles " .. lsHost)
