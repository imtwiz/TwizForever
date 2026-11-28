TwizTranslate 1.0.1 - type in English, chat in Spanish
=====================================================

Type in English like you always do. Your message goes out in Spanish.
When someone writes in Spanish, an English line shows up under it:

  You type:      can you help me with this quest?
  They see:      ¿puedes ayudarme con esta misión?
  Your chat:     ¿puedes ayudarme con esta misión?  (can you help me with this quest?)

  They write:    necesito un tanque para la banda
  Your chat:     necesito un tanque para la banda  [EN: I need a tank for the raid]

Works in say, yell, party, raid, guild, officer, whispers, trade/general
channels, emotes and instance chat. Item links, quest links and [names]
are never changed.

HOW IT WORKS
  WoW addons can't use the internet, so there's no Google Translate inside
  the game. TwizTranslate has its own English/Spanish dictionary (WoW words
  and everyday chat) and grammar rules: verb endings (I need -> necesito,
  we killed -> matamos), he/she/they forms, gender (el/la, rojo/roja),
  plurals, adjectives after the noun (big sword -> espada grande),
  questions (¿...?), "don't", "can", "will", "going to", object pronouns
  (help me -> ayúdame) and chat shorthand (lfg, wts, brb, ty, u, ur, pls...).
  Short, simple sentences come out best. Words it doesn't know (names,
  zones, slang) are left as they are.

  It only translates what YOU type in the chat box - messages other addons
  send are left alone. Lines that already look Spanish aren't translated
  again. Long translations are split into two messages if they go past
  the 255 character chat limit.

COMMANDS
  /tt                 translating what you type on/off
  /tt in              English line under Spanish chat on/off
  /tt orig            show what you typed next to your own line on/off
  /tt test <english>  preview a translation (nothing is sent)
  /tt es <spanish>    what a Spanish line means
  /tt add <english> = <spanish>   your own fix, used before anything else
                      e.g. /tt add need a tank = falta tanque
  /tt del <english>   remove one of your fixes
  /tt list            your fixes
  /tt chan party      turn one chat type on/off (say, yell, party, raid,
                      guild, officer, whisper, trade, emote, instance)
  /tt status          what's on
  !text               start a line with ! to send it exactly as typed

  Also in the TwizForever menu (/twiz).
