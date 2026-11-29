TwizTranslate 1.2.0 - type in English, chat in Spanish, French, German, Chinese, Portuguese or Russian
=========================================================================================================

Type in English like you always do. Your message goes out in the language you
picked. When someone writes in Spanish, French, German, Chinese, Portuguese or
Russian, an English line shows up next to it:

  You type:      can you help me with this quest?
  Spanish:       ¿puedes ayudarme con esta misión?
  French:        tu peux m'aider avec cette quête?
  German:        kannst du mir mit dieser Quest helfen?
  Chinese:       你能帮我和这个任务吗？
  Portuguese:    você pode me ajudar com essa missão?
  Russian:       можешь мне помочь с этим квестом?

  They write:    salut, quelqu'un veut grouper pour le donjon ?
  Your chat:     salut, quelqu'un veut grouper pour le donjon ?  [EN: hi, anyone want to group for the dungeon?]

PICKING THE LANGUAGE (1.1.0)
  A small button sits on top of your chat window, showing ES / FR / DE / ZH
  PT / RU or Off. Click it and pick: English (off), Spanish, French, German,
  Chinese, Portuguese, Russian.
  Right-click it to turn translating on/off. Shift-drag it to move it.
  While you type, the chat box shows "-> Spanish" (or the language you picked).
  Same thing by command: /tt lang es | fr | de | zh | pt | ru | off  (or /tt spanish,
  /tt french, /tt german, /tt chinese, /tt portuguese, /tt russian).
  The TwizForever menu has buttons too.

Works in say, yell, party, raid, guild, officer, whispers, trade/general
channels, emotes and instance chat. Item links, quest links and [names]
are never changed.

HOW IT WORKS
  WoW addons can't use the internet, so there's no Google Translate inside
  the game. TwizTranslate has its own dictionaries (WoW words and everyday
  chat) and grammar rules for each language:
    Spanish - verb endings, el/la, gender and plurals, adjective after the
              noun, ¿...?, me gusta, object pronouns (ayúdame)
    French  - verb endings and the past (j'ai tué), le/la/les, ne...pas,
              j'/l'/d' contractions, du/au, adjective agreement
    German  - verb endings, der/die/das with den/dem cases, adjective
              endings, verb at the end (ich kann dir helfen, ..., weil ich
              Hilfe brauche), kein, "kannst du...?" questions
    Chinese - measure words (一个, 一把), 了 for the past, 不/没, 吗 for
              yes/no questions, question words where Chinese puts them
              (邮箱在哪里), 20级
    Portuguese - Brazilian: você with he/she verb forms, o/a, gender and plurals
              (-ão -> -ões), "me ajuda" pronoun order, do/da/no/na, gostar de
    Russian - noun cases (меч, меча, мечом...), adjective endings, no word for
              "is" (я готов), у меня есть / мне нужен / мне нравится, finished vs
              ongoing verbs (убил, помоги, буду помогать), через 5 минут
  Chat shorthand works too (lfg, wts, brb, ty, u, ur, pls...).
  Short, simple sentences come out best. Words it doesn't know (names,
  zones, slang) are left as they are.

  Chinese: if your game shows boxes instead of Chinese characters in your
  own chat, that's your client's font - the person you're talking to (on a
  Chinese client) sees them fine, and your line still shows what you typed.

  Only those six languages get an English line. Japanese and Korean are left
  alone (they share some characters with Chinese, so 1.1 sometimes showed a
  garbled line for them). Portuguese and Spanish are told apart by their own
  words (não, você, valeu... vs no, tú, gracias...).

  It only translates what YOU type in the chat box - messages other addons
  send are left alone. Lines that are already in one of the four languages
  aren't translated again. Long translations are split into two messages if
  they go past the 255 character chat limit.

COMMANDS
  /tt                 translating what you type on/off
  /tt lang es|fr|de|zh|pt|ru|off   pick the language
  /tt in              English line under foreign chat on/off
  /tt orig            show what you typed next to your own line on/off
  /tt button          show/hide the language button on the chat window
  /tt test <english>  preview a translation (nothing is sent)
  /tt test fr <english>   preview in another language
  /tt en <foreign>    what a line in one of the six languages means
  /tt add <english> = <translation>   your own fix for the current language,
                      used before anything else, e.g. /tt add need a tank = falta tanque
  /tt del <english>   remove one of your fixes (current language)
  /tt list            your fixes, all languages
  /tt chan party      turn one chat type on/off (say, yell, party, raid,
                      guild, officer, whisper, trade, emote, instance)
  /tt status          what's on
  /tt debug           which way your game sends chat (if lines aren't translated)
  !text               start a line with ! to send it exactly as typed

1.2.0  Portuguese and Russian, both ways. Japanese and Korean chat no longer get a
       garbled English line.
1.1.2  Translates right in the chat box when you press Enter (after /p, /w name...),
       so it works however your game client sends chat. /tt debug shows which way
       your client sends lines.
1.1.1  Fixed: on newer game clients (1.60+) nothing was translated - the chat box
       sends through C_ChatInfo.SendChatMessage now, which is hooked too.
       Reminder: don't start a line with ! unless you want it sent untranslated.
1.1.0  French, German and Chinese; language button on the chat window.
       Your 1.0 fixes are kept (they're your Spanish fixes now).
1.0.1  Fixed the load error in WoW.
1.0.0  First version (Spanish).
