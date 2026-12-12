TwizQuest 1.4.0 - which quests to do, in what order, for the most XP/hour

NEW IN 1.27.1
  - Closest-first now really goes to the nearest quest: solo, the route is
    built nearest-first from every quest worth doing (1.27.0 only reordered
    the quests picked for the most XP an hour, so a quest right next to you
    could be left out), on foot - your hearthstone no longer makes a quest by
    your inn count as close. Objectives TwizQuest can't place go last.

NEW IN 1.27.0
  - Solo, the route goes to the closest stop next: still the quests worth the
    most XP an hour, but always the nearest ready pick-up, kill area or
    turn-in first (by travel time, flights and hearthstone included). Group
    plans keep the group order. /tq closest turns it off.

NEW IN 1.26.2
  - The guides use Questie's own race/class test, which knows WoW Forever's
    races (Skyborne's flag isn't 2^(race ID - 1)); faction quests were still
    hidden for those characters.
  - /tq dungeon check: for every quest in your log, which guide it's in and why.

NEW IN 1.26.1
  - Fix: the dungeon and zone guides hid every quest limited to one faction
    (WoW Forever's race masks are too big for the game's bit math), so
    Krol'dok Stronghold, City of Dalaran, Ruins of Lordaeron, the Excavation
    Site, the Shaper's Terrace and most classic dungeons were missing.

NEW IN 1.26.0
  - Dungeon guide covers WoW Forever's nine new dungeons: The Hall of Thanes,
    Ruins of Lordaeron, Excavation Site: Wetlands, City of Dalaran, The
    Drowned City, Krol'dok Stronghold, Alcaz Prison, Blackmaw Hold and The
    Shaper's Terrace - listed even if your Questie doesn't know them as
    dungeons yet. The six Shaper's Terrace quests (which Questie files under
    Un'Goro Crater) now show under the dungeon.

NEW IN 1.25.0
  - Zone guide is sorted by distance: the quest chains whose next step
    (turn-in, objective or pick-up) is closest to you come first, with the
    yards shown next to each chain. Level-locked / later chains follow,
    finished ones stay at the bottom. It re-sorts every couple of seconds as
    you move.

NEW IN 1.24.0
  - Zone guide: /tq zone (or "more" > Zone quests, or the TwizForever menu).
    Opens on the zone you're in; pick any other zone from the list (zones
    around your level, or "Show every zone"). Like the dungeon guide it lists
    every quest in the zone your race and class can do, with the quests that
    lead up to it and its follow-ups, and for every step where to go: who
    gives it and where (coordinates, distance), what's left of it once you
    have it - with the nearest place to do it (the monsters / objects it
    asks for) - and who to turn it in to. A line at the top counts what's
    done, to turn in, in progress, to pick up and for later. NEXT is a
    turn-in first, then the nearest pick-up, then the nearest unfinished
    objective; "Auto: on" keeps the waypoint and minimap line on it.
    /tq zone westfall opens a zone by name, /tq zone here the one you're in.
    (/tq zone used to be a shortcut for /tq sharezone; sharing stays on
    /tq sharezone.)
  - One guide window at a time: opening the zone guide closes the dungeon
    guide and the other way round.

NEW IN 1.23.1
  - Dungeon guide waypoints actually show: while the guide is open with
    "Auto: on" it removes the route's waypoint (TomTom points at the closest
    waypoint, so the route's kept winning), and the minimap line points at the
    guide's next step. Close the guide and the route's waypoint and line come
    back.

NEW IN 1.23.0
  - Dungeon guide: /tq dungeon (or "more" > Dungeon quests, or the TwizForever
    menu). Choose a dungeon and it lists every quest for it that your race and
    class can do, each with the quests that lead up to it and its follow-ups,
    and for every step where to go: who starts it and where (zone, map
    coordinates, distance), what's left of its objectives once you have it,
    and who to turn it in to. The top line is the next thing to do (a turn-in
    first, then the nearest pick-up, then the dungeon itself), with the
    waypoint kept on it as you go ("Auto: on"). Click any step for a waypoint.
    It updates live as you pick up, progress and turn in quests.
    /tq dungeon check  - why each quest in your log is or isn't in the dungeon guide
  /tq dungeon deadmines opens it straight on a dungeon.

NEW IN 1.22.2
  - Never stuck on "Planning...": a finished plan is now handed to the window
    from normal code instead of from inside the background planner (the game
    blocks the quest-item button and waypoint changes made from there in a
    fight). A plan that runs over 60 seconds is stopped, reported (where it
    got stuck and how many quests it looked at - /tq error) and tried again
    10 seconds later.
  - While it plans, the window shows what it's doing and for how long.

NEW IN 1.22.0
  - Drop unfinished quests: "more" menu > "Drop unfinished quests", or
    /tq dropunfinished. Abandons every quest that isn't complete yet, but
    keeps dungeon/raid quests (and class quests - some can't be picked up
    again). Quests ready to turn in are never touched.
  - Drop unfinished dungeon quests only: "more" menu, or /tq dropdungeons.
    Abandons the dungeon/raid quests that aren't complete yet; finished
    ones stay for turning in.
  - Both ask first, and both refuse while you're synced with your party.

NEW IN 1.21.4
  - Questie and TomTom are both required again: the game won't load
    TwizQuest unless both are installed and enabled.

NEW IN 1.19.0
  - Share this zone's quests: "more" menu > "Share this zone's quests", or
    /tq sharezone. Offers your shareable quests for the zone you're in -
    and inside a dungeon or raid, ONLY that dungeon's quests. Quests the
    whole group already has are skipped.

NEW IN 1.18.8
  - Fixed an error after kills when the game hides your target's name from
    addons (learning kill XP just skips that kill).

NEW IN 1.18.7
  - "Your party is missing N of these quests" is said once per quest a
    party member is missing - not again on every re-plan.

NEW IN 1.18.6
  - TomTom is no longer required: TwizQuest loads without it and uses Quest
    Pilot's built-in TomTom (or the game's map pin) for the arrow.

NEW IN 1.18.5
  - The window background is 75% see-through.

NEW IN 1.18.4
  - Click a step in "Up next" to make it your Next step. It stays Next
    (re-plans keep it on top) until it's done. Right-click still skips.

NEW IN 1.18.3
  - Distance to a kill or loot step is now to the NEAREST place those mobs
    spawn, not the middle of the area the plan picked - and it says "here"
    when one of the mobs is your target or shows a nameplate.

NEW IN 1.18.2
  - Moves to the next quest right away: accepting, completing or turning in
    a quest re-plans within a second - even mid-fight - so follow-up
    quests and the turn-in show up at once. The card checks for changes
    every second (was every 3), and a plan that was already running can't
    bring back a step you just finished.

NEW IN 1.18.1
  - "Sell junk" no longer gets stuck at the top: after you visit a vendor
    it leaves you alone for 20 minutes (if your bags are still full, it's
    not junk - like quest items or Jars of Snow). Right-click the sell step
    (on the card or in the list) to skip it for 20 minutes yourself.

NEW IN 1.18.0
  - Progress updates right away: kill and loot counts on the card ("Kill 3
    Kobold Vermin", "Finish: 3/12 Perfect Razormaw Egg") follow your quest
    log the moment it changes - even mid-fight, when the full plan waits.
    Finished objectives drop off at once.

NEW IN 1.17.0
  - The party line ("synced 0/2", "Bob · 2 same") no longer sits on top of
    the party XP bars when the Solo/Group switch is hidden.

NEW IN 1.16.0
  - Party XP bars show every party member, not only fully synced ones:
    their XP when TwizQuest has sent it, "waiting for XP..." while it's on
    its way, or their level and "no TwizQuest" when they don't run it.
  - Your XP is resent to the party every 30 seconds, so a missed message
    never leaves someone's bar empty.
  - /tq party lists each member's XP (or that none has arrived yet).

NEW IN 1.15.0
  - The distance on the next-step card updates live: every yard you move.

NEW IN 1.14.0
  - No more "Turn in" for quests you haven't finished:
    - an objective TwizQuest can't put on the map (reputation, a scripted
      event, data Questie doesn't have) now shows as a "Finish: ..." step
      with the objective's text, before the turn-in;
    - a quest only counts as complete when the game says so AND none of its
      objectives is still unfinished.

NEW IN 1.13.0
  - Quests a giver won't actually give you are dropped from the plan.
    Questie's data sometimes thinks a quest is available when the game
    disagrees (another quest needed first, a class/race/faction rule, a
    one-of-two choice) - e.g. "A Friend of the Family". When you talk to the
    quest giver the plan sent you to and the quest isn't on offer, TwizQuest
    says so and skips it until you level up.
  - Right-click any step in Up next to skip its quest yourself.
  - /tq unskip brings every skipped quest back.

NEW IN 1.12.0
  - Up next shows your top 3 quests (the one on the card counts as the first)
    at full brightness; steps for any quest after that are faded. Hover the
    list to see every step clearly.

NEW IN 1.11.0 - CLEANER WINDOW
  - One card for what to do next (with the Target button), a short "Up next"
    list, slim XP bars, and a footer with Solo/Group, your party line and
    Share. Everything else (Plan again, Share All, Drop All, party sync,
    auto-accept, help) is in the "..." menu.

NEW IN 1.10.2
- The party line shows "Same: N" - quests everyone in the group has (hover
  for the list, plus how many you share with at least one member). The group
  plan summary shows it too.
- Share All and share-on-pickup skip any quest the whole group already has.

NEW IN 1.10.1
- Drop All keeps class quests too (same rule as dungeon quests): shift-click
  Drop All, or /tq dropall dungeons, to drop them as well.

NEW IN 1.10.0 - AUTOMATIC GROUP SYNC
- As soon as someone in your party syncs, the group plan starts by itself:
  one person plans the fastest XP for the whole group and everyone's
  TwizQuest follows it. That's the party leader if they run TwizQuest,
  otherwise the synced member whose name sorts first (every copy agrees).
  Click Solo to plan just for yourself until you next join a group.
  /tq party auto turns the automatic start off.
- TwizQuest never removes quests while you're synced: Drop All is hidden and
  both Drop All and /tq abandon refuse, even from an open popup
  (/tq party off turns sync off if you really want to drop quests).
- Drop All keeps dungeon and raid quests. Shift-click Drop All (or
  /tq dropall dungeons) to drop those too.

NEW IN 1.9.2
- When you're in a group and pick up a new quest, it's shared with the group
  right away (skipped if everyone's synced and already has it). Nothing else
  is shared on its own. /tq party pickup turns this off.

NEW IN 1.9.1
- Quests are never shared automatically - not when someone joins, not when
  you start a group plan. Use the Share / Share All buttons. (/tq party share
  turns sharing on join back on if you ever want it.)

NEW IN 1.9.0 - GROUP PLAN
- Group button (title bar, shown when someone in your party syncs; or
  /tq group): plans the fastest XP for the whole group. Each quest counts the
  XP of everyone who has it, can be shared it, or is the right level to pick
  it up, so quests you share rise to the top. The route is sent to your
  party - their TwizQuest follows it. Click Share to offer quests they lack.
  Summary shows the group's XP/hr. Click Solo (or /tq solo) to go back; if
  the person who started it goes solo or leaves, everyone goes back.
- While you're synced with your party nothing is dropped: no cleanup
  suggestions, every quest in your log stays in the route, ordered by the
  best XP per hour (quests you both have first). Following someone's plan
  puts their quests first without hiding yours.

NEW IN 1.8.0 (with LeetStick's party-sync work)
- Party sync understands Forever surnames: a friend's messages can arrive as
  "Bob Stone", "Bob-Stone" or with a realm; they're matched to the party
  member, two party members with the same first name stay separate, your own
  messages and strangers are ignored.
- Roomier window: taller rows, XP bars and buttons, wider by default; the
  summary stays on one line, extra info gets its own line; labels instead of
  sentences ("Party: synced 1/1", "Share: 2", "19,000 left").

NEW IN 1.7.1
- Party sync fixes: friends whose names came through with a realm attached
  were shown as "not running TwizQuest", every group change forgot synced
  friends, and dungeon-finder groups never synced. All fixed.
- /tq party now shows messages sent/received and why someone isn't syncing;
  /tq party sync asks everyone to resend.

NEW IN 1.7.0
- Auto-accept: every quest offered to you is accepted - quest givers, gossip
  menus, items that start quests, and quests your party shares (escort
  confirmations too). Hold Shift while talking to an NPC to skip it. Stops
  when your quest log is full. /tq accept turns it on or off.

NEW IN 1.6.0
- Shortcut is now /tq (/qr still works). /tq help lists everything.
- Minimap button: left-click shows/hides the window, right-click replans,
  drag it around the minimap. Hover shows your planned xp/hr and next quest.
  /tq minimap hides or shows it.

NEW IN 1.5.3
- Share All button (title bar, or /tq shareall): offers every shareable quest
  in your log to your party, one every 0.5 seconds.
- Drop All button (or /tq dropall): abandons every quest in your log after a
  confirmation - it warns you if any are complete and ready to turn in.
  To drop only quests not worth doing, use /tq cleanup.

NEW IN 1.5.2
- Party XP bars: under the party line, a bar for you and each friend running
  TwizQuest - level, % through the level, XP to go, rested XP (blue), and
  roughly how long until they level at their plan's pace. Bars use class
  colors. Chat tells you when a friend levels. /tq party xp to hide them.

NEW IN 1.5.1
- Uses TomTom for the waypoint arrow if it's there (the separate TomTom addon or
  the copy built into Quest Pilot); without it, the game's own map pin is used.

NEW IN 1.5 - PARTY SYNC
Party members who also run TwizQuest share quest logs and objective progress
automatically (hidden addon messages, only what changed).
- Party line under the summary: who's syncing, quests to share, who's behind,
  quests everyone can turn in together, quests they have that you don't.
  Hover it for details and where each friend is heading next.
- Share button (or /tq share) offers your quests they don't have. New members
  are never offered automatically unless you turn it on (/tq party share).
- Your route stays at a kill spot while a friend still needs kills or drops on
  a quest you've finished: "Kill 5 Kobold Vermin (helping Bob)". Shared credit
  means it costs you little and keeps you together (/tq party help to toggle).
- Quests your party shares are favoured when planning, so you quest together.
- /tq party shows status; /tq party off turns syncing off.

NEW IN 1.4
  Rested XP    - kills are worth double while you're rested, so the route
                 favors kill-heavy quests until your rested XP runs out (each
                 step shows its rested bonus; the header shows your pool).
  Target key   - one key targets step 1's mob or quest NPC. Bind it: Options >
                 Keybindings > AddOns > TwizQuest. There's also a key for
                 "waypoint to step 1".
  Groups       - in a party, elite quests are planned automatically and
                 elites are counted as about twice as fast.
  Sell & repair- bags nearly full (2 slots) or gear at 25%? A stop at the
                 nearest friendly vendor/repairer is added where it costs the
                 least time (/tq service to turn off).
  Cleanup      - quests in your log earning under a third of your plan's
                 XP/hour (gray ones included) are listed: /tq cleanup, and
                 /tq abandon drops them (asks first).

Needs Questie and TomTom. TomTom draws the arrow to each step.

What it does
  It keeps itself up to date: a full re-plan whenever your quest log,
  level or zone changes (at most every 6s, at least every 2 min), a quick
  re-order every 60 yards you move, and finished steps vanish instantly.
  Each plan, from where you're standing:
   1. Finds every quest you can pick up right now (Questie's "is it doable"
      check, your level, not gray, not a dungeon/raid/group/elite quest),
      plus everything already in your log.
   2. For each one it finds the quest giver nearest you, the best hunting
      area for each objective (the densest cluster of spawns, favoring
      closer ones), and the turn-in nearest where you'll finish.
   3. Estimates time: travel (your real speed, mounted if you ride) +
      kills (your real seconds per kill, adjusted for mob level, drop
      rates from Questie's drop data) + rest time between pulls.
   4. Estimates XP: quest reward plus the kill XP you'll earn on the way.
   5. Builds the order of pick-ups, objectives and turn-ins that gives the
      most XP per hour over the next 60 minutes, grouping stops that are
      near each other, then polishes the order.
  Step 1 gets a TomTom arrow automatically. Click any step for its arrow.
  Hover a step for travel time, work time and XP.

Your bank
  Open your bank once (and it re-checks every time you visit). It
  remembers what's in it and where the bank is. Quest items in the bank
  count toward your objectives: the route adds a "Bank: get 3 Bear Claw"
  stop and only plans kills for what's still missing. Quests started by
  an item in your bags or bank show up as pick-ups too. Banks you haven't
  visited are found from Questie's banker list.

How it gets smarter
  There's no internet in WoW, so it can't ask an AI while you play.
  Instead it learns from you: seconds per kill, rest time per kill, run
  and mount speed, and how this server's kill and quest XP compare with
  the standard numbers. /tq learned shows what it knows. Estimates for
  new quests assume 8 kills/items or 5 objects until you accept them.

Commands (/tq or /questroute)
  /tq            show/hide the window
  /tq plan       re-plan now (normally not needed)
  /tq auto       automatic updates on/off
  /tq next       arrow to step 1
  /tq time 60    minutes to plan ahead
  /tq above 3    max levels above you
  /tq range 3000 max yards to a quest giver
  /tq elites     include elite quests
  /tq way        auto-arrow on/off
  /tq learned    what it has learned
  /tq relearn    reset learning

1.19.1: Solo -> Group works again. The Solo/Group switch stays after you pick
Solo even if your party hasn't fully synced yet (Group asks them to sync), and
if a party member is running a group plan, Group puts you back on THEIR plan
instead of starting a second one that would take over theirs.

1.20.0 KEYBOARD DIALOGUE (DialogKey built in) - while an NPC's dialogue is open,
out of combat: Space = the obvious next step (accept the quest, continue,
complete it, take the only reward; in a gossip menu: turn in a finished quest
first, else take a new one, else the first line). 1-9 = pick that line (gossip:
new quests, then quests in progress, then talk options; reward screen: that
reward). Every other key works as usual; hold Shift to type normally.
/tq talk turns it on/off.

1.20.0 FLIGHT TIMER (Forever Flight Times built in) - every flight is timed and
remembered per route. While flying, a bar at the top counts down to landing
(the first time on a route it counts up while timing it). Hovering a
destination on the flight map shows its time. Drag the bar to move it.
/tq flights turns the bar on/off; /tq flights list shows every timed flight.

1.21.0
  HEARTHSTONE IN THE PLAN - TwizQuest learns where your hearth is (when you set
  it at an innkeeper, or the first time you hearth there). When it's off
  cooldown and hearthing then walking beats walking, the first step shows
  "hearth to <inn>". At an innkeeper whose inn is close to your next steps
  (and your hearth is far from them) it suggests setting your hearth there.
  /tq hearth shows what it knows.
  REAL TRAVEL TIMES - flight masters' spots are learned when you open a flight
  map; with the flight times TwizQuest has recorded, a leg that's faster by air
  shows "fly <here> to <there>" and the plan's times count the flight.
  QUEST ITEM BUTTON - when one of the next steps' quests has an item you use,
  it appears in a button beside the TwizQuest window and on a key (Options >
  Keybindings > AddOns > TwizQuest: "Use step 1's quest item").
  BEST REWARD - on a reward screen with a choice, TwizQuest names the best one:
  a real upgrade for your class (armor you'd actually wear, higher item level
  than what you have in that slot), otherwise the one that sells for the most.
  The "Dialogue: next step" key takes it (1.22.1: no longer Space); 1-9 picks by hand.
  CLASS TRAINER STOP - after you ding an even level, the route gets a "Train new
  ranks" stop at your nearest class trainer on this continent, where it costs
  the least time. Visiting the trainer clears it; right-click it to put it off
  30 minutes. /tq trainer turns it on/off.
  MINIMAP LINE - a dotted line on the minimap from you toward step 1, redrawn
  as you move (uses HereBeDragons, which comes with Questie). /tq line.

1.22.1
  SPACE IS NEVER TAKEN - the keyboard dialogue no longer uses Space (it got in
  the way of jumping). 1-9 still picks a line. The "obvious next step" (accept,
  continue, complete, take the best reward) is now a key binding you choose:
  Options > Keybindings > AddOns > TwizQuest > "Dialogue: next step". It is not
  bound to anything until you pick a key. No Twiz addon binds Space.
