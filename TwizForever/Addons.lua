-- What the TwizForever menu knows about each Twiz addon: its slash command, its settings (read
-- straight from its saved settings, changed through its own slash command so it reacts at once)
-- and a few one-click actions.
local _, NS = ...

local function T(v) return v and true or false end
local function NotFalse(v) return v ~= false end
local function onoff(cmd) return function(on) return cmd .. (on and " on" or " off") end end
local function flip(cmd) return function() return cmd end end

NS.ADDONS = {
    {
        name = "TwizAH", slash = "DEPOSITWISE", cmd = "/dw", icon = "Interface\\Icons\\INV_Misc_Coin_01",
        blurb = "Auction House profit tool: what to post, for how long and at what price, when to vendor instead, deals, undercut watch, craft-or-sell and AH mail collection.",
        db = function() return DepositWiseDB and DepositWiseDB.settings end,
        settings = {
            { "Scan your bags when the AH opens", function(d) return NotFalse(d.autoScanBags) end, onoff("autoscan") },
            { "Automatic full AH scans", function(d) return NotFalse(d.autoFullScan) end, onoff("autofull") },
            { "Sell to vendors when they pay more", function(d) return NotFalse(d.autoVendor) end, onoff("autovendor") },
            { "Learn recipes in your bags", function(d) return NotFalse(d.autoLearn) end, onoff("autolearn") },
            { "Prices in item tooltips", function(d) return NotFalse(d.tooltip) end, onoff("tooltip") },
            { "Mouse wheel posts at the AH", function(d) return NotFalse(d.wheelPost) end, onoff("wheel") },
        },
        actions = { { "Open", "" }, { "Scan", "scan" }, { "Undercuts", "auctions" }, { "Collect AH mail", "mail" } },
    },
    {
        name = "TwizQuest", slash = "QUESTROUTE", cmd = "/tq", icon = "Interface\\Icons\\INV_Misc_Map_01",
        blurb = "Plans which quests to do and in what order for the most XP per hour, with waypoints, sell & repair stops, party sharing, log cleanup, keyboard dialogue (1-9) and flight times. Needs Questie.",
        db = function() return QuestRouteDB end,
        settings = {
            { "Update the plan automatically", function(d) return T(d.auto) end, flip("auto") },
            { "Set waypoints automatically", function(d) return T(d.autoWay) end, flip("way") },
            { "Accept quests automatically", function(d) return T(d.autoAccept) end, flip("accept") },
            { "Include elite quests", function(d) return T(d.elites) end, flip("elites") },
            { "Solo: closest stop next", function(d) return NotFalse(d.closest) end, flip("closest") },
            { "Sell & repair stops", function(d) return T(d.service) end, flip("service") },
            { "Minimap button", function(d) return NotFalse(d.minimap) end, flip("minimap") },
            { "Keyboard dialogue (1-9)", function(d) return NotFalse(d.talkKeys) end, flip("talk") },
            { "Flight timer bar", function(d) return NotFalse(d.flightBar) end, flip("flights") },
            { "Minimap line to step 1", function(d) return NotFalse(d.miniLine) end, flip("line") },
            { "Class trainer stops", function(d) return NotFalse(d.trainer) end, flip("trainer") },
        },
        actions = { { "Open", "" }, { "Dungeon quests", "dungeon" }, { "Zone quests", "zone" }, { "Share missing", "share" }, { "Share this zone", "sharezone" }, { "Clean up log", "cleanup" }, { "Drop unfinished (keep dungeon)", "dropunfinished" }, { "Drop unfinished dungeon quests", "dropdungeons" }, { "Flight times", "flights list" }, { "Hearth info", "hearth" } },
    },
    {
        name = "TwizCraft", slash = "CRAFTROUTE", cmd = "/tc", icon = "Interface\\Icons\\Trade_BlackSmithing",
        blurb = "Cheapest path to level each profession: what to craft, how many, a shopping list and route, buying, crafting, and your party's recipes.",
        db = function() return CraftRouteDB end,
        settings = {
            { "Count AH resale of what you craft", function(d) return T(d.resellAH) end, flip("resell") },
            { "Mouse wheel = Craft All", function(d) return NotFalse(d.wheelCraft) end, flip("wheel") },
        },
        actions = { { "Open", "" }, { "Read all professions", "readall" }, { "Shopping", "buy" }, { "Party recipes", "party" } },
    },
    {
        name = "TwizChef", slash = "AUTOCHEF", cmd = "/chef", icon = "Interface\\Icons\\INV_Misc_Food_15",
        blurb = "Remembers your cooking recipes, buys missing ingredients at vendors, one-key eat/drink and cook, drink restock and a Well Fed reminder.",
        db = function() return AutoChefDB end,
        settings = {
            { "On", function(d) return NotFalse(d.enabled) end, function(on) return on and "on" or "off" end },
            { "Well Fed reminder", function(d) return NotFalse(d.remind) end, flip("remind") },
        },
        actions = { { "Open", "" }, { "Cooking plan", "plan" }, { "Buy ingredients", "buy" }, { "Stats", "stats" } },
    },
    {
        name = "TwizBuff", slash = "TWIZBUFF", cmd = "/tb", icon = "Interface\\Icons\\Spell_Nature_Regeneration",
        blurb = "Shows who's missing your class buffs and casts the next one with one key or a mouse-wheel notch; group buffs, strangers, nearest-friend mode and debuff removal.",
        db = function() return TwizBuffDB end,
        settings = {
            { "Mouse wheel casts the next buff", function(d) return T(d.wheel) end, onoff("wheel") },
            { "Hide the window when all buffed", function(d) return T(d.hideWhenDone) end, flip("auto") },
            { "Remove curses / poisons too", function(d) return NotFalse(d.dispel) end, flip("cleanse") },
            { "Nearest-friend mode", function(d) return T(d.nearest) end, flip("nearest") },
            { "Buff nearby strangers", function(d) return T(d.strangers) end, onoff("strangers") },
            { "Skip PvP-flagged strangers", function(d) return T(d.skipPvP) end, flip("pvp") },
            { "Include Thorns", function(d) return T(d.thorns) end, flip("thorns") },
            { "Include Shadow Protection", function(d) return T(d.shadowProt) end, flip("shadow") },
        },
        actions = { { "Open", "" } },
    },
    {
        name = "TwizHeal", slash = "TWIZHEAL", cmd = "/th", icon = "Interface\\Icons\\Spell_Holy_Heal",
        blurb = "One-key smart healing: the party window as a cross, hover a bar and press your key; right-sized ranks, HoT combos, Swiftmend, pre-HoTs, decurse, Nature's Swiftness and Tranquility keys.",
        db = function() return TwizHealDB end,
        settings = {
            { "Party window", function(d) return NotFalse(d.shown) end, flip("window") },
            { "Show what's being cast", function(d) return NotFalse(d.castInfo) end, flip("castinfo") },
            { "Alt+click the game's frames", function(d) return T(d.clickCast) end, flip("clicks") },
            { "Block bars at 90%+ in combat", function(d) return NotFalse(d.combatGuard) end, flip("guard") },
            { "Chat messages", function(d) return NotFalse(d.feedback) end, flip("quiet") },
        },
        actions = { { "Pre-HoT report", "prehot" }, { "Your ranks", "ranks" }, { "Debug", "debug" } },
    },
    {
        name = "TwizHunt", slash = "TWIZHUNT", cmd = "/hunt", icon = "Interface\\Icons\\Ability_Hunter_SniperShot",
        blurb = "One-key hunter: Auto Shot, pet attack, Hunter's Mark, Summon Hawk, Serpent Sting and Arcane Shot on one key; a melee key with Mongoose Bite / Counterattack when allowed; the right aspect and pet care out of combat; ammo and pet food restock at vendors.",
        db = function() return TwizHuntDB end,
        settings = {
            { "Aspect of the Hawk automatically", function(d) return NotFalse(d.aspects) end, flip("aspects") },
            { "Aspect of the Cheetah, no target", function(d) return T(d.cheetah) end, flip("cheetah") },
            { "Pet care on the Shoot key", function(d) return NotFalse(d.petCare) end, flip("pet") },
            { "Raptor Strike on the Shoot key up close", function(d) return NotFalse(d.meleeMerge) end, flip("melee") },
            { "Concussive Shot whenever it's ready", function(d) return NotFalse(d.concussive) end, flip("concussive") },
            { "Wing Clip on the melee key", function(d) return NotFalse(d.wingClip) end, flip("wingclip") },
            { "Mongoose Bite / Counterattack / Kill Command", function(d) return NotFalse(d.reactives) end, flip("reactives") },
            { "Restock ammo at vendors", function(d) return NotFalse(d.ammo) end, flip("ammo") },
            { "Restock pet food at vendors", function(d) return NotFalse(d.petFood) end, flip("food") },
        },
        actions = { { "Status", "status" } },
    },
    {
        name = "TwizRogue", slash = "TWIZROGUE", cmd = "/rogue", icon = "Interface\\Icons\\Ability_Rogue_Eviscerate",
        blurb = "One-key rogue: opener from Stealth, then Sinister Strike (or Mutilate) x3 -> Eviscerate, Riposte when allowed; poisons on your weapons out of combat; Kick/Gouge key; Flash Powder and poison restock.",
        db = function() return TwizRogueDB end,
        settings = {
            { "Poisons on weapons (out of combat)", function(d) return NotFalse(d.poisons) end, flip("poisons") },
            { "Stealth first on an enemy", function(d) return T(d.stealth) end, flip("stealth") },
            { "Slice and Dice in the sequence", function(d) return T(d.snd) end, flip("snd") },
            { "Riposte / Surprise Attack when allowed", function(d) return NotFalse(d.reactives) end, flip("reactives") },
            { "Restock at vendors", function(d) return NotFalse(d.restock) end, flip("restock") },
        },
        actions = { { "Status", "status" } },
    },
    {
        name = "TwizWarrior", slash = "TWIZWARRIOR", cmd = "/warrior", icon = "Interface\\Icons\\Ability_Warrior_Charge",
        blurb = "One-key warrior: auto attack, Battle Shout when missing, Rend once, Heroic Strike, Execute, Overpower, Revenge and Victory Rush when usable; Charge/Intercept and interrupt keys.",
        db = function() return TwizWarriorDB end,
        settings = {
            { "Battle Shout when missing", function(d) return NotFalse(d.shout) end, flip("shout") },
            { "Rend once per target", function(d) return NotFalse(d.rend) end, flip("rend") },
            { "Heroic Strike on every press", function(d) return NotFalse(d.hs) end, flip("hs") },
            { "Overpower after a dodge", function(d) return NotFalse(d.overpower) end, flip("overpower") },
            { "Revenge after a block, dodge or parry", function(d) return NotFalse(d.revenge) end, flip("revenge") },
        },
        actions = { { "Status", "status" } },
    },
    {
        name = "TwizDruid", slash = "TWIZDRUID", cmd = "/druid", icon = "Interface\\Icons\\Ability_Druid_CatForm",
        blurb = "Feral druid keys: cat (Prowl, Pounce/Ravage from stealth, Rake and Claw), finisher (Rip, Ferocious Bite), bear (Lacerate, Maul, Bash); Faerie Fire and Feral Charge on the same keys. One step per press, right form automatically.",
        db = function() return TwizDruidDB end,
        settings = {
            { "Prowl before a pull", function(d) return NotFalse(d.prowl) end, flip("prowl") },
            { "Rake in the cat sequence", function(d) return NotFalse(d.rake) end, flip("rake") },
            { "Maul on every bear press", function(d) return NotFalse(d.maul) end, flip("maul") },
            { "Faerie Fire once per target in a fight", function(d) return NotFalse(d.faerie) end, flip("faerie") },
            { "Shifting Power every fourth cat press", function(d) return NotFalse(d.shifting) end, flip("shifting") },
            { "Feral Charge on the Cat and Bear keys", function(d) return NotFalse(d.charge) end, flip("charge") },
            { "Bash on the Bear key in a fight", function(d) return NotFalse(d.bash) end, flip("bash") },
        },
        actions = { { "Opener: Pounce", "opener pounce" }, { "Opener: Ravage", "opener ravage" }, { "Status", "status" } },
    },
    {
        name = "TwizWardrobe", slash = "TWIZWARDROBE", cmd = "/ward", icon = "Interface\\Icons\\INV_Chest_Cloth_17",
        blurb = "A gear set for each druid form: shift into Bear or Cat Form (or back to caster) and its set goes on. Save what you're wearing with /ward save bear, cat or caster.",
        db = function() return TwizWardrobeCharDB end,
        settings = {
            { "Switch sets with my form", function(d) return NotFalse(d.on) end, function(on) return on and "on" or "off" end },
            { "Chat line when a set goes on", function(d) return T(d.chat) end, flip("chat") },
        },
        actions = { { "Save Bear set (what I wear now)", "save bear" }, { "Save Cat set (what I wear now)", "save cat" },
            { "Save Caster set (what I wear now)", "save caster" }, { "List sets", "list" } },
    },
    {
        name = "TwizOpen", slash = "AUTOOPEN", cmd = "/ao", icon = "Interface\\Icons\\INV_Box_02",
        blurb = "Opens chests, boxes, gifts, clams and other containers in your bags - never in combat, while looting, or at a vendor, bank, mailbox, trade or AH.",
        db = function() return AutoOpenDB end,
        settings = {
            { "On", function(d) return NotFalse(d.enabled) end, function(on) return on and "on" or "off" end },
            { "\"Opened\" chat messages", function(d) return NotFalse(d.announce) end, flip("quiet") },
        },
        actions = { { "Status", "status" }, { "Ignored items", "ignored" }, { "Try again", "retry" } },
    },
    {
        name = "TwizMage", slash = "TWIZMAGE", cmd = "/mage", icon = "Interface\\Icons\\Spell_Frost_FrostBolt02",
        blurb = "One-key mage: Counterspell (in a fight, when ready), Fire Blast and Frostbolt; armor and conjured water, food and mana gem out of combat; Frost Nova, Polymorph, Blink and Mana keys; rune restock.",
        db = function() return TwizMageDB end,
        settings = {
            { "Fire Blast whenever it's ready", function(d) return NotFalse(d.fireblast) end, flip("fireblast") },
            { "Conjure water / food / gem out of combat", function(d) return NotFalse(d.conjure) end, flip("conjure") },
            { "Conjure a mana gem", function(d) return NotFalse(d.gem) end, flip("gem") },
            { "Rune restock at reagent vendors", function(d) return NotFalse(d.restock) end, flip("restock") },
        },
        actions = { { "Main nuke: Frostbolt", "main frostbolt" }, { "Main nuke: Fireball", "main fireball" }, { "Status", "status" } },
    },
    {
        name = "TwizInterrupt", slash = "TWIZINTERRUPT", cmd = "/interrupt", icon = "Interface\\Icons\\Ability_Kick",
        blurb = "Interrupts for every class: one key interrupts the enemy under your mouse (else your target), and a big alert with a sound shows the moment your target or a nearby enemy starts a cast you can interrupt.",
        db = function() return TwizInterruptDB end,
        settings = {
            { "Cast alert", function(d) return NotFalse(d.alert) end, flip("alert") },
            { "Alert sound", function(d) return NotFalse(d.sound) end, flip("sound") },
            { "Nearby enemies too (in a fight)", function(d) return NotFalse(d.nearby) end, flip("nearby") },
            { "Enemy under the mouse first", function(d) return NotFalse(d.hover) end, flip("hover") },
            { "Interrupt on the class attack keys", function(d) return NotFalse(d.attackKeys) end, flip("attack") },
        },
        actions = { { "Test alert", "test" }, { "Move alert", "unlock" }, { "Lock alert", "lock" }, { "Status", "status" } },
    },
    {
        name = "TwizTranslate", slash = "TWIZTRANSLATE", cmd = "/tt", icon = "Interface\\Icons\\INV_Misc_Book_09",
        blurb = "Type in English and your chat goes out in Spanish, French, German, Chinese, Portuguese, Russian, Swedish, Japanese or Korean (button on the chat window picks it); foreign chat from others gets an English line. Built-in dictionaries and grammar (no internet in the game). Start a line with ! to send it as typed.",
        db = function() return TwizTranslateDB end,
        settings = {
            { "Translate what you type", function(d) return NotFalse(d.enabled) end, function(on) return on and "on" or "off" end },
            { "English line under foreign chat", function(d) return NotFalse(d.incoming) end, flip("in") },
            { "Show what you typed next to your line", function(d) return NotFalse(d.showOriginal) end, flip("orig") },
            { "Language button on the chat window", function(d) return NotFalse(d.button) end, flip("button") },
        },
        actions = { { "Spanish", "lang es" }, { "French", "lang fr" }, { "German", "lang de" }, { "Chinese", "lang zh" },
            { "Portuguese", "lang pt" }, { "Russian", "lang ru" }, { "Swedish", "lang sv" }, { "Japanese", "lang ja" },
            { "Korean", "lang ko" }, { "Off (English)", "lang off" } },
    },
    {
        name = "TwizErrors", slash = "TWIZERRORS", cmd = "/terr", icon = "Interface\\Icons\\Spell_Holy_Silence",
        blurb = "Quiets the spoken errors (\"Not enough mana\", \"I can't do that yet\"...), can hide the matching red text, and catches every addon's Lua errors in a copyable window (no BugSack needed).",
        db = function() return TwizErrorsDB end,
        settings = {
            { "Silence the error voice", function(d) return NotFalse(d.enabled) end, function(on) return on and "on" or "off" end },
            { "Hide the red text for those errors", function(d) return T(d.hideText) end, flip("text") },
            { "Catch Lua errors from all addons", function(d) return NotFalse(d.catch) end, flip("catch") },
            { "Chat line when an error is caught", function(d) return not d.quietBugs end, flip("quietbugs") },
        },
        actions = { { "Caught errors", "bugs" }, { "Clear errors", "clear" }, { "Status", "status" } },
    },
}
