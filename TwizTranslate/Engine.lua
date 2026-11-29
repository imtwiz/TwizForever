-- TwizTranslate engine: English -> Spanish / French / German / Chinese, plus a rough
-- "what does this mean" English line for chat in those languages. Runs entirely inside the
-- game: WoW addons can't reach the internet, so there's no online translator to call.
-- The grammar pass is shared; each language (Lang_xx.lua + Dict_xx.lua) supplies its words
-- and its rules (verb endings, gender, word order, negation, question marks...).
local _, NS = ...
local U = NS.U
local T = {}
NS.T = T
local tinsert, concat = table.insert, table.concat
local us, lower, strip = U.us, U.lower, U.strip

local PERF_ADV = { never = 1, already = 1, ever = 1, always = 1, just = 1, also = 1, still = 1, finally = 1, really = 1, often = 1, finished = nil }
T.ORDER = { "es", "fr", "de", "zh", "pt", "ru", "sv", "ja", "ko" }

-- ------------------------------------------------------------------ English side (shared)
local ENGFORM = {}   -- "went" -> { "go", "past" }
local ENGVERB = {}   -- "go" -> { past = "went", pp = "gone" }
for line in NS.EN.verbs:gmatch("[^\n]+") do
    local f = {}
    for x in line:gmatch("%S+") do f[#f + 1] = x end
    if f[1] then
        local en = f[1]:gsub("_", " ")
        ENGVERB[en] = ENGVERB[en] or { past = f[2], pp = f[3] }
        if f[2] then ENGFORM[f[2]] = ENGFORM[f[2]] or { en, "past" } end
        if f[3] then
            if not ENGFORM[f[3]] or f[3] == f[2] then ENGFORM[f[3]] = { en, f[2] == f[3] and "pastpp" or "pp" } end
        end
    end
end
ENGFORM.has = { "have", "s" }; ENGFORM.does = { "do", "s" }; ENGFORM.goes = { "go", "s" }
ENGFORM.got = { "get", "pastpp" }
local PLURALS = NS.EN.plurals

-- contractions and chat shorthand, expanded before anything else
local EXPAND = {
    ["don't"] = "do not", dont = "do not", ["doesn't"] = "does not", doesnt = "does not",
    ["didn't"] = "did not", didnt = "did not", ["can't"] = "can not", cant = "can not", cannot = "can not",
    ["won't"] = "will not", wont = "will not", ["wouldn't"] = "would not", wouldnt = "would not",
    ["shouldn't"] = "should not", shouldnt = "should not", ["couldn't"] = "could not", couldnt = "could not",
    ["isn't"] = "is not", isnt = "is not", ["aren't"] = "are not", arent = "are not",
    ["wasn't"] = "was not", wasnt = "was not", ["weren't"] = "were not", ["haven't"] = "have not", havent = "have not",
    ["hasn't"] = "has not", hasnt = "has not", ["i'm"] = "i am", im = "i am", ["you're"] = "you are", youre = "you are",
    ["we're"] = "we are", ["they're"] = "they are", theyre = "they are", ["he's"] = "he is", ["she's"] = "she is",
    ["it's"] = "it is", its = "its", ["that's"] = "that is", thats = "that is", ["what's"] = "what is", whats = "what is",
    ["where's"] = "where is", wheres = "where is", ["who's"] = "who is", ["there's"] = "there is", theres = "there is",
    ["how's"] = "how is", ["here's"] = "here is", ["let's"] = "let us", lets = "let us",
    ["i'll"] = "i will", ["you'll"] = "you will", ["we'll"] = "we will", ["they'll"] = "they will", ["it'll"] = "it will",
    ["he'll"] = "he will", ["she'll"] = "she will", ["i've"] = "i have", ive = "i have", ["you've"] = "you have",
    ["we've"] = "we have", ["they've"] = "they have", ["i'd"] = "i would", ["you'd"] = "you would",
    ["we'd"] = "we would", ["they'd"] = "they would",
    wanna = "want to", gonna = "going to", gotta = "have to", lemme = "let me", gimme = "give me", dunno = "do not know",
    u = "you", ur = "your", ya = "you", yall = "you guys", ["y'all"] = "you guys", r = "are", b = "be", c = "see",
    pls = "please", plz = "please", thx = "thanks", tnx = "thanks", sry = "sorry", bc = "because", cuz = "because",
    coz = "because", tho = "though", rn = "right now", atm = "right now", nvm = "never mind", ppl = "people",
    msg = "message", lvl = "level", lv = "level", w = "with", wo = "without", abt = "about", prob = "probably",
    def = "definitely", rly = "really", srsly = "seriously", ok = "ok", tmr = "tomorrow", tmrw = "tomorrow",
    hrs = "hours", hr = "hour", min = "minute", mins = "minutes", sec = "second", secs = "seconds",
    whos = "who is", hows = "how is", ill = "ill",
}
T.EXPAND = EXPAND

local SUBJ = { i = 1, you = 2, he = 3, she = 3, it = 3, we = 4, they = 5 }
local OBJKEYS = { me = 1, you = 1, him = 1, her = 1, it = 1, us = 1, them = 1 }
local POSSKEYS = { my = 1, your = 1, his = 1, her = 1, its = 1, their = 1, our = 1 }
local DET = { the = true, a = true, an = true, this = true, that = true, these = true, those = true, some = true }
local MODAL = { can = true, could = true, will = true, would = true, should = true, must = true, may = true, might = true, shall = true }
local BE = { am = 1, is = 3, are = 2, was = "past", were = "past", be = "inf", been = "pp", being = "ing" }
local ESTAR = { ready = 1, busy = 1, tired = 1, lost = 1, dead = 1, full = 1, done = 1, ok = 1, okay = 1, fine = 1,
    here = 1, there = 1, back = 1, home = 1, sick = 1, drunk = 1, sure = 1, close = 1, near = 1, far = 1, away = 1,
    afk = 1, online = 1, offline = 1, open = 1, closed = 1, broken = 1, finished = 1, alive = 1, angry = 1, happy = 1,
    sad = 1, bored = 1, confused = 1, worried = 1, scared = 1, upset = 1, glad = 1, sleepy = 1, hungry = 1, thirsty = 1,
    empty = 1, safe = 1, late = 1, early = 1, ["in"] = 1, at = 1, on = 1, with = 1, inside = 1, outside = 1, behind = 1,
    oom = 1, naked = 1, cold = 1, hot = 1, right = 1, wrong = 1, alone = 1, still = 1, coming = 1 }
local LOCWORDS = { here = 1, there = 1, home = 1, ["in"] = 1, at = 1, on = 1, inside = 1, outside = 1, behind = 1, near = 1, close = 1 }
local PREPS = { ["with"] = 1, ["for"] = 1, ["to"] = 1, ["from"] = 1, ["of"] = 1, ["in"] = 1, ["on"] = 1, ["at"] = 1,
    about = 1, without = 1, by = 1, near = 1, behind = 1, after = 1, before = 1, like = 1, against = 1, than = 1, into = 1,
    through = 1, during = 1, under = 1, over = 1, around = 1, between = 1, ["until"] = 1, since = 1 }
local INTENSKEYS = { very = 1, really = 1, so = 1, too = 1, pretty = 1, quite = 1, super = 1, extremely = 1, kinda = 1 }
local NOIMP = { need = 1, want = 1, know = 1, think = 1, believe = 1, have = 1, like = 1, love = 1, hope = 1, wish = 1,
    seem = 1, guess = 1, mean = 1, feel = 1, hate = 1, care = 1, understand = 1, prefer = 1, owe = 1, deserve = 1, can = 1 }
local PREDKEYS = { back = 1, home = 1, away = 1, here = 1, there = 1, afk = 1, oom = 1, online = 1, offline = 1, inside = 1,
    outside = 1, ok = 1, okay = 1, fine = 1, alone = 1, close = 1, near = 1, far = 1, coming = 1 }
local PRED_EVEN_IF_ADJ = { afk = 1, ok = 1, okay = 1, fine = 1, away = 1, alone = 1, close = 1, near = 1, far = 1, online = 1, offline = 1 }
local INTERJ = { thanks = 1, please = 1, sorry = 1, ok = 1, okay = 1, yes = 1, yeah = 1, hello = 1, hi = 1, hey = 1, lol = 1, cool = 1, nice = 1, sure = 1 }
local WH = { what = true, where = true, why = true, how = true, who = true, when = true, which = true }
local INDEFKEYS = { someone = 1, anyone = 1, somebody = 1, anybody = 1, everyone = 1, everybody = 1, nobody = 1, noone = 1 }
local DIRS = { north = 1, south = 1, east = 1, west = 1 }
local SAYV = { think = 1, know = 1, say = 1, believe = 1, hope = 1, guess = 1, mean = 1, tell = 1, see = 1, feel = 1 }
local A_AFTER = { help = 1, come = 1, go = 1, teach = 1, start = 1, begin = 1, run = 1 }
local ANIM = { boss = 1, player = 1, friend = 1, mob = 1, monster = 1, enemy = 1, guy = 1, man = 1, woman = 1, healer = 1,
    tank = 1, leader = 1, dragon = 1, priest = 1, mage = 1, warrior = 1, rogue = 1, hunter = 1, warlock = 1, druid = 1,
    paladin = 1, shaman = 1, king = 1, queen = 1, people = 1, person = 1, member = 1, officer = 1, kid = 1, brother = 1, sister = 1 }
-- verbs whose object is "to someone" (German dative: hilf mir, gib mir)
local DATIVE_V = { help = 1, follow = 1, thank = 1, give = 1, show = 1, tell = 1, send = 1, bring = 1, answer = 1,
    sell = 1, lend = 1, owe = 1, trust = 1, believe = 1, listen = 1, mail = 1, trade = 1, whisper = 1, message = 1,
    make = 1, craft = 1, buy = 1, cook = 1, get = 1 }
local NO_ZU = { want = 1, like = 1, love = 1 }

-- ------------------------------------------------------------------ language state
local L, NOUN, ADJ, VERB, WORD, PHRASE, PHRASE1, MULTI, MAXP, CUSTOM

local function buildLang(Lg)
    if Lg.t then return Lg.t end
    local P = Lg.pack
    local t = { NOUN = {}, ADJ = {}, VERB = {}, WORD = {}, PHRASE = {}, PHRASE1 = {}, MULTI = {}, MAXP = 1, custom = {} }
    local function addPhrase(tab, en, x)
        en = en:lower():gsub("%s+", " "):gsub("^ ", ""):gsub(" $", "")
        local n = select(2, en:gsub(" ", "")) + 1
        if n == 1 then tab.PHRASE1[en] = x else tab.PHRASE[en] = x end
        if n > tab.MAXP then tab.MAXP = n end
    end
    t.addPhrase = addPhrase
    for line in (P.phrases or ""):gmatch("[^\n]+") do
        local en, x = line:match("^%s*(.-)%s*=%s*(.-)%s*$")
        if en and en ~= "" then addPhrase(t, en, x) end
    end
    for line in (P.nouns or ""):gmatch("[^\n]+") do
        local en, x, g, pl = line:match("^%s*(%S+)%s+(%S+)%s+(%S+)%s*(%S*)")
        if en then
            en = us(en)
            if not t.NOUN[en] then
                local e = { x = us(x), g = g, pl = pl ~= "" and us(pl) or nil }
                if pl ~= "" and pl == x and en:find("[^s]s$") then e.plOnly = true end
                if Lg.nounExtra then Lg.nounExtra(e) end
                t.NOUN[en] = e
            end
        end
    end
    for line in (P.adjs or ""):gmatch("[^\n]+") do
        local en, x, pre = line:match("^%s*(%S+)%s+(%S+)%s*(%S*)")
        if en and not t.ADJ[en] then t.ADJ[en] = { x = us(x), pre = pre == "pre" } end
    end
    for line in (P.verbs or ""):gmatch("[^\n]+") do
        local en, x = line:match("^%s*(%S+)%s+(%S+)")
        if en then
            en = us(en)
            if not t.VERB[en] then t.VERB[en] = { inf = us(x), en = en } end
        end
    end
    for line in (P.words or ""):gmatch("[^\n]+") do
        local en, x = line:match("^%s*(%S+)%s+(%S+)")
        if en and not t.WORD[en] then t.WORD[en] = us(x) end
    end
    for k in pairs(t.NOUN) do if k:find(" ") then t.MULTI[k] = true end end
    for k in pairs(t.VERB) do if k:find(" ") then t.MULTI[k] = true end end
    Lg.t = t
    return t
end

local function use(code)
    local Lg = NS.LANGS[code] or NS.LANGS.es
    local t = buildLang(Lg)
    L, NOUN, ADJ, VERB, WORD, PHRASE, PHRASE1, MULTI, MAXP, CUSTOM =
        Lg, t.NOUN, t.ADJ, t.VERB, t.WORD, t.PHRASE, t.PHRASE1, t.MULTI, t.MAXP, t.custom
    return Lg
end
T.use = use
function T.Lang(code) local Lg = NS.LANGS[code]; if Lg then buildLang(Lg) end; return Lg end
-- your own phrases for one language
function T.SetCustom(code, tab)
    local Lg = NS.LANGS[code]
    if not Lg then return end
    buildLang(Lg).custom = tab or {}
end

-- ------------------------------------------------------------------ English lookups (current language's words)
local function nounOf(w)
    if NOUN[w] then return NOUN[w], NOUN[w].plOnly or false end
    local base = PLURALS[w]
    if base and NOUN[base] then return NOUN[base], base ~= w end
    if w:find("s$") and #w > 2 then
        local cands = { w:sub(1, -2) }
        if w:find("ies$") then cands[#cands + 1] = w:sub(1, -4) .. "y" end
        if w:find("es$") then cands[#cands + 1] = w:sub(1, -3) end
        if w:find("ves$") then cands[#cands + 1] = w:sub(1, -4) .. "f"; cands[#cands + 1] = w:sub(1, -4) .. "fe" end
        for _, c in ipairs(cands) do if NOUN[c] then return NOUN[c], true end end
    end
end
-- returns verb entry and form: base, s, past, pp, pastpp, ing
local function verbOf(w)
    if VERB[w] then return VERB[w], "base" end
    local f = ENGFORM[w]
    if f and VERB[f[1]] then return VERB[f[1]], f[2] end
    local function try(base, form) if VERB[base] then return VERB[base], form end end
    local v, form
    if w:find("ing$") and #w > 4 then
        local s = w:sub(1, -4)
        v, form = try(s, "ing"); if v then return v, form end
        v, form = try(s .. "e", "ing"); if v then return v, form end
        if s:sub(-1) == s:sub(-2, -2) then v, form = try(s:sub(1, -2), "ing"); if v then return v, form end end
        if s:find("y$") then v, form = try(s:sub(1, -2) .. "ie", "ing"); if v then return v, form end end
    end
    if w:find("ed$") and #w > 3 then
        local s = w:sub(1, -3)
        v, form = try(s, "pastpp"); if v then return v, form end
        v, form = try(w:sub(1, -2), "pastpp"); if v then return v, form end
        if w:find("ied$") then v, form = try(w:sub(1, -4) .. "y", "pastpp"); if v then return v, form end end
        if s:sub(-1) == s:sub(-2, -2) then v, form = try(s:sub(1, -2), "pastpp"); if v then return v, form end end
    end
    if w:find("s$") and #w > 2 then
        v, form = try(w:sub(1, -2), "s"); if v then return v, form end
        if w:find("es$") then v, form = try(w:sub(1, -3), "s"); if v then return v, form end end
        if w:find("ies$") then v, form = try(w:sub(1, -4) .. "y", "s"); if v then return v, form end end
    end
end
local function isVerbish(w) return verbOf(w) ~= nil end
T.verbOf, T.nounOf = function(w) return verbOf(w) end, function(w) return nounOf(w) end

-- ------------------------------------------------------------------ tokenizer
-- token: { t = "w" word | "x" keep as-is (links, numbers, codes) | "p" punctuation, s = text, cap = bool }
local function tokenize(msg)
    local toks, i, n = {}, 1, #msg
    while i <= n do
        local c = msg:sub(i, i)
        local s, e
        if c == "|" then
            s, e = msg:find("^|c%x%x%x%x%x%x%x%x|H.-|h.-|h|r", i)
            if not s then s, e = msg:find("^|H.-|h.-|h", i) end
            if not s then s, e = msg:find("^|T.-|t", i) end
            if not s then s, e = msg:find("^|c%x%x%x%x%x%x%x%x.-|r", i) end
            if not s then s, e = i, i end
            toks[#toks + 1] = { t = "x", s = msg:sub(s, e) }
            i = e + 1
        elseif c == "{" then
            s, e = msg:find("^{.-}", i)
            if not s then s, e = i, i end
            toks[#toks + 1] = { t = "x", s = msg:sub(s, e) }
            i = e + 1
        elseif c == "[" then -- bracketed names (quest names, items typed by hand) stay as they are
            s, e = msg:find("^%[.-%]", i)
            if not s then s, e = i, i end
            toks[#toks + 1] = { t = "x", s = msg:sub(s, e) }
            i = e + 1
        elseif (c == ":" or c == ";" or c == "=") and msg:sub(i + 1, i + 1):find("[%)%(DPpOo/3|\\%]%[]") then
            toks[#toks + 1] = { t = "x", s = "\2" .. msg:sub(i, i + 1) .. "\2" } -- :) ;) :D emoticons
            i = i + 2
        elseif (c == "<" and msg:sub(i + 1, i + 1) == "3") or (c == "^" and msg:sub(i + 1, i + 1) == "^") then
            toks[#toks + 1] = { t = "x", s = "\2" .. msg:sub(i, i + 1) .. "\2" }
            i = i + 2
        elseif c:find("%d") then
            s, e = msg:find("^[%d%.,:]*%d[%w]*", i)
            toks[#toks + 1] = { t = "x", s = msg:sub(s, e), num = true }
            i = e + 1
        elseif c:find("%a") then
            s, e = msg:find("^%a[%a']*", i)
            local word = msg:sub(s, e)
            word = word:gsub("'+$", "")
            if msg:sub(e + 1, e + 1):find("%d") then -- "lf1m", "x2" style codes
                local _, e2 = msg:find("^[%w]*", e + 1)
                toks[#toks + 1] = { t = "x", s = msg:sub(s, e2) }
                e = e2
            else
                toks[#toks + 1] = { t = "w", s = word, cap = word:find("^%u") ~= nil }
            end
            i = e + 1
        elseif c:find("%s") then
            i = i + 1
        elseif c:byte() >= 128 then -- already non-English text (accents etc.): keep the run
            s, e = msg:find("^[\128-\255%a]+", i)
            toks[#toks + 1] = { t = "x", s = msg:sub(s, e) }
            i = e + 1
        else
            toks[#toks + 1] = { t = "p", s = c }
            i = i + 1
        end
    end
    return toks
end
T.tokenize = tokenize

-- ------------------------------------------------------------------ the grammar pass over one clause
local function translateClause(words, out)
    local i, n = 1, #words
    local subj, subjPl, subjG, subjIdx -- current subject person / plural / gender / out index of its pronoun
    local neg, nextInf, cond, past, maybe = false, false, false, false, false
    local zuNext = false
    local lastVerb -- out index of last verb { vk = conj|inf|imp|ger|pp }
    local clauseStart = true
    local possessor
    local pendingSubj -- German questions: "kannst du" - the pronoun goes after the verb
    local subjNP -- out index of a noun-phrase subject
    local subVerbEnd = false -- German "dass/weil/wenn ...": the verb goes to the end

    local function emit(s, kind, extra)
        local e = extra or {}
        e.s, e.kind = s, kind
        out[#out + 1] = e
        return #out
    end
    local function w(k) local t = words[k]; return t and t.k end
    local function dropSubject()
        if subjIdx and out[subjIdx] and out[subjIdx].dropme then out[subjIdx].s = "" end
        subjIdx = nil
    end
    local function pronounFor(p, k, guys)
        if guys then return L.subj[6] end
        if k == "she" then return L.she end
        if k == "it" then return L.it end
        return L.subj[p]
    end
    -- question order took the subject ("can you", "are you", "do you"): set it, and say it if the language does
    local function invert(p, k, guys)
        subj, subjPl = p, (p == 4 or p == 5 or p == 6)
        if k == "she" then subjG = "f" elseif k == "it" and L.itG then subjG = L.itG end
        if L.dropSubj then return end
        local s = pronounFor(p, k, guys)
        if L.qInvert then pendingSubj = s
        else subjIdx = emit(s, "subj") end
    end
    local function afterVerb()
        if not pendingSubj then return end
        local last = out[#out]
        -- Swedish particle verbs: "letar du efter", not "letar efter du"
        if L.subjAfterFirst and last and last.kind == "verb" and last.s:find(" ") then
            local first, rest = last.s:match("^(%S+)%s+(.+)$")
            last.s = first
            emit(pendingSubj, "subj"); emit(rest, "verb")
        else
            emit(pendingSubj, "subj")
        end
        pendingSubj = nil
    end
    -- the verb (and its "no"/"ne...pas"/"nicht"/"不"); tail = second part (participle, separable prefix)
    local auxKind -- "fut" / "modal" right before an infinitive
    local function emitVerb(s, vk, tail, tense)
        if vk == "inf" and L.inf then s = L.inf(s, auxKind) end
        if tense == "fut" or tense == "modal" then auxKind = tense elseif vk ~= "inf" then auxKind = nil end
        local post
        if neg then
            local pre
            pre, s, post = L.negate(s, tense, vk)
            if pre then emit(pre, "neg") end
            neg = false
        end
        dropSubject()
        lastVerb = emit(s, "verb", { vk = vk })
        if subVerbEnd and vk == "conj" then out[lastVerb].toEnd = true; out[lastVerb].finite = true end
        if vk == "inf" and L.infEnd then out[lastVerb].toEnd = true; if zuNext then out[lastVerb].s = "zu " .. s end end
        zuNext = false
        afterVerb()
        if tail and tail ~= "" then emit(tail, "tail", { toEnd = L.infEnd }) end
        if post then emit(post, "negpost", { toEnd = L.negEnd }) end
        clauseStart = false
        return lastVerb
    end
    -- conjugate an infinitive with everything we know about the clause
    local curEn
    local function emitConj(inf, form)
        if nextInf then nextInf = false; return emitVerb(inf, "inf") end
        local imp = L.impersonal and L.impersonal[curEn or ""]
        if imp and not cond and not past and (form == "base" or form == "s") then
            local person = subj or ((form == "s") and 3 or 1)
            local npe = (not subjIdx) and subjNP and out[subjNP]
            if npe and npe.regen and L.impersonalNoun and L.impersonalNoun[curEn] then
                local how = L.impersonalNoun[curEn]
                npe.s = (how.pre or "") .. npe.regen(how.case)
                local idx = emitVerb(how.word, "conj")
                out[idx].impersonal = true
                return idx
            end
            if subjIdx and out[subjIdx] then out[subjIdx].s = "" end
            local idx = emitVerb(imp[person] or imp[1], "conj")
            out[idx].impersonal = true
            return idx
        end
        if form == "ing" then
            if L.ger then return emitVerb(L.ger(inf), "ger") end
            if subj then local s2, t2 = L.conj(inf, subj); return emitVerb(s2, "conj", t2) end
            return emitVerb(inf, "inf")
        end
        local person = subj
        if cond then
            cond = false
            local s, tail = L.conj(inf, person or 1, "cond")
            return emitVerb(s, "conj", tail, "cond")
        end
        if not person then
            if clauseStart and form == "base" and NOIMP[curEn or ""] then
                if not L.dropSubj then subjIdx = emit(L.subj[1], "subj") end
                local s, tail = L.conj(inf, 1)
                return emitVerb(s, "conj", tail)
            end
            if clauseStart and (form == "base") then
                local isNeg = neg
                neg = false
                local s, pre, post = L.imp(inf, isNeg)
                if pre then emit(pre, "neg") end
                lastVerb = emit(s, "verb", { vk = isNeg and "conj" or "imp" })
                if post then emit(post, "negpost", { toEnd = L.negEnd }) end
                clauseStart = false
                return lastVerb
            end
            person = (form == "s") and 3 or 1
            if not L.dropSubj then subjIdx = emit(L.subj[person], "subj") end
        end
        local tense = (past or form == "past" or form == "pastpp") and L.pastTense() or nil
        past = false
        if maybe then maybe = false end
        local s, tail = L.conj(inf, person, tense)
        return emitVerb(s, "conj", tail, tense)
    end
    -- object pronoun after a verb
    local function emitObject(k)
        local v = lastVerb and out[lastVerb]
        local mode = L.objMode
        if mode == "de" then
            local tab = (v and DATIVE_V[v.en or ""]) and L.objDat or L.obj
            local pron = tab[k]
            if v and v.vk == "inf" then
                -- "warten auf" + dich -> "auf dich ... warten"
                local verb, prep = v.s:match("^(.-%S) (%S+)$")
                local PREP_TAIL = { auf = "acc", ["für"] = "acc", an = "acc", mit = "dat", nach = "dat" }
                if verb and PREP_TAIL[prep] then
                    v.s = verb
                    local p2 = (PREP_TAIL[prep] == "dat" and L.objDat or L.obj)[k]
                    tinsert(out, lastVerb, { s = prep .. " " .. p2, kind = "pron" }); lastVerb = lastVerb + 1
                    return
                end
                tinsert(out, lastVerb, { s = pron, kind = "pron" }); lastVerb = lastVerb + 1
                return
            end
            if v then
                -- after the verb (and after "du" in a question)
                local at = lastVerb + 1
                while out[at] and (out[at].kind == "subj" or out[at].kind == "pron") do at = at + 1 end
                tinsert(out, at, { s = pron, kind = "pron" })
                for z = at + 1, #out do if out[z].kind == "negpost" then local np = table.remove(out, z); tinsert(out, #out + 1, np); break end end
                return
            end
            emit(pron, "pron")
            return
        end
        if mode == "pt" then
            local pron = L.obj[k]
            if v then
                if L.objAfter[k] then tinsert(out, lastVerb + 1, { s = pron, kind = "pron" }); return end
                if v.kind == "phrase" and v.vk == "inf" then
                    local a, b = v.s:match("^(.*) (%S+)$")
                    if a then v.s = a .. " " .. pron .. " " .. b; return end
                end
                tinsert(out, lastVerb, { s = pron, kind = "pron" }); lastVerb = lastVerb + 1
                return
            end
            emit(pron, "pron")
            return
        end
        if mode == "zh" then
            local pron = L.obj[k]
            if v then
                local at = lastVerb + 1
                tinsert(out, at, { s = pron, kind = "pron" })
                return
            end
            emit(pron, "pron")
            return
        end
        local pron = L.obj[k]
        if v then
            if mode == "es" then
                if v.vk == "inf" then v.s = v.s .. pron; return end
                if v.vk == "imp" or v.vk == "ger" then v.s = L.stressAccent(v.s) .. pron; return end
            elseif mode == "fr" then
                if v.vk == "imp" then v.s = v.s .. "-" .. (L.objImp[k] or pron); return end
                if v.en == "need" and (k == "it" or k == "them") then pron = "en" end
                if v.kind == "phrase" and v.vk == "inf" then
                    local a, b = v.s:match("^(.*) (%S+)$")
                    if a then v.s = a .. " " .. pron .. " " .. b; return end
                end
            end
            if v.vk == "conj" or v.vk == "inf" or v.vk == "ger" then
                tinsert(out, lastVerb, { s = pron, kind = "pron" })
                lastVerb = lastVerb + 1
                return
            end
        end
        emit(pron, "pron")
    end
    -- gustar/encantar: "I like it" -> "me gusta"
    local function emitGustar(inf, form)
        local io = L.gustar[subj or 1]
        if neg then emit("no", "neg"); neg = false end
        dropSubject()
        local tense = (past or form == "past" or form == "pastpp") and "pret" or (cond and "cond") or nil
        past, cond = false, false
        if nextInf then nextInf = false end
        emit(io, "pron")
        lastVerb = emit(L.conj(inf, 3, tense), "verb", { vk = "gustar" })
        clauseStart = false
        if w(i + 1) == "it" or w(i + 1) == "that" and not words[i + 2] then i = i + 1 end
        if w(i + 1) == "to" then i = i + 1 end
    end

    -- read a noun phrase starting at k; returns next index or nil when there's no noun phrase here
    local function nounPhrase(k)
        local j = k
        local quant, det, poss, num, intens
        local pre, post, nouns, plural = {}, {}, {}, false
        local q = w(j)
        if q == "all" or q == "both" then quant = ADJ[q]; j = j + 1 end
        q = w(j)
        if q and DET[q] then det = q; j = j + 1
        elseif q and POSSKEYS[q] then poss = q; j = j + 1
        elseif words[j] and words[j].num then num = words[j].s; j = j + 1
        end
        while true do
            q = w(j)
            if not q then break end
            if INTENSKEYS[q] and w(j + 1) and ADJ[w(j + 1)] then intens = L.intens[q]; j = j + 1; q = w(j) end
            if ADJ[q] and (nounOf(w(j + 1) or "") or ADJ[w(j + 1) or ""] or (words[j + 1] and words[j + 1].t == "x" and not words[j + 1].num)) then
                local a = ADJ[q]
                if a.pre or L.adjAllPre then pre[#pre + 1] = { a.x, intens } else post[#post + 1] = { a.x, intens } end
                intens = nil
                j = j + 1
            else
                break
            end
        end
        -- nouns (up to 2: "fire mage" -> "mago de fuego")
        while #nouns < 2 do
            q = w(j)
            local t = words[j]
            if not t then break end
            local nn, pl = nil, false
            if t.t == "x" and not t.num then nn = { x = t.s, g = L.defaultG or "m", keep = true }
            elseif t.phrase and (det or poss) and #nouns == 0 then
                nn = { x = t.phrase, g = L.guessG and L.guessG(t.phrase) or "m", keep = true }
            elseif q then
                nn, pl = nounOf(q)
                if nn and #nouns == 0 and (det or poss or num or #pre > 0 or #post > 0) == false then
                    -- bare noun: only take it if it isn't better read as a verb here
                    if isVerbish(q) and ((subj and not lastVerb) or nextInf or (clauseStart and not words[j + 1]) or (clauseStart and words[j + 1] and (DET[w(j + 1)] or POSSKEYS[w(j + 1)] or OBJKEYS[w(j + 1)]))) and not ADJ[q] then nn = nil end
                end
                if nn and #nouns == 1 and isVerbish(q) and not pl then nn = nil end
            end
            if not nn then break end
            nouns[#nouns + 1] = { nn, pl, q }
            j = j + 1
            if t.t == "x" then break end
        end
        if #nouns == 0 then return nil end
        local head = nouns[#nouns][1]
        plural = nouns[#nouns][2]
        if num and num ~= "1" then plural = true end
        if det == "these" or det == "those" then plural = true end
        local g = head.g
        -- German case: after a verb -> accusative, after mit/von/zu... -> dative
        local case = "nom"
        local pv = out[#out]
        if pv and pv.kind == "prep" and L.prepCase then
            case = L.prepCase[pv.en or ""] or "acc"
        elseif pv and pv.kind == "prep" then
            case = (L.datPreps and L.datPreps[pv.en or ""]) and "dat" or "acc"
        elseif pv and pv.kind == "phrase" then
            case = "acc"
        elseif pv and pv.kind == "wh" and pv.wh == "how" and L.howManyCase then
            case = L.howManyCase
        elseif pv and (pv.kind == "conj" or pv.kind == "wh" or pv.kind == "subj") then
            case = "nom"
        elseif lastVerb and out[lastVerb] and not out[lastVerb].be then
            local DAT_NP = { help = 1, follow = 1, thank = 1, answer = 1, trust = 1, believe = 1, listen = 1 }
            case = out[lastVerb].impersonal and "nom" or DAT_NP[out[lastVerb].en or ""] and "dat" or "acc"
        end
        local function build(case)
        local parts = {}
        local detKind
        if quant then
            if L.quantAfterDet and not plural then
                tinsert(pre, 1, { L.quantWord or quant.x })
                if not det and not poss and not num then det = "the" end
            else
                parts[#parts + 1] = L.adj(quant.x, g, plural, false, { case = case, quant = true, anim = head.anim })
                if L.quantNoDet and plural and det == "the" then det = nil
                elseif not det and not poss and not num and not L.quantNoDet then det = "the" end
            end
        end
        local hasAdj = (#pre + #post) > 0
        if num then
            parts[#parts + 1] = L.num(num, head)
        elseif det then
            parts[#parts + 1] = L.det(det, g, plural, case, head, hasAdj)
            detKind = (det == "a" or det == "an") and "indef" or "def"
        elseif poss then
            parts[#parts + 1] = L.poss(poss, g, plural, case)
            detKind = "indef"
        end
        for _, a in ipairs(pre) do
            if a[2] then parts[#parts + 1] = a[2] end
            parts[#parts + 1] = L.adj(a[1], g, plural, true, { det = detKind, case = case, attr = true, anim = anim, num = num, poss = poss ~= nil })
        end
        local hs
        local anim = head.anim
        if head.keep then hs = head.x
        elseif L.nounForm then hs = L.nounForm(head, plural, case, num, (not num) and (det or (poss and "poss")) or nil, hasAdj)
        elseif plural then hs = head.pl or L.plural(head.x, head) else hs = head.x end
        if case == "dat" and plural and L.datPlural then hs = L.datPlural(hs) end
        if #nouns == 2 then hs = L.compound(nouns[1][1].x, hs, nouns[1][1]) end
        parts[#parts + 1] = hs
        for _, a in ipairs(post) do
            if a[2] then parts[#parts + 1] = a[2] end
            parts[#parts + 1] = L.adj(a[1], g, plural, false, { det = detKind, case = case })
        end
        return concat(parts, L.npJoin or " ")
        end
        local np = build(case)
        if possessor then np = L.possessor(np, possessor); possessor = nil end
        -- personal "a": "maté al jefe"
        local hk = nouns[#nouns][3]
        hk = hk and (NOUN[hk] and hk or PLURALS[hk] or (hk:gsub("e?s$", "")))
        if L.personalA and pv and pv.kind == "verb" and not pv.be and pv.en ~= "have" and pv.en ~= "need"
            and (det == "the" or det == "this" or det == "that" or poss) and ANIM[hk or ""] and not quant then
            np = "a " .. np
        end
        local npIdx = emit(np, "noun", { g = g, pl = plural, regen = build })
        if not subj and not lastVerb then subjG, subjPl = g, plural; subj = plural and 5 or 3; subjIdx = nil; subjNP = npIdx end
        clauseStart = false
        return j
    end

    while i <= n do
        local t = words[i]
        local k = t.k
        local nx = w(i + 1)
        local handled = true

        if t.t == "x" and t.s:find("^\2") then
            emit(t.s, "x")
        elseif t.t == "x" then
            local j = (not t.num or nounOf(nx or "")) and nounPhrase(i)
            if j then i = j - 1 else emit(t.s, "x") end
        elseif t.phrase and t.orig and (nextInf or cond) and isVerbish(t.orig[1].k) then
            -- "can someone rez me": the grammar needs these words one by one
            table.remove(words, i)
            for z = #t.orig, 1, -1 do tinsert(words, i, t.orig[z]) end
            n = #words
            i = i - 1
        elseif t.phrase then
            if subjIdx and out[#out] and #out == subjIdx then dropSubject() end
            local pidx = emit(t.phrase, "phrase")
            local pk = L.phraseKind and L.phraseKind(t.phrase)
            if pk then out[pidx].vk = pk; lastVerb = pidx end
            if pk == "inf" and L.infEnd then
                local a, b = t.phrase:match("^(.*) (%S+)$")
                if a then out[pidx].s = a; out[pidx].vk = "conj"; lastVerb = emit(b, "verb", { vk = "inf", toEnd = true }) end
            end
            clauseStart = false
            -- a verb right after a phrase ("where can i find" + noun / "can you help" + verb) is an infinitive
            if nx and isVerbish(nx) and not nounOf(nx) then
                nextInf = true
                if pk == "imp" and L.w.a_inf ~= "" then emit(L.w.a_inf, "prep") end
            end
            if L.phraseModal and L.phraseModal(t.phrase) then nextInf = nx and isVerbish(nx) or false end
        elseif k == "not" or k == "never" then
            if k == "never" then emit(L.w.never, "adv") else neg = true end
            if k == "not" and not (nx and (isVerbish(nx) or BE[nx] or MODAL[nx])) then emit(L.w["not"] or select(1, L.negate("")) or "", "neg"); neg = false end
        elseif SUBJ[k] and not (lastVerb and out[lastVerb] and out[#out] == out[lastVerb] and OBJKEYS[k] and k ~= "i" and k ~= "we" and k ~= "they" and k ~= "he" and k ~= "she")
            and not (#out > 0 and out[#out].kind == "prep") then
            -- subject pronoun
            local p = SUBJ[k]
            local guys = false
            if nx and (ESTAR[nx] or ADJ[nx] or PREDKEYS[nx]) and not isVerbish(nx) and not BE[nx] and not MODAL[nx] and not (k == "it" and lastVerb) then
                tinsert(words, i + 1, { t = "w", k = (p == 1 and "am") or (p == 3 and "is") or "are", s = "are" }) -- "u ready?"
                n = #words
            end
            if k == "you" and (nx == "guys" or nx == "all") then p = 6; guys = true end
            subj, subjPl = p, (p == 4 or p == 5 or p == 6)
            if k == "it" and L.itG then subjG = L.itG end
            if k == "she" then subjG = "f" end
            local x = pronounFor(p, k, guys)
            local drop = L.dropSubj and (k ~= "he" and k ~= "she" and k ~= "they" and not guys)
            if k == "it" and L.dropSubj then x = "" end
            subjIdx = emit(x, "subj", { dropme = drop })
            if guys then i = i + 1 end
            clauseStart = false
        elseif OBJKEYS[k] and (lastVerb or (#out > 0 and out[#out].kind == "prep")) then
            local prev = out[#out]
            if prev and prev.kind == "prep" then
                if prev.s == L.w.with and (k == "me" or k == "you") and L.w.with_me then prev.s = (k == "me") and L.w.with_me or L.w.with_you
                else emit(L.prepObjFor and L.prepObjFor(prev.en, k) or L.prepObj[k], "pron") end
            elseif k == "her" and nx and nounOf(nx) then
                handled = false
            else
                emitObject(k)
            end
        elseif BE[k] then
            local form = BE[k]
            -- question order: "are you ready" / "is it far"
            if nx and SUBJ[nx] and (clauseStart or (#out > 0 and out[#out].kind == "wh")) then
                local p, guys = SUBJ[nx], false
                if nx == "you" and (w(i + 2) == "guys" or w(i + 2) == "all") then p = 6; guys = true end
                invert(p, nx, guys)
                if guys then i = i + 1 end
                i = i + 1; nx = w(i + 1)
            end
            local person = subj or (form == 1 and 1) or (form == 2 and 2) or 3
            if form == "past" and not subj then person = (k == "were") and 2 or 3 end
            if (k == "is" or k == "was") and not subj then person = 3 end
            local pg, ppl = subjG, subjPl
            local pv = out[#out]
            if pv and pv.kind == "noun" and (not lastVerb or lastVerb < #out) and #out ~= subjIdx then
                person = pv.pl and 5 or 3; pg, ppl = pv.g, pv.pl
                if k == "are" or k == "were" then person = 5; ppl = true end
            end
            local j = i + 1
            if w(j) == "not" then neg = true; j = j + 1 end
            while w(j) and (INTENSKEYS[w(j)] or w(j) == "still" or w(j) == "just" or w(j) == "all" or w(j) == "already") and not ESTAR[w(j)] do j = j + 1 end
            if words[j] and words[j].phrase and words[j].orig and select(2, verbOf(words[j].orig[1].k)) == "ing" then
                local t2 = words[j]
                table.remove(words, j)
                for z = #t2.orig, 1, -1 do tinsert(words, j, t2.orig[z]) end
                n = #words
            end
            local after = w(j)
            local afterV, afterForm = nil, nil
            if after then afterV, afterForm = verbOf(after) end
            local wherePrev = false
            for z = #out, 1, -1 do if out[z].kind == "wh" then wherePrev = out[z].wh == "where" or out[z].wh == "how"; break end end
            local tense = (form == "past") and "imperf" or nil
            if after == "going" and w(j + 1) == "to" then
                emitVerb(L.future(person, tense), "conj", nil, "fut")
                nextInf = true
                i = j + 1
            elseif afterForm == "ing" and afterV then
                local s1, s2
                if form == "inf" then s1, s2 = L.progInf(afterV.inf)
                else s1, s2 = L.prog(person, tense, afterV.inf) end
                emitVerb(s1, s2 and (form == "inf" and "inf" or "conj") or "conj", nil, tense)
                for z = i + 1, j - 1 do if w(z) ~= "not" then local e = WORD[w(z)] or L.intens[w(z)]; if e then emit(e, "adv") end end end
                if s2 then lastVerb = emit(s2, "verb", { vk = "ger" }) end
                out[lastVerb].en = afterV.en
                i = j
            elseif form == "pp" then
                emitVerb(L.pp(L.beInf(true)), "pp")
            else
                local isPred = after and PREDKEYS[after] and not nounOf(w(j + 1) or "") and (not ADJ[after] or PRED_EVEN_IF_ADJ[after])
                local isAdj = after and ADJ[after] and not nounOf(w(j + 1) or "") and not PREDKEYS[after]
                local isPP = after and afterV and (afterForm == "pastpp" or afterForm == "pp") and not nounOf(after) and not PREDKEYS[after]
                local useEstar = (after and DIRS[after]) or (after and (ESTAR[after] or (afterV and (afterForm == "pastpp" or afterForm == "pp") and not nounOf(after))))
                    or wherePrev
                local what = (after and DIRS[after]) and "loc" or isPred and ((LOCWORDS[after] and "loc") or "pred") or isAdj and "adj" or isPP and "pp"
                    or (after and LOCWORDS[after]) and "loc" or wherePrev and "loc" or (not after and "none") or "noun"
                if form == "inf" then
                    if nextInf then nextInf = false end
                    emitVerb(L.beInf(useEstar, what), "inf")
                else
                    local cop = L.copula(person, tense, useEstar, what)
                    local post
                    if neg then
                        local pre
                        pre, cop, post = L.negate(cop, tense, "conj")
                        if pre then emit(pre, "neg") end
                        neg = false
                    end
                    dropSubject()
                    lastVerb = emit(cop, "verb", { vk = "conj", be = true, toEnd = subVerbEnd or nil, finite = subVerbEnd or nil })
                    afterVerb()
                    if post then emit(post, "negpost", { toEnd = L.negEnd }) end
                    clauseStart = false
                    -- "where the mailbox is" -> "dónde está el buzón"
                    if L.whInvert and not after and out[lastVerb - 1] and out[lastVerb - 1].kind == "noun" and out[lastVerb - 2] and out[lastVerb - 2].kind == "wh" then
                        local v = table.remove(out, lastVerb)
                        tinsert(out, lastVerb - 1, v)
                        lastVerb = lastVerb - 1
                    end
                end
                if after and DIRS[after] then
                    emit(L.dir(NOUN[after] and NOUN[after].x or after), "noun")
                    i = j
                elseif isPred then
                    local pr = L.pred[after]
                    if ADJ[after] and pr and not L.predFixed then pr = L.adj(pr, pg or "m", ppl, false, { pred = true }) end
                    emit(pr or after, "adv")
                    i = j
                end
                -- predicate adjective agrees with the subject
                if isAdj then
                    for z = i + 1, j - 1 do local m = w(z); if m ~= "not" and INTENSKEYS[m] then emit(L.intens[m], "adv") end end
                    emit(L.adj(ADJ[after].x, pg or "m", ppl, false, { pred = true }), "adj")
                    i = j
                elseif isPP then
                    emit(L.adj(L.pp(afterV.inf), pg or "m", ppl, false, { pred = true, pp = true }), "adj")
                    i = j
                end
            end
        elseif k == "there" and nx and BE[nx] then
            local form = BE[nx]
            local s = form == "past" and L.w.there_was or L.w.there_is
            if w(i + 2) == "not" then
                local pre, s2, post = L.negate(s, nil, "conj")
                if pre then emit(pre, "neg") end
                emit(s2, "verb")
                if post then emit(post, "negpost", { toEnd = L.negEnd }) end
                i = i + 1
            else
                emit(s, "verb")
            end
            lastVerb = nil
            i = i + 1
            clauseStart = false
        elseif k == "have" or k == "has" or k == "had" or k == "having" then
            if nx and SUBJ[nx] and clauseStart then invert(SUBJ[nx], nx); i = i + 1; nx = w(i + 1) end
            local person = subj or (k == "has" and 3) or 1
            local j = i + 1
            if w(j) == "not" then neg = true; j = j + 1 end
            -- "have never seen", "have already done": hold the adverb, place it around the perfect
            local perfAdv
            if PERF_ADV[w(j) or ""] and WORD[w(j)] then
                local av0, af0 = verbOf(w(j + 1) or "")
                if av0 and (af0 == "pp" or af0 == "pastpp") then perfAdv = WORD[w(j)]; j = j + 1 end
            end
            local after = w(j)
            local av, af = nil, nil
            if after then av, af = verbOf(after) end
            local HAVE = VERB.have and VERB.have.inf
            if after == "to" then
                if nextInf then emitVerb(L.haveToInf and L.haveToInf() or HAVE, "inf") else emitVerb(L.haveTo(person, k == "had" and L.pastTense() or nil), "conj") end
                nextInf = true
                i = j
            elseif after == "got" or after == "gotten" then
                if w(j + 1) == "to" then
                    emitVerb(L.haveTo(person), "conj"); nextInf = true; i = j + 1
                else
                    curEn = "have"; subj = subj or person
                    emitConj(HAVE, "base"); curEn = nil
                    i = j
                end
            elseif after == "been" then
                local av2, af2 = verbOf(w(j + 1) or "")
                if af2 == "ing" then
                    local s1, s2, tail3 = L.perfProg(av2.inf, person)
                    emitVerb(s1, "conj", tail3)
                    if s2 then lastVerb = emit(s2, "verb", { vk = "ger" }) end
                    i = j + 1
                else
                    local s1, tail = L.perfBeen(person)
                    emitVerb(s1, "conj", tail); i = j
                end
            elseif av and (af == "pp" or af == "pastpp") and not nounOf(after) and k ~= "having" then
                local s, tail = L.perf(av.inf, person, k == "had" and "imperf" or nil)
                if perfAdv and L.advPerf ~= "after" and (L.advPerf == "afterAux" or not pendingSubj) then
                    if L.advPerf == "afterAux" and s:find(" ") then
                        local a1, a2 = s:match("^(%S+)%s+(.+)$")
                        s = a1 .. " " .. perfAdv .. " " .. a2
                    else
                        emit(perfAdv, "adv")
                    end
                    perfAdv = nil
                end
                emitVerb(s, "conj", tail, "perf")
                out[lastVerb].en = av.en
                if perfAdv then emit(perfAdv, "adv") end
                i = j
            else
                curEn = "have"
                if k == "having" then emitConj(HAVE, "ing")
                else emitConj(HAVE, k == "had" and "past" or (k == "has" and "s" or "base")) end
                curEn = nil
                if lastVerb and out[lastVerb] then out[lastVerb].en = "have" end
            end
        elseif k == "do" or k == "does" or k == "did" then
            local aux = false
            if nx == "not" then aux = true; neg = true; i = i + 1; nx = w(i + 1)
            elseif nx and SUBJ[nx] and nx ~= "it" and (w(i + 2) and (isVerbish(w(i + 2)) or w(i + 2) == "not")) then
                aux = true
                local p, guys = SUBJ[nx], false
                if nx == "you" and (w(i + 2) == "guys" or w(i + 2) == "all") then p = 6; guys = true; i = i + 1 end
                invert(p, nx, guys)
                i = i + 1
                if w(i + 1) == "not" then neg = true; i = i + 1 end
            end
            if aux then
                if k == "did" then past = true end
                if k == "does" and not subj then subj = 3 end
            else
                emitConj(VERB["do"] and VERB["do"].inf or "do", k == "did" and "past" or (k == "does" and "s" or "base"))
            end
        elseif MODAL[k] then
            if nx and INDEFKEYS[nx] and (clauseStart or (#out > 0 and out[#out].kind == "wh")) then
                if L.qInvert then pendingSubj = L.indef[nx] else emit(L.indef[nx], "subj") end
                subj = (nx == "everyone" or nx == "everybody") and 5 or 3
                i = i + 1
            elseif nx and SUBJ[nx] and (clauseStart or (#out > 0 and out[#out].kind == "wh")) then
                local p, guys = SUBJ[nx], false
                if nx == "you" and (w(i + 2) == "guys" or w(i + 2) == "all") then p = 6; guys = true; i = i + 1 end
                invert(p, nx, guys)
                i = i + 1
            end
            if w(i + 1) == "not" then neg = true; i = i + 1 end
            local person = subj or 1
            if k == "can" or k == "could" or k == "should" or k == "must" then
                emitVerb(L.modal(k, person), "conj", nil, "modal"); nextInf = true
            elseif k == "will" or k == "shall" then emitVerb(L.future(person), "conj", nil, "fut"); nextInf = true
            elseif k == "would" then
                cond = true
                if neg then
                    -- "wouldn't" - negation goes on the conditional verb
                end
                if L.dropSubj then dropSubject() end
            elseif k == "may" or k == "might" then emit(L.w.maybe, "adv"); maybe = true
            end
            clauseStart = false
        elseif k == "let" and (nx == "us" or nx == "me") then
            if nx == "us" then emitVerb(L.w.lets, "conj")
            else lastVerb = emit(L.w.letMe, "verb", { vk = "imp" }) end
            nextInf = true
            i = i + 1
            clauseStart = false
        elseif k == "to" then
            local pv = out[#out]
            if pv and pv.kind == "subj" and out[#out - 1] and out[#out - 1].kind == "verb" then pv = out[#out - 1] end
            if nx and isVerbish(nx) and not (nounOf(nx) and not VERB[nx]) and (not (w(i + 2) == nil and nounOf(nx)) or (pv and pv.kind == "verb")) then
                if not (pv and pv.kind == "verb") and not (pv and pv.kind == "conj") then
                    if L.w.para ~= "" then emit(L.w.para, "prep") end
                end
                local pv2 = out[lastVerb or 0]
                if L.zu and not (pv2 and NO_ZU[pv2.en or ""]) then zuNext = true end
                nextInf = true
            else
                if L.w.to ~= "" then emit(L.w.to, "prep", { en = "to" }) end
            end
        elseif k == "that" and out[#out] and out[#out].kind == "conj" and out[#out].s == L.w.que then
            -- "i think that ..." - the "que/dass" is already there
        elseif k == "that" and not (nx and (nounOf(nx) or ADJ[nx])) then
            if nx and (SUBJ[nx] or w(i + 1) == "the") and (lastVerb or (out[#out] and out[#out].kind == "phrase")) then
                if L.w.que ~= "" then emit(L.w.que, "conj", { barrier = true }) end
                if L.subVerbEnd then subVerbEnd = true end
            else emit(L.w.that_pron, "pron") end
        elseif k == "how" and nx == "many" then
            local nn = nounOf(w(i + 2) or "")
            emit(L.howMany(nn and nn.g or "m"), "wh", { wh = "how" })
            i = i + 1
        elseif INTERJ[k] and (clauseStart or i == n) and not (nx and (DET[nx] or POSSKEYS[nx])) and (k ~= "sure" or not nx) then
            emit(CUSTOM[k] or PHRASE1[k] or WORD[k] or t.s, "word")
            clauseStart = true
        elseif WH[k] then
            local x = WORD[k] or t.s
            if k == "what" and nx and BE[nx] and (POSSKEYS[w(i + 2) or ""] or DET[w(i + 2) or ""]) then x = L.w.which end
            emit(x, "wh", { wh = k })
            clauseStart = true -- "where are you" - question order follows
        elseif (k == "so" or k == "too" or k == "very" or k == "really") and nx and ADJ[nx] and not nounOf(w(i + 2) or "") then
            emit(L.intens[k], "adv")
        elseif INDEFKEYS[k] and nx and (isVerbish(nx) or BE[nx]) and not MODAL[nx] and not L.dropSubj and L.indef[k] then
            subj = (k == "everyone" or k == "everybody") and 5 or 3
            subjIdx = emit(L.indef[k], "subj")
            clauseStart = false
        elseif k == "each" and not (nx and nounOf(nx)) then
            emit(L.w.each, "word")
        elseif k == "too" and not nx then
            emit(L.w.too_end, "adv")
        elseif k:find("'s$") then
            possessor = t.s:sub(1, -3)
            if not (nx and (nounOf(nx) or ADJ[nx])) then emit(L.possessor(L.w.thatOne or "", possessor), "noun"); possessor = nil end
        else
            handled = false
        end

        if not handled then
            local startsNP = DET[k] or POSSKEYS[k] or k == "all" or k == "both"
            local v, vform = verbOf(k)
            local nn = nounOf(k)
            local preferVerb = v and (subj or nextInf or cond or maybe or clauseStart)
            if v and nn then
                local prev = out[#out]
                if prev and prev.kind == "prep" then preferVerb = false
                elseif (subj and lastVerb == nil) or nextInf or cond or maybe then preferVerb = true
                elseif clauseStart then preferVerb = (nx ~= nil) and (DET[nx] or POSSKEYS[nx] or OBJKEYS[nx] or SUBJ[nx] or nx == "here" or nx == "there" or nx == "up" or nx == "down" or nx == "it" or (nounOf(nx) and true)) and true or false
                else preferVerb = false end
                if vform ~= "base" and vform ~= "ing" and not nn then preferVerb = true end
            end
            if startsNP and not (k == "that" and nx and not (nounOf(nx) or ADJ[nx])) then
                local j = nounPhrase(i)
                if j then i = j - 1
                elseif POSSKEYS[k] then emit(L.poss(k, "m", false, "nom") or t.s, "det")
                elseif k == "a" or k == "an" then emit(L.w.a, "det")
                elseif k == "the" then emit(L.w.the, "det")
                elseif k == "some" then emit(L.w.some, "word")
                elseif k == "all" then emit(L.w.all, "adv")
                elseif WORD[k] then emit(WORD[k], "word")
                else emit(t.s, "x") end
            elseif v and (preferVerb or not nn) and not (ADJ[k] and lastVerb and out[lastVerb] and out[lastVerb].be) then
                local likeVerb = (v.en == "like" or v.en == "love")
                if likeVerb and not ((subj or lastVerb == nil) and not (#out > 0 and out[#out].kind == "verb" and not out[#out].be) and (subj or cond)) and not nextInf then
                    emit(L.w.like_prep, "prep", { en = "like" })
                elseif likeVerb and L.gustar and not nextInf then
                    emitGustar(v.inf, vform)
                else
                    -- "verb + ing" after a verb like "start/keep/stop" -> infinitive
                    local pv = out[#out]
                    if vform == "ing" and lastVerb and out[lastVerb] and out[lastVerb].kind == "verb" then
                        nextInf = true
                    elseif vform == "base" and pv and pv.kind == "verb" and lastVerb == #out and not nextInf then
                        if A_AFTER[pv.en or ""] and L.w.a_inf ~= "" then emit(L.w.a_inf, "prep") end
                        if A_AFTER[pv.en or ""] and L.zu then zuNext = true end
                        nextInf = true
                    end
                    curEn = v.en
                    emitConj(v.inf, vform)
                    curEn = nil
                    if lastVerb and out[lastVerb] then out[lastVerb].en = v.en end
                    if SAYV[v.en] and nx and (DET[nx] or POSSKEYS[nx] or (SUBJ[nx] and nx ~= "it" and nx ~= "you") or nounOf(nx)) and w(i + 2) then
                        if L.w.que ~= "" then emit(L.w.que, "conj", { barrier = true }) end
                        if L.subVerbEnd then subVerbEnd = true end
                        subj, subjIdx, subjG, subjPl = nil, nil, nil, nil
                    end
                end
            elseif nn or ADJ[k] then
                local j = nounPhrase(i)
                if j then i = j - 1
                elseif ADJ[k] then
                    emit(L.adj(ADJ[k].x, subjG or "m", subjPl, false, { pred = true }), "adj")
                else
                    emit(WORD[k] or t.s, "word")
                end
            elseif WORD[k] then
                local x = WORD[k]
                local kind = PREPS[k] and "prep" or "word"
                if k == "for" and nx and words[i + 1] and words[i + 1].num then x = L.w.during end
                local enK = k
                if (k == "on" or k == "in" or k == "at") and L.w.at then x = L.w.at end
                if k == "in" and words[i + 1] and words[i + 1].num and L.w.in_time then x = L.w.in_time; enK = "in_time" end
                if k == "when" and L.w.when_conj and not clauseStart then x = L.w.when_conj end
                if x ~= "" then emit(x, kind, { en = enK, barrier = L.subVerbEnd and (k == "because" or k == "if" or (k == "when" and not clauseStart) or k == "but" or k == "and" or k == "or") or nil }) end
                if L.subVerbEnd and (k == "because" or k == "if" or (k == "when" and not clauseStart)) then subVerbEnd = true end
                if k == "and" or k == "or" or k == "but" or k == "because" or k == "so" or k == "if" or k == "when" then
                    if k ~= "and" and k ~= "or" then subj = nil; subjIdx = nil end
                    clauseStart = (k == "and" or k == "or") and (out[lastVerb or 0] and out[lastVerb].vk == "imp") or false
                end
            else
                emit(t.s, "x") -- unknown word: keep it (names, zones, slang)
            end
        end
        i = i + 1
    end
    if pendingSubj then emit(pendingSubj, "subj") end
end

-- join pieces (German: infinitives / participles / "nicht" move to the end of the clause)
local function assemble(out)
    if L.postClause then L.postClause(out) end
    local tailx = {}
    while #out > 0 and out[#out].kind == "x" and (out[#out].s or ""):find("^\2") do tinsert(tailx, 1, table.remove(out)) end
    -- each part of the clause ("..., weil ...") moves its own verbs to its own end
    local front = {}
    local seg = {}
    local function flushSeg()
        local f, negs, back, fin = {}, {}, {}, {}
        for _, e in ipairs(seg) do
            if e.s and e.s ~= "" then
                if e.finite then fin[#fin + 1] = e.s
                elseif e.kind == "negpost" and e.toEnd then negs[#negs + 1] = e.s
                elseif e.toEnd then back[#back + 1] = e.s
                else f[#f + 1] = e.s end
            end
        end
        for _, x in ipairs(f) do front[#front + 1] = x end
        for _, x in ipairs(negs) do front[#front + 1] = x end
        for _, x in ipairs(back) do front[#front + 1] = x end
        for _, x in ipairs(fin) do front[#front + 1] = x end
        seg = {}
    end
    for _, e in ipairs(out) do
        if e.barrier then flushSeg() end
        seg[#seg + 1] = e
    end
    flushSeg()
    for _, e in ipairs(tailx) do front[#front + 1] = e.s end
    local s
    if L.joiner == "" then
        -- Chinese: no spaces, except between two pieces of Latin text (names, numbers, kept words)
        local buf = {}
        for idx, p in ipairs(front) do
            if idx > 1 and front[idx - 1]:find("[%w%]%)]$") and p:find("^[%w%[|]") then buf[#buf + 1] = " " end
            buf[#buf + 1] = p
        end
        s = concat(buf)
    else
        s = concat(front, " ")
    end
    if L.post then s = L.post(s) end
    return s
end

local function phraseAt(words, i)
    for len = math.min(MAXP, #words - i + 1), 2, -1 do
        local keys = {}
        local ok = true
        for z = i, i + len - 1 do
            if words[z].t ~= "w" then ok = false break end
            keys[#keys + 1] = words[z].k
        end
        if ok then
            local key = concat(keys, " ")
            local hit = CUSTOM[key] or (not MULTI[key] and PHRASE[key])
            if hit then return hit, len end
        end
    end
end

-- translate one message from English into language `code`
function T.To(msg, code)
    if not msg or msg == "" then return msg end
    use(code or "es")
    local toks = tokenize(msg)
    -- expand contractions / shorthand into separate word tokens
    local ex = {}
    for _, t in ipairs(toks) do
        if t.t == "w" then
            local low = t.s:lower()
            local e = EXPAND[low]
            if e and e ~= low then
                local first = true
                for p in e:gmatch("%S+") do
                    ex[#ex + 1] = { t = "w", s = p, k = p, cap = first and t.cap }
                    first = false
                end
            else
                t.k = low
                ex[#ex + 1] = t
            end
        else
            ex[#ex + 1] = t
        end
    end
    -- glue multi-word nouns/verbs ("auction house", "looking for") into one word
    do
        local m, z = {}, 1
        while z <= #ex do
            local t = ex[z]
            local done = false
            if t.t == "w" then
                for len = 3, 2, -1 do
                    local keys, ok = {}, true
                    for q = z, z + len - 1 do
                        if not ex[q] or ex[q].t ~= "w" then ok = false break end
                        keys[#keys + 1] = ex[q].k
                    end
                    local key = ok and concat(keys, " ")
                    local plainKey = key and key:gsub("s$", "")
                    local dyn = false
                    if key and not MULTI[key] and not MULTI[plainKey] then
                        local v1, f1 = verbOf(keys[1])
                        local prevK = m[#m] and m[#m].k
                        if v1 and f1 ~= "base" then
                            local baseKey = v1.en .. key:sub(#keys[1] + 1)
                            if VERB[baseKey] and (not PHRASE[key] or (prevK and BE[prevK]) or (prevK and SUBJ[prevK] and m[#m - 1] and BE[m[#m - 1].k])) then
                                ENGFORM[key] = { baseKey, f1 }
                                dyn = true
                            end
                        end
                    end
                    if key and (MULTI[key] or MULTI[plainKey] or dyn) and not CUSTOM[key] then
                        m[#m + 1] = { t = "w", s = key, k = key, cap = t.cap }
                        z = z + len
                        done = true
                        break
                    end
                end
            end
            if not done then m[#m + 1] = t; z = z + 1 end
        end
        ex = m
    end
    -- split into sentences (. ! ?) and clauses (, ;)
    local pieces = {}
    local sentence = {}
    local clause = {}
    local firstCap = nil
    local P = L.punct or {}

    local function flushClause(p)
        sentence[#sentence + 1] = { words = clause, punct = p }
        clause = {}
    end
    local function flushSentence(endp)
        if #clause > 0 or endp then flushClause(endp) end
        local texts = {}
        local hasWh = false
        for _, c in ipairs(sentence) do
            local words = c.words
            if words[1] and words[1].t == "w" and WH[words[1].k] then hasWh = true end
            local out = {}
            if #words == 1 and words[1].t == "w" and (CUSTOM[words[1].k] or PHRASE1[words[1].k]) then
                out[1] = { s = CUSTOM[words[1].k] or PHRASE1[words[1].k] }
            else
                local merged, z = {}, 1
                while z <= #words do
                    local hit, len = nil, nil
                    if words[z].t == "w" then hit, len = phraseAt(words, z) end
                    if not hit and words[z].t == "w" and CUSTOM[words[z].k] then hit, len = CUSTOM[words[z].k], 1 end
                    if not hit and words[z].t == "w" then
                        local k1 = words[z].k
                        if PHRASE1[k1] and not (WORD[k1] or NOUN[k1] or VERB[k1] or ADJ[k1] or SUBJ[k1] or verbOf(k1) or nounOf(k1)) then
                            hit, len = PHRASE1[k1], 1
                        end
                    end
                    if hit then
                        local orig = {}
                        for q = z, z + len - 1 do orig[#orig + 1] = words[q] end
                        merged[#merged + 1] = { t = "w", k = "\1", phrase = hit, s = hit, orig = orig }
                        z = z + len
                    else
                        merged[#merged + 1] = words[z]
                        z = z + 1
                    end
                end
                translateClause(merged, out)
                if L.whMove then L.whMove(out) end
            end
            local s = assemble(out)
            local pc = c.punct and c.punct ~= "" and c.punct or ""
            if pc ~= "" and P[pc] and c ~= sentence[#sentence] then pc = P[pc] end
            texts[#texts + 1] = { s = s, p = pc }
        end
        if endp and L.invQ and (endp == "?" or endp == "!") and #texts > 1 then
            texts[#texts].s = (endp == "?" and "¿" or "¡") .. texts[#texts].s
        end
        local parts = {}
        for idx, tx in ipairs(texts) do
            local pc = tx.p
            if idx == #texts and endp then pc = "" end
            parts[#parts + 1] = tx.s .. pc
        end
        local s = concat(parts, L.joiner == "" and "" or " ")
        s = s:gsub("%s+", " "):gsub(" ([,;:%.!%?])", "%1"):gsub("^%s+", ""):gsub("%s+$", "")
        if s ~= "" then
            if L.invQ then
                if endp == "?" and not s:find("¿") then s = "¿" .. s
                elseif endp == "!" and not s:find("¡") then s = "¡" .. s end
            end
            if L.question and endp == "?" then s = L.question(s, hasWh)
            elseif endp then s = s .. (P[endp] or endp) end
            if L.invQ and endp == "?" and not s:find("%?$") then s = s .. "?" end
            pieces[#pieces + 1] = s
        end
        sentence = {}
    end

    for idx, t in ipairs(ex) do
        if firstCap == nil and (t.t == "w") then firstCap = t.cap and t.k ~= "i" end
        if t.t == "p" then
            local p = t.s
            if p == "." or p == "!" or p == "?" then
                if #clause == 0 and #sentence == 0 and #pieces > 0 then
                    pieces[#pieces] = pieces[#pieces] .. (P[p] or p)
                else
                    flushSentence(p)
                end
            elseif p == "," or p == ";" or p == ":" then
                flushClause(p)
            else
                clause[#clause + 1] = { t = "x", s = p, punct = true }
            end
        else
            clause[#clause + 1] = t
        end
    end
    if #clause > 0 or #sentence > 0 then
        -- no "?" typed but it's clearly a question ("where is the inn", "anyone want to group")
        local first = (sentence[1] and sentence[1].words[1]) or clause[1]
        local second = (sentence[1] and sentence[1].words[2]) or clause[2]
        local qs = { anyone = 1, anybody = 1, someone = 1 }
        local fk, sk = first and first.k, second and second.k
        if fk and (WH[fk] or qs[fk] or ((BE[fk] or MODAL[fk] or fk == "do" or fk == "does" or fk == "did" or fk == "have" or fk == "has") and sk and SUBJ[sk])) then
            flushSentence("?")
        else
            flushSentence(nil)
        end
    end
    local res = concat(pieces, L.joiner == "" and "" or " "):gsub("\2", "")
    if firstCap and res ~= "" and not L.noCaps then
        local lead = (res:find("^¿") or res:find("^¡")) and 2 or 0
        res = res:sub(1, lead) .. U.upperFirst(res:sub(lead + 1))
    end
    return res
end
function T.ToSpanish(msg) return T.To(msg, "es") end

-- ------------------------------------------------------------------ other language -> English (rough gloss)
local function engS(v)
    if v == "have" then return "has" elseif v == "be" then return "is" elseif v == "do" then return "does" elseif v == "go" then return "goes" end
    local first, rest = v:match("^(%S+)(.*)$")
    local s = first
    if s:find("[sxz]$") or s:find("[cs]h$") or s:find("o$") then s = s .. "es"
    elseif s:find("[^aeiou]y$") then s = s:sub(1, -2) .. "ies"
    else s = s .. "s" end
    return s .. rest
end
local function engPast(v)
    local ev = ENGVERB[v]
    if ev and ev.past then return ev.past end
    local first, rest = v:match("^(%S+)(.*)$")
    local s = first
    local ev1 = ENGVERB[first]
    if ev1 and ev1.past then return ev1.past .. rest end
    if s:find("e$") then s = s .. "d"
    elseif s:find("[^aeiou]y$") then s = s:sub(1, -2) .. "ied"
    else s = s .. "ed" end
    return s .. rest
end
local function engPP(v)
    local ev = ENGVERB[v]
    if ev and ev.pp then return ev.pp end
    return engPast(v)
end
local DOUBLE = { run = 1, sit = 1, stop = 1, get = 1, put = 1, cut = 1, hit = 1, swim = 1, begin = 1, win = 1, shop = 1, drop = 1, plan = 1, chat = 1, grab = 1, rob = 1 }
local function engIng(v)
    local first, rest = v:match("^(%S+)(.*)$")
    local s = first
    if DOUBLE[s] then s = s .. s:sub(-1) .. "ing"
    elseif s:find("ie$") then s = s:sub(1, -3) .. "ying"
    elseif s:find("[^e]e$") then s = s:sub(1, -2) .. "ing"
    else s = s .. "ing" end
    return s .. rest
end
local PRON_EN = { "I", "you", "", "we", "they", "you guys" }
local BE_EN = { "I am", "you are", "is", "we are", "they are", "you guys are" }
local WAS_EN = { "I was", "you were", "was", "we were", "they were", "you guys were" }

-- build the "foreign word -> English" table for one language from its own word lists and verb rules
local function buildReverse(Lg)
    if Lg.rev then return Lg.rev end
    local t = buildLang(Lg)
    local R = { word = {}, phrase = {}, kind = {}, maxp = 1 }
    Lg.rev = R
    local function add(x, en, kind, force)
        if not x or x == "" or x:find("\5", 1, true) then return end
        x = lower(x)
        if Lg.code == "fr" then x = x:gsub("'(%S)", "' %1") end
        if x:find(" ") then
            if force or not R.phrase[x] then
                R.phrase[x] = en
                local n = select(2, x:gsub(" ", "")) + 1
                if n > R.maxp then R.maxp = n end
            end
            return
        end
        if force or not R.word[x] then R.word[x] = en; R.kind[x] = kind end
        local plain = strip(x)
        if plain ~= x and not R.word[plain] then R.word[plain] = en; R.kind[plain] = kind end
    end
    R.add = add
    for line in (Lg.pack.rev or ""):gmatch("[^\n]+") do
        local x, en = line:match("^%s*(.-)%s*=%s*(.-)%s*$")
        if x and x ~= "" then
            local kind = "phrase"
            if not x:find(" ") and (en:find("^I ") or en:find("^you ") or en:find("^we ") or en:find("^they ") or en == "can"
                or en == "could" or en == "should" or en == "wants" or en == "could you" or en == "do you want") then kind = "verb" end
            add(x, en, kind, true)
        end
    end
    for line in (Lg.pack.phrases or ""):gmatch("[^\n]+") do
        local en, x = line:match("^%s*(.-)%s*=%s*(.-)%s*$")
        if en and x and x ~= "" then add(x, en, "phrase") end
    end
    for en, x in pairs(t.WORD) do add(x, en, "word") end
    local keys = {}
    for en in pairs(t.NOUN) do keys[#keys + 1] = en end
    table.sort(keys)
    for _, en in ipairs(keys) do
        local e = t.NOUN[en]
        add(e.x, en, "noun")
        local enPl = en:find("s$") and en or (en:find("[^aeiou]y$") and en:sub(1, -2) .. "ies") or (en:find("[sxz]$") or en:find("[cs]h$")) and en .. "es" or en .. "s"
        for p, b in pairs(PLURALS) do if b == en then enPl = p end end
        local ok, pl = pcall(function() return e.pl or Lg.plural(e.x, e) end)
        if ok and pl and pl ~= e.x then add(pl, enPl, "noun") end
    end
    keys = {}
    for en in pairs(t.ADJ) do keys[#keys + 1] = en end
    table.sort(keys)
    for _, en in ipairs(keys) do
        local a = t.ADJ[en]
        local kind = (a.pre or Lg.adjAllPre) and "preadj" or "adj"
        add(a.x, en, kind)
        for _, g in ipairs({ "m", "f", "n" }) do
            for _, pl in ipairs({ false, true }) do
                local ok, f = pcall(Lg.adj, a.x, g, pl, false, { pred = false, det = "def", case = "nom", attr = true })
                if ok then add(f, en, kind) end
                ok, f = pcall(Lg.adj, a.x, g, pl, false, { det = "indef", case = "nom", attr = true })
                if ok then add(f, en, kind) end
            end
        end
    end
    keys = {}
    for en in pairs(t.VERB) do keys[#keys + 1] = en end
    table.sort(keys)
    local function first(s) return s and (s:match("^(%S+)") or s) end
    for _, en in ipairs(keys) do
        local v = t.VERB[en]
        local inf = v.inf
        if not inf:find(" ") or Lg.code == "zh" then
            add(inf, en, "inf")
            for p = 1, 6 do
                local ok, pres = pcall(Lg.conj, inf, p)
                local enp = (p == 3) and engS(en) or (PRON_EN[p] .. " " .. en)
                if en == "be" then enp = BE_EN[p] end
                if ok and pres and not pres:find(" ") then add(pres, enp, "verb") end
                local okc, cnd = pcall(Lg.conj, inf, p, "cond")
                if okc and cnd then add(first(cnd) == cnd and cnd or nil, (p == 3) and ("would " .. en) or (PRON_EN[p] .. " would " .. en), "verb") end
                if Lg.code == "es" then
                    local okp, pret = pcall(Lg.conj, inf, p, "pret")
                    local enpast = engPast(en)
                    if en == "be" then enpast = (p == 1 or p == 3) and "was" or "were" end
                    if okp and pret then add(pret, (p == 3) and enpast or (PRON_EN[p] .. " " .. enpast), "verb") end
                end
                local oki, imf = pcall(Lg.conj, inf, p, "imperf")
                if oki and imf and not imf:find(" ") then add(imf, (p == 3) and ("used to " .. en) or (PRON_EN[p] .. " used to " .. en), "verb") end
            end
            if Lg.ger then local ok, g = pcall(Lg.ger, inf); if ok then add(g, engIng(en), "ger") end end
            local okpp, pp = pcall(Lg.pp, inf)
            if okpp and pp then add(pp, engPP(en), "pp") end
            local okm, im = pcall(Lg.imp, inf, false)
            if okm and im then add(im, en, "verb") end
        end
    end
    if Lg.revExtra then Lg.revExtra(add, BE_EN, WAS_EN) end
    return R
end
T.buildReverse = function(code) return buildReverse(NS.LANGS[code or "es"]) end
function T.AddRev(code, x, en) local R = buildReverse(NS.LANGS[code]); R.add(x, en, "phrase", true) end

-- markers: words only that language uses
local function markerSet(Lg)
    if Lg.markerSet then return Lg.markerSet end
    local m = {}
    for w in (Lg.markers or ""):gmatch("%S+") do m[lower(w)] = true end
    Lg.markerSet = m
    return m
end

-- English word we know about? (any language pack's tables or the shared English lists)
-- returns 1 for a plain English word, 2 for one that only looks English by its ending (could be foreign: estas)
local function isEnglishWord(ew)
    if SUBJ[ew] or DET[ew] or POSSKEYS[ew] or BE[ew] or MODAL[ew] or EXPAND[ew] or ENGFORM[ew] or ENGVERB[ew] then return 1 end
    local t = buildLang(NS.LANGS.es)
    if t.WORD[ew] or t.NOUN[ew] or t.VERB[ew] or t.ADJ[ew] or t.PHRASE1[ew] then return 1 end
    local saved = { L, NOUN, ADJ, VERB, WORD, PHRASE, PHRASE1, MULTI, MAXP, CUSTOM }
    use("es")
    local r = nounOf(ew) or verbOf(ew)
    L, NOUN, ADJ, VERB, WORD, PHRASE, PHRASE1, MULTI, MAXP, CUSTOM = unpack(saved)
    return r and 2 or false
end
-- chat noise that says nothing about the language
local NEUTRAL = { lol = true, lmao = true, rofl = true, xd = true, haha = true, hahaha = true, ok = true, okay = true, gg = true,
    jaja = true, jajaja = true, kk = true, k = true, omg = true, wtf = true, ty = true, np = true, pls = true, plz = true }

-- which language is this message in? returns "es"/"fr"/"de"/"zh" or nil (English / unknown)
function T.Detect(msg)
    if not msg or msg == "" then return nil end
    local clean = msg:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|H.-|h(.-)|h", ""):gsub("%[.-%]", "")
    if U.hasKana(clean) then return NS.LANGS.ja and "ja" or nil end
    if U.hasHangul(clean) then return NS.LANGS.ko and "ko" or nil end
    if U.isChinese(clean) and NS.LANGS.zh then return "zh" end
    if U.hasCyrillic(clean) then return NS.LANGS.ru and "ru" or nil end
    local words = {}
    for word in clean:gmatch("[%a\128-\255']+") do words[#words + 1] = lower(word) end
    if #words == 0 then return nil end
    local en = 0
    local enKnown = {}
    for idx, wl in ipairs(words) do
        local eng = (EXPAND[wl] and 1) or (not wl:find("'") and isEnglishWord(wl))
        if NEUTRAL[wl] then enKnown[idx] = 3
        elseif not wl:find("[\128-\255]") and eng then en = en + 1; enKnown[idx] = eng end
    end
    local best, bestScore = nil, 0
    for _, code in ipairs(T.ORDER) do
        local Lg = NS.LANGS[code]
        if Lg and code ~= "zh" and code ~= "ja" and code ~= "ko" then
            local R = buildReverse(Lg)
            local mk = markerSet(Lg)
            local not_ = Lg.notMarkers or {}
            local sp, only, enL = 0, 0, en
            for idx, wl in ipairs(words) do
                local bare = wl:gsub("^[ldjmnstcq]'", "")
                if (mk[wl] or mk[bare]) and not not_[wl] and not NEUTRAL[wl] then sp = sp + 1 end
                local known = R.word[wl] or R.word[strip(wl)] or R.word[bare]
                if known and enKnown[idx] == 2 then enL = enL - 1; only = only + 1 -- "estas": a real word here
                elseif known and not enKnown[idx] then only = only + 1 end
            end
            local en = enL
            local accents = 0
            for _, a in ipairs(Lg.accents or {}) do if clean:find(a, 1, true) then accents = 2 break end end
            local score = sp + only * 0.75 + accents
            local ok = (only >= 2 and only + sp > en) or (sp + accents >= 2 and sp >= en * 0.6) or (#words <= 3 and sp + accents >= 1 and en == 0)
            if ok and score > bestScore then best, bestScore = code, score end
        end
    end
    return best
end
function T.LooksSpanish(msg) return T.Detect(msg) == "es" end
function T.LooksForeign(msg) return T.Detect(msg) ~= nil end

local OBJ_REV = { me = "me", te = "you", lo = "it", la = "her", le = "him", nos = "us", les = "them", los = "them", las = "them",
    moi = "me", toi = "you", lui = "him", leur = "them", ["m'"] = "me", ["t'"] = "you", ["l'"] = "it", vous = "you", nous = "us" }
local SUBJ_DROP = { yo = true, ["tú"] = true, nosotros = true, ellos = true, ellas = true, ustedes = true,
    je = true, ["j'"] = true, tu = true, nous = true, vous = true, ils = true, elles = true }

-- rough English for a line in language `code` (auto-detected when nil)
function T.ToEnglish(msg, code)
    code = code or T.Detect(msg) or "es"
    local Lg = NS.LANGS[code]
    if not Lg then return msg end
    local R = buildReverse(Lg)
    local cjk = code == "zh" or Lg.cjkSeg
    local items = {}
    local i, n = 1, #msg
    while i <= n do
        local c = msg:sub(i, i)
        local s, e
        if c == "|" then
            s, e = msg:find("^|c%x%x%x%x%x%x%x%x|H.-|h.-|h|r", i)
            if not s then s, e = msg:find("^|H.-|h.-|h", i) end
            if not s then s, e = i, i end
            items[#items + 1] = { keep = msg:sub(s, e) }
            i = e + 1
        elseif c == "[" then
            s, e = msg:find("^%[.-%]", i)
            if not s then s, e = i, i end
            items[#items + 1] = { keep = msg:sub(s, e) }
            i = e + 1
        elseif cjk and msg:find("^\227\128[\128-\191]", i) then
            local ch = msg:sub(i, i + 2) -- 、。「」 and friends
            items[#items + 1] = { p = ({ ["、"] = ",", ["。"] = ".", ["「"] = "\"", ["」"] = "\"", ["　"] = " " })[ch] or ch }
            i = i + 3
        elseif cjk and msg:find("^\239[\128-\191][\128-\191]", i) then
            items[#items + 1] = { p = msg:sub(i, i + 2) } -- full-width ，。？！
            i = i + 3
        elseif cjk and msg:find("^[\227-\237][\128-\191][\128-\191]", i) then
            -- Chinese has no spaces: take the longest dictionary word starting here
            local got
            for len = 6, 1, -1 do
                local piece = msg:sub(i, i + len * 3 - 1)
                if #piece == len * 3 and (R.phrase[piece] or R.word[piece]) then got = piece break end
            end
            got = got or msg:sub(i, i + 2)
            items[#items + 1] = { w = got, raw = got }
            i = i + #got
        elseif c:find("[%a\128-\255]") then
            s, e = msg:find("^[%a\128-\255']+", i)
            local word = msg:sub(s, e)
            word = word:gsub("^\194[\161\191]", "")
            if code == "fr" then
                -- l'ami -> l' + ami
                local a, b = word:match("^(.-')(.+)$")
                if a then items[#items + 1] = { w = lower(a), raw = a }; word = b end
            end
            if word ~= "" then items[#items + 1] = { w = lower(word), raw = word } end
            i = e + 1
        elseif c:find("%d") then
            s, e = msg:find("^%d[%w%.,]*", i)
            items[#items + 1] = { keep = msg:sub(s, e) }
            i = e + 1
        elseif c:find("%s") then
            i = i + 1
        else
            local ch = msg:sub(i, i)
            if c:byte() >= 128 then
                local s2, e2 = msg:find("^[\128-\255]+", i)
                ch = msg:sub(s2, e2); i = e2
            end
            items[#items + 1] = { p = ch }
            i = i + 1
        end
    end
    local outw = {}
    local z = 1
    local sep = cjk and "" or " "
    while z <= #items do
        local it = items[z]
        local done = false
        if it.w then
            for len = math.min(R.maxp + (cjk and 3 or 0), #items - z + 1), 2, -1 do
                local keys, ok = {}, true
                for q = z, z + len - 1 do
                    if not items[q].w then ok = false break end
                    keys[#keys + 1] = items[q].w
                end
                if ok then
                    local key = concat(keys, sep)
                    local hit = R.phrase[key] or R.phrase[strip(key)] or (cjk and R.word[key])
                    if hit then outw[#outw + 1] = { s = hit, kind = "phrase" }; z = z + len; done = true; break end
                end
            end
            if not done then
                local w = it.w
                local hit = R.word[w] or R.word[strip(w)]
                local kind = R.kind[w] or R.kind[strip(w)]
                if (code == "es" or code == "fr") and SUBJ_DROP[w] and items[z + 1] and items[z + 1].w then
                    local k2 = R.kind[items[z + 1].w] or R.kind[strip(items[z + 1].w)]
                    if k2 == "verb" then hit = "" end
                end
                if (code == "es" or code == "fr") and OBJ_REV[w] and items[z + 1] and items[z + 1].w then
                    local k2 = R.kind[items[z + 1].w] or R.kind[strip(items[z + 1].w)]
                    if k2 == "verb" or k2 == "pp" then hit, kind = OBJ_REV[w], "obj" end
                end
                if hit == nil and Lg.clitics then
                    for _, cl in ipairs(Lg.clitics) do
                        if #w > #cl + 2 and w:sub(-#cl) == cl then
                            local base = strip(w:sub(1, -#cl - 1)):gsub("%-$", "")
                            local b = R.word[base]
                            if b then
                                local o = ({ me = "me", te = "you", lo = "it", la = "her", le = "him", nos = "us", los = "them", las = "them", les = "them", se = "", melo = "it to me", telo = "it to you", selo = "it", ["-moi"] = "me", ["-toi"] = "you", ["-le"] = "it", ["-la"] = "her", ["-les"] = "them", ["-nous"] = "us", ["-lui"] = "him" })[cl] or ""
                                hit = b .. (o ~= "" and (" " .. o) or "")
                                kind = R.kind[base]
                                break
                            end
                        end
                    end
                end
                if hit == nil and Lg.revStrip then hit = Lg.revStrip(w, R) end
                if hit == nil then hit = it.raw end
                outw[#outw + 1] = { s = hit, kind = kind or "x" }
                z = z + 1
            end
        else
            outw[#outw + 1] = { s = it.keep or it.p, kind = it.p and "p" or "x" }
            z = z + 1
        end
    end
    -- small reorderings: noun + adjective -> adjective + noun; object pronoun after its verb
    if code == "es" or code == "fr" then
        local k = 1
        while k <= #outw do
            local a, b = outw[k], outw[k + 1]
            if a and b and a.kind == "noun" and b.kind == "adj" then
                outw[k], outw[k + 1] = b, a
                k = k + 2
            elseif a and b and a.kind == "obj" and b.kind == "verb" and outw[k + 2] and outw[k + 2].kind == "inf" then
                outw[k], outw[k + 1], outw[k + 2] = b, outw[k + 2], a
                k = k + 3
            elseif a and b and a.kind == "obj" and (b.kind == "verb" or b.kind == "pp") then
                outw[k], outw[k + 1] = b, a
                k = k + 2
            else
                k = k + 1
            end
        end
    end
    -- Chinese puts "where" last: 邮箱在哪里 -> where is the mailbox
    if code == "zh" then
        for q = #outw, 2, -1 do
            local s = outw[q].s
            if s == "where is" or s == "where" then table.insert(outw, 1, table.remove(outw, q)) break end
        end
    end
    for q = 2, #outw - 1 do
        local a, b = outw[q - 1], outw[q]
        if (a.kind == "verb" or a.kind == "inf") and b.kind ~= "phrase" then
            if b.s == "to the" then b.s = "the" elseif b.s == "to" and outw[q + 1] and outw[q + 1].kind ~= "inf" then b.s = "" end
        end
    end
    for q = 2, #outw do
        local a, b = outw[q - 1], outw[q]
        if b.kind == "inf" and a.kind == "verb" and not a.s:find("can$") and not a.s:find("could$") and not a.s:find("should$") and not a.s:find("would") and not a.s:find("must$") then
            b.s = "to " .. b.s
        end
    end
    local parts = {}
    local ZHP = { ["？"] = "?", ["！"] = "!", ["，"] = ",", ["。"] = ".", ["、"] = "," }
    for _, o in ipairs(outw) do
        if o.s and o.s ~= "" then
            local s = ZHP[o.s] or o.s
            if o.kind == "p" and #parts > 0 and s:find("^[%.,!%?;:]") then parts[#parts] = parts[#parts] .. s
            else parts[#parts + 1] = s end
        end
    end
    local s = concat(parts, " ")
    s = s:gsub("%s+", " "):gsub("^%s+", ""):gsub("%s+$", "")
    s = s:gsub("¿", ""):gsub("¡", "")
    return s
end
