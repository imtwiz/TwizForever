# TwizForever - WoW: Forever addons

Custom addons for World of Warcraft: Forever (interface 16001), written by Alan Sherbourne.

| Addon | What it does | Version |
|---|---|---|
| **TwizForever** | One menu for all the Twiz addons (`/twiz` or the minimap gear): what each does, turn addons on/off, flip their main settings, one-click actions, error counts per addon. Cheap Upgrades follows your talents (Balance points → caster upgrades; `/twiz cu` toggles). | 1.4.0 |
| **TwizAH** | Auction House profit tool: what to post, for how long and at what price (deposits, AH cut and learned sell speed included), when to vendor instead, deals, low bids, market movers, smelt-or-sell ore, craft-or-sell for every profession, Buy All Supplies for profitable crafts, cheapest missing recipes with Buy All and a max spend, undercut watch with cancel-and-repost, and one-click AH mail collection. Leaving a town, it warns about worn gear and low ammo, food, water, class reagents or bag space (`/dw ready`). Prices ignore bait listings, fake price walls, grays and gear-suffix gaps: deals need several sellers and a proven price, and posting never follows a bait listing down. Quests tab: items your quests still need that are on the AH, with what buying exactly that many costs - click to buy (`/dw quests`); what you buy leaves the list right away. Craft tab: click crafts to pick them, Buy Supplies buys only what those need (no buy-everything button), one row per product. Upgrades tab: cheap gear upgrades for your spec from the Cheap Upgrades addon, fed by the same full scan (`/dw upgrades`), shown slot by slot like a character sheet. No flicker while scanning. Craft tab: click a column title to sort. TwizAH replaces the AH window (Default AH button switches; `/dw replace off`); Upgrades: pick the spec and look up to 10 levels ahead. Item icons have a rarity-colored border. All tabs on their own row. Opens on Search (search box + AH categories); item pages with listings and Buy inside TwizAH; lighter look (stat chips, roomier rows); Briefing last. Rounded corners and a gold-and-blue accent. Upgrades: wearing vs. upgrade side by side, other upgrades listed below. Gold and auction worth (after the 5% cut) at the top. Clicks stay in TwizAH. Briefing tab removed. Click any column title to sort (again to reverse, right-click for the usual order). Spacing pass: nothing overlaps at any window size. Shift-click an item on the Search page to search for it. Posts are only reported once the AH accepts them. Tooltips and item pages show what a vendor pays, what a vendor charges, and the vendor-to-AH profit. Posting is always a direct button (Post Selected / Post Marginal). P&L tab: profit and margin on what you craft to sell, from what you paid for materials. Craft tab "Cost to make" (missing materials) and craftable items' tooltips show cost to make at market and with what you have. Icons and names stay put once loaded (no ? flicker, never "item 1234"). Class reagents (incl. poison vials) and ammo are never vendored or posted; crafting reagents sell as usual (`/dw reagents on` to keep them too). Flip tab (Auto Flip): finds what to buy and resell for the amount you invest (never more of your own gold than that), checks each one live, and does one purchase or post per click, key press or wheel notch - greens by exact suffix, material gaps, below-vendor buys; never sells under cost plus the cut, ignores bait (`/dw flip`). | 2.34.0 |
| **TwizQuest** | Plans which quests to do and in what order for the most XP per hour from where you stand, using Questie's database. Learns your kill speed, rest time, travel speed and real XP rates; counts quest items in your bank; plans around rested XP, groups, sell & repair stops; target key; log cleanup; keyboard dialogue (1-9, no Space) and flight timers built in; hearthstone and timed flights in the plan; quest item button; best reward pick; class trainer stops; minimap line. | 1.30.1 |
| **TwizCraft** | Path to level each profession: at every skill point the best skill-up color first (orange, then yellow, then green), then the cheapest per point; recipe per skill range, how many, shopping list, cheapest shopping route, buy from vendors/AH (double-click a step to buy just its materials; any amount from a vendor: Alt-click or /tc buy 100 <item>), craft straight from the window, and tracks AH purchases waiting in your mailbox. Learns your real skill-up odds. Only plans recipes that are in WoW Forever (AtlasLoot Forever's crafting tables). | 1.18.1 |
| **TwizChef** | Remembers your cooking recipes and, at a vendor, buys the missing ingredients for the best recipes your bag ingredients can make (highest level, buff suited to your class/spec); one-key eat/drink and cook, drink restock (only drinks within 10 levels of you), Well Fed reminder. | 2.0.4 |
| **TwizBuff** | In combat, Ctrl + the key decurses who you hover or target. Shows which friendly players - you, your party or raid, and your friendly target - are missing the buffs your class can give (Mark of the Wild, Fortitude, Arcane Intellect, Blessings, Battle Shout...) and casts the next one with one click, key or mouse-wheel notch; group versions when 3+ need it; nearby strangers too; shares its key with TwizHeal. | 1.7.6 |
| **TwizHeal** | Decurse in combat: Ctrl+click a bar (Ctrl+Shift: second cure), Alt+Ctrl+click a party/raid frame, Ctrl + the TwizHeal key, or the Decurse key. Heals from the game's own party and raid frames: hover a frame and press one key, or Alt+click it; right-sized ranks, smart HoTs, tanks > healers > dps priority when the game lets addons read health; druids drop forms first. Reads your talents: with Improved Regrowth it heals Regrowth-first and counts Regrowth crits and Gift of Nature when sizing (`/th talents`, `/th regrowth off`). Clearcasting: Wild Growth, or top Regrowth if it's on cooldown (automatic out of combat; in combat Shift + your heal key or Shift+click a bar, with an alert). Druids show mana, energy and rage in any form, each with a small % in the middle. | 1.32.0 |
| **TwizHunt** | One-key hunter: Auto Shot, pet attack, Hunter's Mark, Summon Hawk, Serpent Sting, Concussive Shot, Arcane Shot on one key (Raptor Strike on the same key in melee range); melee key with Wing Clip, and Mongoose Bite / Counterattack when allowed; Kill Command; aspect and pet care out of combat; ammo (fills your quiver / ammo pouch with the best ammo you can use) and pet food restock at vendors; interrupt on the Shoot/Melee keys in a fight. | 1.9.4 |
| **TwizRogue** | One-key rogue: opener from Stealth, Sinister Strike/Mutilate x3 -> Eviscerate, Riposte / Surprise Attack when allowed, poisons on your weapons out of combat, Kick/Gouge key, Flash Powder and poison restock; Kick on the attack key in a fight. | 1.2.5 |
| **TwizWardrobe** | A gear set per druid form: Bear, Cat, caster, Heal (Tree of Life, or caster form with `/tw heal`) and Travel (Travel, Aquatic, flight), plus Fishing and Gathering sets that go on while you fish or gather and come off after, and a Mounted set for riding gear that goes on when you mount and comes off when you dismount. Save what you wear with `/tw save bear` (or cat, caster, heal, travel, fish, gather, mount); shifting puts the set on (in a fight, the moment it ends); set items are marked red in your bags. | 1.4.1 |
| **TwizWarrior** | One-key warrior: auto attack, Battle Shout when missing, Rend once, Heroic Strike, Execute, Overpower, Revenge and Victory Rush when usable; Charge/Intercept and interrupt keys; interrupt on the attack key in a fight. | 1.3.4 |
| **TwizDruid** | Feral druid keys: cat (Prowl, Pounce/Ravage from stealth, Rake and Claw), finisher (Rip, Ferocious Bite), bear (Lacerate, Maul, Bash); Faerie Fire once per target and Feral Charge on the same keys; one step per press on one secure button (the YEMS method), shifting into the right form. | 1.4.1 |
| **TwizMage** | One-key mage: Counterspell (in a fight, when ready), Fire Blast and Frostbolt on one key; armor up and conjured water, food and mana gem out of combat; Frost Nova, Polymorph (mouse-over), Blink and Mana (gem / Evocation / drink) keys; rune restock at reagent vendors. | 1.0.4 |
| **TwizInterrupt** | Interrupts for every class: one key casts your interrupt (Kick, Pummel, Counterspell, Earth Shock, Bash...) on the enemy under the mouse or your target, and a big alert with a sound shows the moment your target or a nearby enemy starts a cast you can interrupt. The rogue / warrior / hunter / mage attack keys fire the interrupt too, in a fight. | 1.2.1 |
| **TwizOpen** | Opens chests, boxes, gifts, clams and other containers in your bags automatically - never in combat, while looting, or at a vendor/bank/mail/trade/AH. | 1.0.1 |
| **TwizErrors** | Quiets the game's spoken errors ("Not enough mana", "Not enough energy", "I can't do that yet"...); `/terr text` also hides the matching red error text. Off puts your old setting back. Also catches every addon's Lua errors in a copyable window (`/terr bugs`) - no BugSack needed. | 1.1.0 |
| **TwizSwap** | Layer swaps (asks through LayerSwap when it's installed, with LayerSwap's window hidden): one click leaves your group, asks in the public layer channel, accepts the host's invite and leaves once you've moved; hosts for others. No timers or limits, works in a fight and dead. Flashes when a rare you see is already dead, so one click takes you to another layer. | 1.3.0 |
| **TwizCD** | Countdown numbers over your action buttons so you see when an ability is back up. Uses the game's own countdown (works in a fight), sized to each button; works with the game's bars, Bartender4, Dominos, ElvUI and other bar addons. | 1.0.1 |
| **TwizOhShit** | The oh-shit key: one press uses your best healthstone and best healing potion and fires your class's defensives (Barkskin, Evasion, Shield Wall, Ice Barrier, Divine Shield...). Picks the best you have and updates itself between fights; on-screen button too. | 1.0.0 |
| **TwizTranslate** | Type in English and your chat goes out in **Spanish, French, German, Chinese, Portuguese, Russian, Swedish, Japanese or Korean** - pick it with the button on the chat window (or `/tt lang es/fr/de/zh/pt/ru/sv/ja/ko/off`). Works in every chat (say, party, raid, guild, whispers, channels, Battle.net whispers, Communities). Chat in those languages from others gets an English line. Built-in dictionaries and grammar - no internet needed. `/tt add` your own fixes, start a line with `!` to send it as typed. | 1.4.2 |

## Install

Copy the addon folders you want into your game's `Interface/AddOns` folder, e.g.

- Windows: `C:\Program Files (x86)\World of Warcraft\_forever_\Interface\AddOns\`
- Linux (Lutris/Wine): `~/Games/battlenet/drive_c/Program Files (x86)/World of Warcraft/_forever_/Interface/AddOns/`

Fully restart the game (not just `/reload`) the first time.

## Requirements

- **TwizQuest** needs **Questie** (quest database) and **TomTom** (waypoint arrow).
- **TwizCraft** needs **TomTom** (waypoint arrow for shopping and mailbox stops).
- **TwizCraft** uses **AtlasLoot Classic** for skill-up colors, **TwizAH** for AH prices and **TwizQuest** for vendor/bank locations (all optional, but it's much better with them).
- **TwizAH**'s Craft tab reads recipes recorded by **TwizCraft** and **TwizChef**.

## Commands

| Addon | Slash command | Help |
|---|---|---|
| TwizAH | `/dw` | `/dw help` |
| TwizQuest | `/tq` | `/tq help` |
| TwizCraft | `/tc` | `/tc help` |
| TwizChef | `/chef` | `/chef help` |
| TwizHunt | `/hunt` | `/hunt help` |
| TwizRogue | `/rogue` | `/rogue help` |
| TwizWardrobe | `/tw` | `/tw`, `/wardrobe` |
| TwizWarrior | `/warrior` | `/warrior help` |
| TwizDruid | `/druid` | `/druid` |
| TwizMage | `/mage` | `/mage help` |
| TwizInterrupt | `/interrupt` | `/interrupt help` |
| TwizOpen | `/ao` | `/ao help` |
| TwizForever | `/twiz` | `/twiz help` |
| TwizErrors | `/terr` | `/terr help` |
| TwizSwap | `/ts` | `/ts help` |
| TwizCD | `/tcd` | `/tcd` |
| TwizOhShit | `/os` | `/os`, `/ohshit` |
| TwizTranslate | `/tt` | `/tt help` |

Each addon folder has its own `README.txt` with details.

## Testing

`tools/wowsim` runs the addons in a simulated WoW client (LuaJIT, Lua 5.1) so bugs show up before you log in: `python3 tools/wowsim/run.py --all`. See its README.

## Discord release notes

Once a day (6:37 pm Eastern) a GitHub Action posts the day's addon updates to Discord: one card per addon that got a new version, old → new version, with notes from the commit messages. Brand-new addons get a green card with their description. No new versions = no post.

- Setup: in Discord, Channel settings > Integrations > Webhooks > New Webhook > Copy Webhook URL. On GitHub, Settings > Secrets and variables > Actions > New repository secret named `DISCORD_WEBHOOK_URL` with that URL.
- Post now / repost: Actions tab > Discord release notes > Run workflow (optionally a commit, tag or date in "since").
- Preview locally: `python3 tools/discord_notes.py --dry-run --since "2 days ago"`
- Write commit messages as `TwizName 1.2.3: what changed` - that text becomes the note.

## Discord chatbot

`tools/discord_bot` is the **Twiz Addons** bot: `@Twiz Addons <question>` or `/ask` answers from these docs (Claude), `/twiz` browses every addon with a dropdown (what it does, version, commands), `/commands` lists slash commands. Runs in Docker; setup in its README.
