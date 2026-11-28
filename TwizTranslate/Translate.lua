-- TwizTranslate engine: English -> Spanish (phrases + grammar rules) and a rough Spanish -> English
-- gloss for what other players say. Runs entirely inside the game: WoW addons can't reach the
-- internet, so there's no online translator to call.
local _, NS = ...
local D = NS.D
local T = {}
NS.T = T

local tinsert, concat = table.insert, table.concat
local function split(s, sep)
    local t = {}
    for p in (s .. sep):gmatch("(.-)" .. sep) do t[#t + 1] = p end
    return t
end
local function us(s) return (s:gsub("_", " ")) end

-- ------------------------------------------------------------------ UTF-8 helpers
local UP2LOW = { ["Á"] = "á", ["É"] = "é", ["Í"] = "í", ["Ó"] = "ó", ["Ú"] = "ú", ["Ñ"] = "ñ", ["Ü"] = "ü" }
local LOW2UP = {}
for k, v in pairs(UP2LOW) do LOW2UP[v] = k end
local STRIP = { ["á"] = "a", ["é"] = "e", ["í"] = "i", ["ó"] = "o", ["ú"] = "u", ["ü"] = "u" }
local ACUTE = { a = "á", e = "é", i = "í", o = "ó", u = "ú" }

local function lowerES(s)
    s = s:lower()
    return (s:gsub("\195[\128-\159]", function(c) return UP2LOW[c] or c end))
end
local function stripAccents(s) return (s:gsub("\195[\160-\191]", function(c) return STRIP[c] or c end)) end
local function capFirst(s)
    local c2 = s:sub(1, 2)
    if LOW2UP[c2] then return LOW2UP[c2] .. s:sub(3) end
    return s:sub(1, 1):upper() .. s:sub(2)
end

-- add the written accent a word needs once a pronoun is glued on (espera+me -> espérame)
local function stressAccent(w)
    if w:find("[\195]") then return w end
    if not w:find("[aeiou]$") and not w:find("ndo$") then return w end
    local groups, i, n = {}, 1, #w
    while i <= n do
        if w:sub(i, i):find("[aeiou]") then
            local j = i
            while j < n and w:sub(j + 1, j + 1):find("[aeiou]") do j = j + 1 end
            groups[#groups + 1] = { i, j }
            i = j + 1
        else
            i = i + 1
        end
    end
    if #groups < 2 then return w end
    local g = groups[#groups - 1]
    local pos = g[2]
    for k = g[1], g[2] do if w:sub(k, k):find("[aeo]") then pos = k break end end
    return w:sub(1, pos - 1) .. ACUTE[w:sub(pos, pos)] .. w:sub(pos + 1)
end
T.stressAccent = stressAccent

-- ------------------------------------------------------------------ Spanish morphology
local function pluralES(w)
    if w:find(" ") then -- "piedra de hogar" -> "piedras de hogar"
        local a, rest = w:match("^(%S+)(.*)$")
        return pluralES(a) .. rest
    end
    if w:find("[aeiou]$") or w:find("\195[\161\169\179]$") then return w .. "s" end -- vowel, á é ó
    if w:find("z$") then return w:sub(1, -2) .. "ces" end
    local base, acc, last = w:match("^(.-)(\195[\160-\191])([ns])$")
    if base then return base .. (STRIP[acc] or acc) .. last .. "es" end
    return w .. "es"
end
T.pluralES = pluralES

local NATIONAL = { ["español"] = true, ["inglés"] = true, ["francés"] = true, ["alemán"] = true }
local SPECIAL_ADJ = {
    ["algún"] = { "algún", "alguna", "algunos", "algunas" },
    ["ningún"] = { "ningún", "ninguna", "ningunos", "ningunas" },
    ["bueno"] = { "bueno", "buena", "buenos", "buenas", "buen" },
    ["malo"] = { "malo", "mala", "malos", "malas", "mal" },
    ["primero"] = { "primero", "primera", "primeros", "primeras", "primer" },
    ["tercero"] = { "tercero", "tercera", "terceros", "terceras", "tercer" },
    ["todo"] = { "todo", "toda", "todos", "todas" },
    ["cada"] = { "cada", "cada", "cada", "cada" },
    ["más"] = { "más", "más", "más", "más" }, ["menos"] = { "menos", "menos", "menos", "menos" },
    ["gratis"] = { "gratis", "gratis", "gratis", "gratis" },
    ["muchos"] = { "mucho", "mucha", "muchos", "muchas" },
    ["pocos"] = { "poco", "poca", "pocos", "pocas" },
    ["varios"] = { "varios", "varias", "varios", "varias" },
    ["ambos"] = { "ambos", "ambas", "ambos", "ambas" },
    ["cerca"] = { "cerca", "cerca", "cerca", "cerca" }, ["lejos"] = { "lejos", "lejos", "lejos", "lejos" },
    ["bien"] = { "bien", "bien", "bien", "bien" }, ["tarde"] = { "tarde", "tarde", "tarde", "tarde" },
    ["naranja"] = { "naranja", "naranja", "naranja", "naranja" }, ["rosa"] = { "rosa", "rosa", "rosa", "rosa" },
}
-- adjective in the right gender (g "m"/"f") and number; apo = right before a masculine singular noun
local function adjForm(m, g, pl, apo)
    local sp = SPECIAL_ADJ[m]
    if sp then
        if apo and not pl and g ~= "f" and sp[5] then return sp[5] end
        return sp[(g == "f" and 2 or 1) + (pl and 2 or 0)]
    end
    local f = m
    if m:find("o$") then f = m:sub(1, -2) .. "a"
    elseif NATIONAL[m] then f = stripAccents(m) .. "a" end
    local w = (g == "f") and f or m
    if pl then
        if w:find(" ") then return w end
        if NATIONAL[m] and g ~= "f" then return stripAccents(m) .. "es" end
        return pluralES(w)
    end
    return w
end
T.adjForm = adjForm

local IRR = D.irregular
local REG_END = {
    ar = { pres = { "o", "as", "a", "amos", "an" }, pret = { "é", "aste", "ó", "amos", "aron" }, ger = "ando", pp = "ado", subj = "es" },
    er = { pres = { "o", "es", "e", "emos", "en" }, pret = { "í", "iste", "ió", "imos", "ieron" }, ger = "iendo", pp = "ido", subj = "as" },
    ir = { pres = { "o", "es", "e", "imos", "en" }, pret = { "í", "iste", "ió", "imos", "ieron" }, ger = "iendo", pp = "ido", subj = "as" },
}
local function verbClass(inf)
    local e = inf:sub(-2)
    if e == "ír" or inf:sub(-3) == "ír" then return "ir" end
    if REG_END[e] then return e end
    if inf:find("ír$") then return "ir" end
    return "ar"
end
-- change the last e/o/u of the stem (querer -> quier-, poder -> pued-, pedir -> pid-)
local function stemChange(stem, kind)
    local pos
    for k = #stem, 1, -1 do
        local c = stem:sub(k, k)
        if (kind == "ie" or kind == "i") and c == "e" then pos = k break end
        if kind == "ue" and (c == "o" or c == "u") then pos = k break end
    end
    if not pos then return stem end
    local rep = kind == "ie" and "ie" or kind == "i" and "i" or "ue"
    return stem:sub(1, pos - 1) .. rep .. stem:sub(pos + 1)
end

-- multi-word infinitives ("subir de nivel") conjugate the first word only
local function splitInf(inf)
    local a, rest = inf:match("^(%S+)(.*)$")
    return a, rest or ""
end

-- person: 1 yo, 2 tú, 3 él, 4 nosotros, 5 ellos
local function conj(infFull, person, tense)
    local inf, rest = splitInf(infFull)
    person = person or 3
    local irr = IRR[inf] or {}
    local cls = verbClass(inf)
    local stem = inf:gsub("[aeií]r$", ""):gsub("\195\173r$", "")
    if inf == "oír" then stem = "o" end
    local out
    if tense == "pret" then
        if irr.pret then out = split(irr.pret, ",")[person]
        else
            local e = REG_END[cls].pret[person]
            local s = stem
            if person == 1 and cls == "ar" then
                if s:find("c$") then s = s:sub(1, -2) .. "qu"
                elseif s:find("g$") then s = s .. "u"
                elseif s:find("z$") then s = s:sub(1, -2) .. "c" end
            end
            if cls == "ir" and irr.stem and (person == 3 or person == 5) then
                s = stemChange(s, irr.stem == "ue" and "ue" or "i"):gsub("ue", "u")
            end
            if (cls ~= "ar") and s:find("[aeo]$") and (person == 3 or person == 5) then
                e = (person == 3) and "yó" or "yeron"
            end
            out = s .. e
        end
    elseif tense == "imperf" then
        if irr.imperf then out = split(irr.imperf, ",")[person]
        else
            local e = cls == "ar" and { "aba", "abas", "aba", "ábamos", "aban" } or { "ía", "ías", "ía", "íamos", "ían" }
            out = stem .. e[person]
        end
    elseif tense == "cond" then
        local e = { "ía", "ías", "ía", "íamos", "ían" }
        out = (irr.cond or inf) .. e[person]
    else
        if irr.pres then out = split(irr.pres, ",")[person]
        elseif person == 1 and irr.yo then out = irr.yo
        else
            local s = stem
            if irr.stem and person ~= 4 then s = stemChange(s, irr.stem) end
            out = s .. REG_END[cls].pres[person]
        end
    end
    return out .. rest
end
T.conj = conj

local function imperative(infFull, neg)
    local inf, rest = splitInf(infFull)
    local irr = IRR[inf] or {}
    if neg then
        if irr.subj then return irr.subj .. rest end
        local yo = conj(inf, 1)
        local base = yo:gsub("o$", "")
        local cls = verbClass(inf)
        if cls == "ar" then
            if base:find("c$") then base = base:sub(1, -2) .. "qu"
            elseif base:find("g$") then base = base .. "u"
            elseif base:find("z$") then base = base:sub(1, -2) .. "c" end
        end
        return base .. REG_END[cls].subj .. rest
    end
    if irr.imp then return irr.imp .. rest end
    return conj(inf, 3) .. rest
end
T.imperative = imperative

local function gerund(infFull)
    local inf, rest = splitInf(infFull)
    local irr = IRR[inf] or {}
    if irr.ger then return irr.ger .. rest end
    local cls = verbClass(inf)
    local stem = inf:sub(1, -3)
    if cls == "ir" and irr.stem then stem = stemChange(stem, irr.stem == "ue" and "ue" or "i"):gsub("ue", "u") end
    if cls ~= "ar" and stem:find("[aeo]$") then return stem .. "yendo" .. rest end
    return stem .. REG_END[cls].ger .. rest
end
T.gerund = gerund

local function participle(infFull)
    local inf, rest = splitInf(infFull)
    local irr = IRR[inf] or {}
    if irr.pp then return irr.pp .. rest end
    local cls = verbClass(inf)
    return inf:sub(1, -3) .. REG_END[cls].pp .. rest
end
T.participle = participle

-- ------------------------------------------------------------------ dictionaries
local PHRASE, PHRASE1, NOUN, ADJ, VERB, WORD, ENGFORM = {}, {}, {}, {}, {}, {}, {}
local MAXP = 1
local function addPhrase(en, es)
    en = en:lower():gsub("%s+", " "):gsub("^ ", ""):gsub(" $", "")
    local n = select(2, en:gsub(" ", "")) + 1
    if n == 1 then PHRASE1[en] = es else PHRASE[en] = es end
    if n > MAXP then MAXP = n end
end
T.addPhrase = addPhrase

for line in D.phrases:gmatch("[^\n]+") do
    local en, es = line:match("^%s*(.-)%s*=%s*(.-)%s*$")
    if en and en ~= "" then addPhrase(en, es) end
end
for line in D.nouns:gmatch("[^\n]+") do
    local en, es, g, pl = line:match("^%s*(%S+)%s+(%S+)%s+(%a)%s*(%S*)")
    if en then en = us(en) end
    if en and not NOUN[en] then NOUN[en] = { es = us(es), g = g, pl = pl ~= "" and us(pl) or nil, plOnly = (pl ~= "" and pl == es and en:find("s$") ~= nil) or nil } end
end
for line in D.adjs:gmatch("[^\n]+") do
    local en, es, pre = line:match("^%s*(%S+)%s+(%S+)%s*(%S*)")
    if en and not ADJ[en] then ADJ[en] = { es = us(es), pre = pre == "pre" } end
end
for line in D.verbs:gmatch("[^\n]+") do
    local f = {}
    for w in line:gmatch("%S+") do f[#f + 1] = w end
    if f[1] and f[2] then
        local en = f[1]:gsub("_", " ")
        if not VERB[en] then VERB[en] = { inf = us(f[2]), en = en } end
        if f[3] then ENGFORM[f[3]] = ENGFORM[f[3]] or { en, "past" }; VERB[en].past = f[3] end
        if f[4] then
            if not ENGFORM[f[4]] or f[4] == f[3] then ENGFORM[f[4]] = { en, f[3] == f[4] and "pastpp" or "pp" } end
            VERB[en].pp = f[4]
        end
    end
end
for line in D.words:gmatch("[^\n]+") do
    local en, es = line:match("^%s*(%S+)%s+(%S+)")
    if en and not WORD[en] then WORD[en] = us(es) end
end
ENGFORM.has = { "have", "s" }; ENGFORM.does = { "do", "s" }; ENGFORM.goes = { "go", "s" }
ENGFORM.got = { "get", "pastpp" }
local MULTI = {} -- "auction house", "look for"...
for k in pairs(NOUN) do if k:find(" ") then MULTI[k] = true end end
for k in pairs(VERB) do if k:find(" ") then MULTI[k] = true end end

T.NOUN, T.ADJ, T.VERB, T.WORD, T.PHRASE, T.PHRASE1 = NOUN, ADJ, VERB, WORD, PHRASE, PHRASE1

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

-- ------------------------------------------------------------------ English lookups
local function nounOf(w)
    if NOUN[w] then return NOUN[w], NOUN[w].plOnly or false end
    local base = D.plurals[w]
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
T.verbOf, T.nounOf = verbOf, nounOf

local SUBJ = { i = 1, you = 2, he = 3, she = 3, it = 3, we = 4, they = 5 }
local SUBJ_ES = { "yo", "tú", "él", "nosotros", "ellos" }
local OBJ = { me = "me", you = "te", him = "lo", her = "la", it = "lo", us = "nos", them = "los" }
local PREP_OBJ = { me = "mí", you = "ti", him = "él", her = "ella", it = "eso", us = "nosotros", them = "ellos" }
local POSS = { my = { "mi", "mis" }, your = { "tu", "tus" }, his = { "su", "sus" }, her = { "su", "sus" },
    its = { "su", "sus" }, their = { "su", "sus" }, our = { "nuestro", "nuestros", "nuestra", "nuestras" } }
local DET = { the = true, a = true, an = true, this = true, that = true, these = true, those = true, some = true }
local MODAL = { can = true, could = true, will = true, would = true, should = true, must = true, may = true, might = true, shall = true }
local BE = { am = 1, is = 3, are = 2, was = "past", were = "past", be = "inf", been = "pp", being = "ing" }
local ESTAR = { ready = 1, busy = 1, tired = 1, lost = 1, dead = 1, full = 1, done = 1, ok = 1, okay = 1, fine = 1,
    here = 1, there = 1, back = 1, home = 1, sick = 1, drunk = 1, sure = 1, close = 1, near = 1, far = 1, away = 1,
    afk = 1, online = 1, offline = 1, open = 1, closed = 1, broken = 1, finished = 1, alive = 1, angry = 1, happy = 1,
    sad = 1, bored = 1, confused = 1, worried = 1, scared = 1, upset = 1, glad = 1, sleepy = 1, hungry = 1, thirsty = 1,
    empty = 1, safe = 1, late = 1, early = 1, ["in"] = 1, at = 1, on = 1, with = 1, inside = 1, outside = 1, behind = 1,
    oom = 1, naked = 1, cold = 1, hot = 1, right = 1, wrong = 1, alone = 1, still = 1, coming = 1 }
local PREPS = { ["with"] = 1, ["for"] = 1, ["to"] = 1, ["from"] = 1, ["of"] = 1, ["in"] = 1, ["on"] = 1, ["at"] = 1,
    about = 1, without = 1, by = 1, near = 1, behind = 1, after = 1, before = 1, like = 1, against = 1, than = 1, into = 1 }
local INTENS = { very = "muy", really = "muy", so = "tan", too = "demasiado", pretty = "bastante", quite = "bastante",
    super = "súper", extremely = "muy", kinda = "algo", ["kind of"] = "algo" }
local INDEF = { someone = "alguien", anyone = "alguien", somebody = "alguien", anybody = "alguien", everyone = "todos",
    everybody = "todos", nobody = "nadie", noone = "nadie" }
-- verbs that are never commands when they start a sentence ("need a tank" = "I need a tank")
local NOIMP = { need = 1, want = 1, know = 1, think = 1, believe = 1, have = 1, like = 1, love = 1, hope = 1, wish = 1,
    seem = 1, guess = 1, mean = 1, feel = 1, hate = 1, care = 1, understand = 1, prefer = 1, owe = 1, deserve = 1, can = 1 }
-- what follows "be" in a sentence: "I'm back" -> "estoy de vuelta"
local PRED = { back = "de vuelta", home = "en casa", away = "fuera", here = "aquí", there = "allí", afk = "ausente",
    oom = "sin maná", online = "conectado", offline = "desconectado", inside = "dentro", outside = "fuera", ok = "bien",
    okay = "bien", fine = "bien", alone = "solo", close = "cerca", near = "cerca", far = "lejos", coming = "de camino" }
local INTERJ = { thanks = 1, please = 1, sorry = 1, ok = 1, okay = 1, yes = 1, yeah = 1, hello = 1, hi = 1, hey = 1, lol = 1, cool = 1, nice = 1, sure = 1 }
local WH = { what = true, where = true, why = true, how = true, who = true, when = true, which = true }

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

-- ------------------------------------------------------------------ English -> Spanish
local function isVerbish(w) return verbOf(w) ~= nil end

-- the grammar pass over one clause of word tokens
local function translateClause(words, out)
    local i, n = 1, #words
    local subj, subjPl, subjG, subjIdx -- current subject person / plural / gender / out index of its pronoun
    local neg, nextInf, cond, past, maybe = false, false, false, false, false
    local lastVerb -- out index of last verb { vk = conj|inf|imp|ger|pp }
    local clauseStart = true
    local possessor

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
    local function emitVerb(s, vk)
        if neg then emit("no", "neg"); neg = false end
        dropSubject()
        lastVerb = emit(s, "verb", { vk = vk })
        clauseStart = false
        return lastVerb
    end
    -- conjugate an infinitive with everything we know about the clause
    local curEn
    local function emitConj(inf, form)
        if nextInf then nextInf = false; return emitVerb(inf, "inf") end
        if form == "ing" then return emitVerb(gerund(inf), "ger") end
        local person = subj
        if cond then cond = false; return emitVerb(conj(inf, person or 1, "cond"), "conj") end
        if not person then
            if clauseStart and form == "base" and NOIMP[curEn or ""] then
                return emitVerb(conj(inf, 1), "conj")
            end
            if clauseStart and (form == "base") then
                local isNeg = neg
                neg = false
                if isNeg then emit("no", "neg") end
                lastVerb = emit(imperative(inf, isNeg), "verb", { vk = isNeg and "conj" or "imp" })
                clauseStart = false
                return lastVerb
            end
            person = (form == "s") and 3 or 1
        end
        local tense = (past or form == "past" or form == "pastpp") and "pret" or nil
        past = false
        if maybe then maybe = false end
        return emitVerb(conj(inf, person, tense), "conj")
    end
    -- object pronoun after a verb: glue it on (infinitive / command / gerund) or put it before
    local function emitObject(pron)
        local v = lastVerb and out[lastVerb]
        if v then
            if v.vk == "inf" then v.s = v.s .. pron; return end
            if v.vk == "imp" or v.vk == "ger" then v.s = stressAccent(v.s) .. pron; return end
            if v.vk == "conj" then
                tinsert(out, lastVerb, { s = pron, kind = "pron" })
                lastVerb = lastVerb + 1
                return
            end
        end
        emit(pron, "pron")
    end
    -- gustar/encantar: "I like it" -> "me gusta"
    local function emitGustar(inf, form)
        local io = ({ "me", "te", "le", "nos", "les" })[subj or 1]
        if neg then emit("no", "neg"); neg = false end
        dropSubject()
        local tense = (past or form == "past" or form == "pastpp") and "pret" or (cond and "cond") or nil
        past, cond = false, false
        if nextInf then nextInf = false end
        emit(io, "pron")
        lastVerb = emit(conj(inf, 3, tense), "verb", { vk = "gustar" })
        clauseStart = false
        -- swallow a following "it" / "to"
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
        elseif q and POSS[q] then poss = q; j = j + 1
        elseif words[j] and words[j].num then num = words[j].s; j = j + 1
        elseif q and ADJ[q] and ADJ[q].pre and not det then -- "every", "some", "next"...
        end
        while true do
            q = w(j)
            if not q then break end
            if INTENS[q] and w(j + 1) and ADJ[w(j + 1)] then intens = INTENS[q]; j = j + 1; q = w(j) end
            if ADJ[q] and (nounOf(w(j + 1) or "") or ADJ[w(j + 1) or ""] or (words[j + 1] and words[j + 1].t == "x" and not words[j + 1].num)) then
                local a = ADJ[q]
                if a.pre then pre[#pre + 1] = a.es else post[#post + 1] = { a.es, intens } end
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
            if t.t == "x" and not t.num then nn = { es = t.s, g = "m", keep = true }
            elseif t.phrase and (det or poss) and #nouns == 0 then
                local f = t.phrase:match("^(%S+)")
                nn = { es = t.phrase, g = (f:find("a$") or f:find("ión$") or f:find("dad$")) and "f" or "m", keep = true }
            elseif q then
                nn, pl = nounOf(q)
                if nn and #nouns == 0 and (det or poss or num or #pre > 0 or #post > 0) == false then
                    -- bare noun: only take it if it isn't better read as a verb here
                    if isVerbish(q) and ((subj and not lastVerb) or nextInf or (clauseStart and not words[j + 1]) or (clauseStart and words[j + 1] and (DET[w(j + 1)] or POSS[w(j + 1)] or OBJ[w(j + 1)]))) and not ADJ[q] then nn = nil end
                end
                if nn and #nouns == 1 and isVerbish(q) and not pl then nn = nil end
            end
            if not nn then break end
            nouns[#nouns + 1] = { nn, pl }
            j = j + 1
            if t.t == "x" then break end
        end
        if #nouns == 0 then return nil end
        local head = nouns[#nouns][1]
        plural = nouns[#nouns][2]
        if num and num ~= "1" then plural = true end
        if det == "these" or det == "those" then plural = true end
        local g = head.g
        local parts = {}
        if quant then
            parts[#parts + 1] = adjForm(quant.es, g, plural)
            if not det and not poss and not num then det = "the" end
        end
        if det == "the" then parts[#parts + 1] = g == "f" and (plural and "las" or "la") or (plural and "los" or "el")
        elseif det == "a" or det == "an" then parts[#parts + 1] = g == "f" and "una" or "un"
        elseif det == "some" then parts[#parts + 1] = g == "f" and "unas" or "unos"
        elseif det == "this" then parts[#parts + 1] = g == "f" and "esta" or "este"
        elseif det == "that" then parts[#parts + 1] = g == "f" and "esa" or "ese"
        elseif det == "these" then parts[#parts + 1] = g == "f" and "estas" or "estos"
        elseif det == "those" then parts[#parts + 1] = g == "f" and "esas" or "esos"
        elseif poss then
            local p = POSS[poss]
            if #p == 4 then parts[#parts + 1] = p[(plural and 2 or 1) + (g == "f" and 2 or 0)]
            else parts[#parts + 1] = p[plural and 2 or 1] end
        elseif num then parts[#parts + 1] = num
        end
        for _, a in ipairs(pre) do parts[#parts + 1] = adjForm(a, g, plural, true) end
        local hs = head.keep and head.es or (plural and (head.pl or pluralES(head.es)) or head.es)
        parts[#parts + 1] = hs
        if #nouns == 2 then
            local m = nouns[1][1]
            parts[#parts + 1] = "de " .. (m.keep and m.es or m.es)
        end
        for _, a in ipairs(post) do
            if a[2] then parts[#parts + 1] = a[2] end
            parts[#parts + 1] = adjForm(a[1], g, plural)
        end
        if possessor then parts[#parts + 1] = "de " .. possessor; possessor = nil end
        -- personal "a": "maté al jefe"
        local pv = out[#out]
        local ANIM = { boss = 1, player = 1, friend = 1, mob = 1, monster = 1, enemy = 1, guy = 1, man = 1, woman = 1, healer = 1,
            tank = 1, leader = 1, dragon = 1, priest = 1, mage = 1, warrior = 1, rogue = 1, hunter = 1, warlock = 1, druid = 1,
            paladin = 1, shaman = 1, king = 1, queen = 1, people = 1, person = 1, member = 1, officer = 1, kid = 1, brother = 1, sister = 1 }
        local headKey = words[j - 1] and words[j - 1].k
        local hk = headKey and (NOUN[headKey] and headKey or D.plurals[headKey] or (headKey:gsub("e?s$", "")))
        if pv and pv.kind == "verb" and not pv.be and pv.en ~= "have" and pv.en ~= "need" and (det == "the" or det == "this" or det == "that" or poss)
            and ANIM[hk or ""] and not quant then
            tinsert(parts, 1, "a")
        end
        emit(concat(parts, " "), "noun", { g = g, pl = plural })
        if not subj and not lastVerb then subjG, subjPl = g, plural; subj = plural and 5 or 3; subjIdx = nil end
        clauseStart = false
        return j
    end

    while i <= n do
        local t = words[i]
        local k = t.k
        local nx = w(i + 1)
        local handled = true

        if t.t == "x" then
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
            if t.phrase:find("[aeií]r$") then out[pidx].vk = "inf"; lastVerb = pidx
            elseif t.phrase:find("me$") or t.phrase:find("lo$") then out[pidx].vk = "imp"; lastVerb = pidx end
            clauseStart = false
            -- a verb right after a phrase ("where can i find" + noun / "can you help" + verb) is an infinitive
            if nx and isVerbish(nx) and not nounOf(nx) then nextInf = true end
            if nx and isVerbish(nx) and not nounOf(nx) and t.phrase:find("me$") then emit("a", "prep") end
            if t.phrase:find("puedo$") or t.phrase:find("puedes$") or t.phrase:find("quiero$") or t.phrase:find("quieres$")
                or t.phrase:find("necesito$") or t.phrase:find("cómo puedo$") then
                nextInf = nx and isVerbish(nx) or false
            end
        elseif k == "not" or k == "never" then
            if k == "never" then emit("nunca", "adv") else neg = true end
            if k == "not" and not (nx and (isVerbish(nx) or BE[nx] or MODAL[nx])) then emit("no", "neg"); neg = false end
        elseif SUBJ[k] and not (lastVerb and out[lastVerb] and out[#out] == out[lastVerb] and OBJ[k] and k ~= "i" and k ~= "we" and k ~= "they" and k ~= "he" and k ~= "she")
            and not (#out > 0 and out[#out].kind == "prep") then
            -- subject pronoun
            local p = SUBJ[k]
            local guys = false
            if nx and (ESTAR[nx] or ADJ[nx] or PRED[nx]) and not isVerbish(nx) and not BE[nx] and not MODAL[nx] and not (k == "it" and lastVerb) then
                tinsert(words, i + 1, { t = "w", k = (p == 1 and "am") or (p == 3 and "is") or "are", s = "are" }) -- "u ready?"
                n = #words
            end
            if k == "you" and (nx == "guys" or nx == "all") then p = 5; guys = true end
            subj, subjPl = p, (p == 4 or p == 5)
            local es = guys and "ustedes" or (k == "she" and "ella") or SUBJ_ES[p]
            local drop = (k ~= "he" and k ~= "she" and k ~= "they" and not guys)
            subjIdx = emit((k == "it") and "" or es, "subj", { dropme = drop })
            if guys then i = i + 1 end
            clauseStart = false
        elseif OBJ[k] and (lastVerb or (#out > 0 and out[#out].kind == "prep")) then
            local prev = out[#out]
            if prev and prev.kind == "prep" then
                if prev.s == "con" and (k == "me" or k == "you") then prev.s = (k == "me") and "conmigo" or "contigo"
                else emit(PREP_OBJ[k], "pron") end
            elseif k == "her" and nx and nounOf(nx) then
                handled = false
            else
                emitObject(OBJ[k])
            end
        elseif BE[k] then
            local form = BE[k]
            -- question order: "are you ready" / "is it far"
            if nx and SUBJ[nx] and (clauseStart or (#out > 0 and out[#out].kind == "wh")) then
                subj = SUBJ[nx]; if nx == "you" and (w(i + 2) == "guys" or w(i + 2) == "all") then subj = 5; i = i + 1 end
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
            while w(j) and (INTENS[w(j)] or w(j) == "still" or w(j) == "just" or w(j) == "all" or w(j) == "already") and not ESTAR[w(j)] do j = j + 1 end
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
                emitVerb(conj("ir", person, tense), "conj")
                emit("a", "aux")
                nextInf = true
                i = j + 1
            elseif afterForm == "ing" and afterV then
                if form == "inf" then emitVerb("estar", "inf") else emitVerb(conj("estar", person, tense), "conj") end
                for z = i + 1, j - 1 do if w(z) ~= "not" then local e = WORD[w(z)] or INTENS[w(z)]; if e then emit(e, "adv") end end end
                lastVerb = emit(gerund(afterV.inf), "verb", { vk = "ger" })
                i = j
            elseif form == "pp" then
                emitVerb(participle("estar"), "pp")
            else
                local DIRS = { north = 1, south = 1, east = 1, west = 1 }
                local useEstar = (after and DIRS[after]) or (after and (ESTAR[after] or (afterV and (afterForm == "pastpp" or afterForm == "pp") and not nounOf(after))))
                    or wherePrev or (not after and (clauseStart == false and wherePrev))
                local verb = useEstar and "estar" or "ser"
                if form == "inf" then
                    if nextInf then nextInf = false end
                    emitVerb(verb, "inf")
                else
                    if neg then emit("no", "neg"); neg = false end
                    dropSubject()
                    if not subj and k == "is" then -- "it is" already dropped; nothing else to do
                    end
                    lastVerb = emit(conj(verb, person, tense), "verb", { vk = "conj", be = true })
                    clauseStart = false
                    -- "where the mailbox is" -> "dónde está el buzón"
                    if not after and out[lastVerb - 1] and out[lastVerb - 1].kind == "noun" and out[lastVerb - 2] and out[lastVerb - 2].kind == "wh" then
                        local v = table.remove(out, lastVerb)
                        tinsert(out, lastVerb - 1, v)
                        lastVerb = lastVerb - 1
                    end
                end
                if after and DIRS[after] then
                    emit("al " .. NOUN[after].es, "noun")
                    i = j
                elseif after and PRED[after] and not nounOf(w(j + 1) or "") and (not ADJ[after] or after == "afk" or after == "ok" or after == "okay"
                    or after == "fine" or after == "away" or after == "alone" or after == "close" or after == "near" or after == "far"
                    or after == "online" or after == "offline") then
                    local pr = PRED[after]
                    if ADJ[after] then pr = adjForm(pr, pg or "m", ppl) end
                    emit(pr, "adv")
                    i = j
                end
                -- predicate adjective agrees with the subject
                if after and ADJ[after] and not nounOf(w(j + 1) or "") and not PRED[after] then
                    for z = i + 1, j - 1 do local m = w(z); if m ~= "not" and INTENS[m] then emit(INTENS[m], "adv") end end
                    emit(adjForm(ADJ[after].es, pg or "m", ppl), "adj")
                    i = j
                elseif after and afterV and (afterForm == "pastpp" or afterForm == "pp") and not nounOf(after) and not PRED[after] then
                    emit(adjForm(participle(afterV.inf), pg or "m", ppl), "adj")
                    i = j
                end
            end
        elseif k == "there" and nx and BE[nx] then
            local form = BE[nx]
            if w(i + 2) == "not" then emit("no", "neg"); i = i + 1 end
            emit(form == "past" and "había" or "hay", "verb")
            lastVerb = nil
            i = i + 1
            clauseStart = false
        elseif k == "have" or k == "has" or k == "had" or k == "having" then
            if nx and SUBJ[nx] and clauseStart then subj = SUBJ[nx]; i = i + 1; nx = w(i + 1) end
            local person = subj or (k == "has" and 3) or 1
            local j = i + 1
            if w(j) == "not" then neg = true; j = j + 1 end
            local after = w(j)
            local av, af = nil, nil
            if after then av, af = verbOf(after) end
            if after == "to" then
                emitVerb((nextInf and "tener" or conj("tener", person, k == "had" and "pret" or nil)), nextInf and "inf" or "conj")
                nextInf = false
                emit("que", "conj")
                nextInf = true
                i = j
            elseif after == "got" or after == "gotten" then
                if w(j + 1) == "to" then
                    emitVerb(conj("tener", person), "conj"); emit("que", "conj"); nextInf = true; i = j + 1
                else
                    emitVerb(conj("tener", person), "conj"); i = j
                end
            elseif after == "been" then
                emitVerb(conj("haber", person), "conj")
                local av2, af2 = verbOf(w(j + 1) or "")
                if af2 == "ing" then emit("estado", "pp"); lastVerb = emit(gerund(av2.inf), "verb", { vk = "ger" }); i = j + 1
                else emit("estado", "pp"); i = j end
            elseif av and (af == "pp" or af == "pastpp") and not nounOf(after) and k ~= "having" then
                emitVerb(conj("haber", person, k == "had" and "imperf" or nil), "conj")
                lastVerb = emit(participle(av.inf), "verb", { vk = "pp" })
                -- haber + participle: pronoun goes before haber
                out[lastVerb].vk = "pp"
                local hab = lastVerb - 1
                lastVerb = hab
                out[hab].vk = "conj"
                i = j
            else
                if k == "having" then emitVerb(gerund("tener"), "ger")
                else emitConj("tener", k == "had" and "past" or (k == "has" and "s" or "base")) end
            end
        elseif k == "do" or k == "does" or k == "did" then
            local aux = false
            if nx == "not" then aux = true; neg = true; i = i + 1; nx = w(i + 1)
            elseif nx and SUBJ[nx] and nx ~= "it" and (w(i + 2) and (isVerbish(w(i + 2)) or w(i + 2) == "not")) then
                aux = true
                subj = SUBJ[nx]; subjPl = (subj == 4 or subj == 5)
                if nx == "you" and (w(i + 2) == "guys" or w(i + 2) == "all") then subj = 5; i = i + 1 end
                i = i + 1
                if w(i + 1) == "not" then neg = true; i = i + 1 end
            end
            if aux then
                if k == "did" then past = true end
                if k == "does" and not subj then subj = 3 end
            else
                emitConj("hacer", k == "did" and "past" or (k == "does" and "s" or "base"))
            end
        elseif MODAL[k] then
            if nx and INDEF[nx] and (clauseStart or (#out > 0 and out[#out].kind == "wh")) then
                emit(INDEF[nx], "subj")
                subj = (nx == "everyone" or nx == "everybody") and 5 or 3
                i = i + 1
            elseif nx and SUBJ[nx] and (clauseStart or (#out > 0 and out[#out].kind == "wh")) then
                subj = SUBJ[nx]; subjPl = (subj == 4 or subj == 5)
                if nx == "you" and (w(i + 2) == "guys" or w(i + 2) == "all") then subj = 5; i = i + 1 end
                i = i + 1
            end
            if w(i + 1) == "not" then neg = true; i = i + 1 end
            local person = subj or 1
            if k == "can" then emitVerb(conj("poder", person), "conj"); nextInf = true
            elseif k == "could" then emitVerb(conj("poder", person, "cond"), "conj"); nextInf = true
            elseif k == "will" or k == "shall" then emitVerb(conj("ir", person), "conj"); emit("a", "aux"); nextInf = true
            elseif k == "would" then
                if w(i + 1) == "like" or w(i + 1) == "love" then cond = true
                else cond = true end
                if neg then emit("no", "neg"); neg = false end
                dropSubject()
            elseif k == "should" then emitVerb(conj("deber", person, "cond"), "conj"); nextInf = true
            elseif k == "must" then emitVerb(conj("tener", person), "conj"); emit("que", "conj"); nextInf = true
            elseif k == "may" or k == "might" then emit("quizás", "adv"); maybe = true
            end
            clauseStart = false
        elseif k == "let" and (nx == "us" or nx == "me") then
            if nx == "us" then emit("vamos a", "verb"); nextInf = true
            else lastVerb = emit("déjame", "verb", { vk = "imp" }); nextInf = true end
            i = i + 1
            clauseStart = false
        elseif k == "to" then
            if nx and isVerbish(nx) and not (nounOf(nx) and not VERB[nx]) and not (w(i + 2) == nil and nounOf(nx)) then
                local pv = out[#out]
                if not (pv and pv.kind == "verb") and not (pv and pv.kind == "conj") then emit("para", "prep") end
                nextInf = true
            else
                emit("a", "prep")
            end
        elseif k == "that" and not (nx and (nounOf(nx) or ADJ[nx])) then
            if nx and (SUBJ[nx] or w(i + 1) == "the") and lastVerb then emit("que", "conj")
            else emit("eso", "pron") end
        elseif k == "how" and nx == "many" then
            local nn = nounOf(w(i + 2) or "")
            emit((nn and nn.g == "f") and "cuántas" or "cuántos", "wh", { wh = "how" })
            i = i + 1
        elseif INTERJ[k] and (clauseStart or i == n) and not (nx and (DET[nx] or POSS[nx])) and (k ~= "sure" or not nx) then
            emit(PHRASE1[k] or WORD[k], "word")
            clauseStart = true
        elseif WH[k] then
            local es = WORD[k]
            if k == "what" and nx and BE[nx] and (POSS[w(i + 2) or ""] or DET[w(i + 2) or ""]) then es = "cuál" end
            emit(es, "wh", { wh = k })
            clauseStart = true -- "where are you" - question order follows
        elseif (k == "so" or k == "too" or k == "very" or k == "really") and nx and ADJ[nx] and not nounOf(w(i + 2) or "") then
            emit(INTENS[k], "adv")
        elseif k == "each" and not (nx and nounOf(nx)) then
            emit("cada uno", "word")
        elseif k == "too" and not nx then
            emit("también", "adv")
        elseif k:find("'s$") then
            possessor = t.s:sub(1, -3)
            if not (nx and (nounOf(nx) or ADJ[nx])) then emit("el de " .. possessor, "noun"); possessor = nil end
        else
            handled = false
        end

        if not handled then
            -- noun phrase?
            local startsNP = DET[k] or POSS[k] or k == "all" or k == "both"
            local v, vform = verbOf(k)
            local nn = nounOf(k)
            local preferVerb = v and (subj or nextInf or cond or maybe or (clauseStart and not DET[nx or ""] == false))
            if v and nn then
                local prev = out[#out]
                if prev and (prev.kind == "prep" or prev.kind == "noun" and false) then preferVerb = false
                elseif (subj and lastVerb == nil) or nextInf or cond or maybe then preferVerb = true
                elseif clauseStart then preferVerb = (nx == nil) and false or (DET[nx] or POSS[nx] or OBJ[nx] or SUBJ[nx] or nx == "here" or nx == "there" or nx == "up" or nx == "down" or nx == "it" or (nx and nounOf(nx) and true)) and true or false
                else preferVerb = false end
                if vform ~= "base" and vform ~= "ing" and not nn then preferVerb = true end
            end
            if startsNP and not (k == "that" and nx and not (nounOf(nx) or ADJ[nx])) then
                local j = nounPhrase(i)
                if j then i = j - 1
                elseif POSS[k] then emit(POSS[k][1], "det")
                elseif k == "a" or k == "an" then emit("un", "det")
                elseif k == "the" then emit("el", "det")
                elseif k == "some" then emit("algunos", "word")
                elseif k == "all" then emit("todo", "adv")
                elseif WORD[k] then emit(WORD[k], "word")
                else emit(t.s, "x") end
            elseif v and (preferVerb or not nn) and not (ADJ[k] and lastVerb and out[lastVerb] and out[lastVerb].be) then
                if v.en == "like" or v.en == "love" then
                    if (subj or lastVerb == nil) and not (#out > 0 and out[#out].kind == "verb" and not out[#out].be) and (subj or cond) then
                        emitGustar(v.inf, vform)
                    elseif nextInf then
                        nextInf = false; emitVerb(v.inf, "inf")
                    else
                        emit("como", "prep")
                    end
                else
                    -- "verb + ing" after a verb like "start/keep/stop" -> infinitive
                    local pv = out[#out]
                    if vform == "ing" and lastVerb and out[lastVerb] and out[lastVerb].kind == "verb" then
                        nextInf = true
                    elseif vform == "base" and pv and pv.kind == "verb" and lastVerb == #out and not nextInf then
                        local A = { help = 1, come = 1, go = 1, teach = 1, start = 1, begin = 1, run = 1 }
                        if A[pv.en or ""] then emit("a", "prep") end
                        nextInf = true
                    end
                    curEn = v.en
                    emitConj(v.inf, vform)
                    curEn = nil
                    if lastVerb and out[lastVerb] then out[lastVerb].en = v.en end
                    local SAYV = { think = 1, know = 1, say = 1, believe = 1, hope = 1, guess = 1, mean = 1, tell = 1, see = 1, feel = 1 }
                    if SAYV[v.en] and nx and (DET[nx] or POSS[nx] or (SUBJ[nx] and nx ~= "it" and nx ~= "you") or nounOf(nx)) and w(i + 2) then
                        emit("que", "conj")
                        subj, subjIdx, subjG, subjPl = nil, nil, nil, nil
                    end
                end
            elseif nn or ADJ[k] then
                local j = nounPhrase(i)
                if j then i = j - 1
                elseif ADJ[k] then
                    local a = ADJ[k]
                    local pv = out[#out]
                    local pl = subjPl
                    emit(adjForm(a.es, subjG or "m", pl), "adj")
                else
                    emit(WORD[k] or t.s, "word")
                end
            elseif WORD[k] then
                local es = WORD[k]
                local kind = PREPS[k] and "prep" or "word"
                if k == "for" and nx and words[i + 1] and words[i + 1].num then es = "durante" end
                if (k == "on" or k == "in" or k == "at") then es = "en" end
                emit(es, kind)
                if k == "and" or k == "or" or k == "but" or k == "because" or k == "so" or k == "if" or k == "when" then
                    -- a new verb after "and" keeps the same subject; after "if/when/because" a new one may come
                    if k ~= "and" and k ~= "or" then subj = nil; subjIdx = nil end
                    clauseStart = (k == "and" or k == "or") and (out[lastVerb or 0] and out[lastVerb].vk == "imp") or false
                end
            else
                -- unknown word: keep it (names, zones, slang)
                emit(t.s, "x")
            end
        end
        i = i + 1
    end
end

-- join pieces, fix "de el" -> "del", "a el" -> "al"
local function assemble(out)
    local parts = {}
    for _, e in ipairs(out) do if e.s and e.s ~= "" then parts[#parts + 1] = e.s end end
    local s = concat(parts, " ")
    s = (" " .. s .. " "):gsub(" de el ", " del "):gsub(" a el ", " al "):gsub(" de el ", " del "):gsub(" a el ", " al ")
    return (s:gsub("^ ", ""):gsub(" $", ""))
end

-- extra phrases the player added in game (highest priority)
T.custom = {}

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
            local hit = T.custom[key] or (not MULTI[key] and PHRASE[key])
            if hit then return hit, len end
        end
    end
end

-- translate one message English -> Spanish
function T.ToSpanish(msg)
    if not msg or msg == "" then return msg end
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
    -- glue multi-word nouns/verbs ("auction house") into one word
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
                    -- "looking for" -> "look for" (only after a form of "be", or it's the chat phrase "looking for" = "busco")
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
                    if key and (MULTI[key] or MULTI[plainKey] or dyn) and not T.custom[key] then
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
    local pieces = {}   -- final text pieces
    local sentence = {} -- clauses of the current sentence: { words = {...}, punct = "," }
    local clause = {}
    local firstCap = nil

    local function flushClause(p)
        sentence[#sentence + 1] = { words = clause, punct = p }
        clause = {}
    end
    local function flushSentence(endp)
        if #clause > 0 or endp then flushClause(endp) end
        local texts = {}
        for ci, c in ipairs(sentence) do
            local words = c.words
            -- one-word clause that's a known interjection ("thanks", "ok", "wait")
            local out = {}
            if #words == 1 and words[1].t == "w" and (T.custom[words[1].k] or PHRASE1[words[1].k]) then
                out[1] = { s = T.custom[words[1].k] or PHRASE1[words[1].k] }
            else
                -- mark multi-word phrases
                local merged, z = {}, 1
                while z <= #words do
                    local hit, len = nil, nil
                    if words[z].t == "w" then hit, len = phraseAt(words, z) end
                    if not hit and words[z].t == "w" and T.custom[words[z].k] then hit, len = T.custom[words[z].k], 1 end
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
            end
            local s = assemble(out)
            texts[#texts + 1] = s .. (c.punct and c.punct ~= "" and c.punct or "")
        end
        if (endp == "?" or endp == "!") and #texts > 1 then
            texts[#texts] = (endp == "?" and "¿" or "¡") .. texts[#texts]
        end
        local s = concat(texts, " "):gsub("%s+", " "):gsub(" ([,;:%.!%?])", "%1")
        s = s:gsub("^%s+", ""):gsub("%s+$", "")
        if s ~= "" then
            if endp == "?" and not s:find("¿") then s = "¿" .. s
            elseif endp == "!" and not s:find("¡") then s = "¡" .. s end
            pieces[#pieces + 1] = s
        end
        sentence = {}
    end

    for idx, t in ipairs(ex) do
        if firstCap == nil and (t.t == "w") then firstCap = t.cap and t.k ~= "i" end
        if t.t == "p" then
            local p = t.s
            if p == "." or p == "!" or p == "?" then
                -- glue repeated marks ("??", "!!!")
                local nxt = ex[idx + 1]
                if #clause == 0 and #sentence == 0 and #pieces > 0 then
                    pieces[#pieces] = pieces[#pieces] .. p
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
    local res = concat(pieces, " "):gsub("\2", "")
    res = res:gsub(" ([%-%+/]) ", " %1 ")
    if firstCap and res ~= "" then
        local lead = res:match("^[¿¡]") and 2 or 0
        res = res:sub(1, lead) .. capFirst(res:sub(lead + 1))
    end
    return res
end

-- ------------------------------------------------------------------ Spanish -> English (rough gloss)
local REV, REVP = {}, {}   -- word -> english, multiword spanish phrase -> english
local REVKIND = {}         -- word -> "noun" | "adj" | "verb" | "inf" | "pron"
local MAXRP = 1
local function addRev(es, en, kind, force)
    es = lowerES(es)
    if es:find(" ") then
        if force or not REVP[es] then
            REVP[es] = en
            local n = select(2, es:gsub(" ", "")) + 1
            if n > MAXRP then MAXRP = n end
        end
        return
    end
    if force or not REV[es] then REV[es] = en; REVKIND[es] = kind end
    local plain = stripAccents(es)
    if plain ~= es and not REV[plain] then REV[plain] = en; REVKIND[plain] = kind end
end
T.addRev = addRev

local function engS(v)
    if v == "have" then return "has" elseif v == "be" then return "is" elseif v == "do" then return "does" elseif v == "go" then return "goes" end
    local first, rest = v:match("^(%S+)(.*)$")
    local s = first
    if s:find("[sxz]$") or s:find("[cs]h$") or s:find("o$") then s = s .. "es"
    elseif s:find("[^aeiou]y$") then s = s:sub(1, -2) .. "ies"
    else s = s .. "s" end
    return s .. rest
end
local function engPast(v, ve)
    if ve and ve.past then return ve.past end
    local first, rest = v:match("^(%S+)(.*)$")
    local s = first
    if s:find("e$") then s = s .. "d"
    elseif s:find("[^aeiou]y$") then s = s:sub(1, -2) .. "ied"
    else s = s .. "ed" end
    return s .. rest
end
local function engPP(v, ve)
    if ve and ve.pp then return ve.pp end
    return engPast(v, ve)
end
local DOUBLE = { run = 1, sit = 1, stop = 1, get = 1, put = 1, cut = 1, hit = 1, swim = 1, begin = 1, win = 1, shop = 1, drop = 1, plan = 1, chat = 1, grab = 1, rob = 1, shoot = nil }
local function engIng(v)
    local first, rest = v:match("^(%S+)(.*)$")
    local s = first
    if DOUBLE[s] then s = s .. s:sub(-1) .. "ing"
    elseif s:find("ie$") then s = s:sub(1, -3) .. "ying"
    elseif s:find("[^e]e$") then s = s:sub(1, -2) .. "ing"
    else s = s .. "ing" end
    return s .. rest
end

local PRON_EN = { "I", "you", "", "we", "they" }
local function buildReverse()
    -- hand-written Spanish chat first so it wins over generated forms
    for line in (D.rev or ""):gmatch("[^\n]+") do
        local es, en = line:match("^%s*(.-)%s*=%s*(.-)%s*$")
        if es and es ~= "" then
            local kind = "phrase"
            if not es:find(" ") and (en:find("^I ") or en:find("^you ") or en:find("^we ") or en:find("^they ") or en == "can"
                or en == "could" or en == "should" or en == "wants" or en == "could you" or en == "do you want") then kind = "verb" end
            addRev(es, en, kind, true)
        end
    end
    for line in D.phrases:gmatch("[^\n]+") do
        local en, es = line:match("^%s*(.-)%s*=%s*(.-)%s*$")
        if en and es and es ~= "" and not es:find("^%a+$") == false then addRev(es, en, "phrase") end
    end
    for en, es in pairs(WORD) do addRev(es, en, "word") end
    local nounsSorted = {}
    for en in pairs(NOUN) do nounsSorted[#nounsSorted + 1] = en end
    table.sort(nounsSorted)
    for _, en in ipairs(nounsSorted) do
        local e = NOUN[en]
        addRev(e.es, en, "noun")
        local enPl = en:find("s$") and en or (en:find("[^aeiou]y$") and en:sub(1, -2) .. "ies") or (en:find("[sxz]$") or en:find("[cs]h$")) and en .. "es" or en .. "s"
        for p, b in pairs(D.plurals) do if b == en then enPl = p end end
        addRev(e.pl or pluralES(e.es), enPl, "noun")
    end
    local adjsSorted = {}
    for en in pairs(ADJ) do adjsSorted[#adjsSorted + 1] = en end
    table.sort(adjsSorted)
    for _, en in ipairs(adjsSorted) do
        local a = ADJ[en]
        for _, g in ipairs({ "m", "f" }) do
            addRev(adjForm(a.es, g, false), en, a.pre and "preadj" or "adj")
            addRev(adjForm(a.es, g, true), en, a.pre and "preadj" or "adj")
        end
        local apo = adjForm(a.es, "m", false, true)
        addRev(apo, en, "preadj")
    end
    local verbsSorted = {}
    for en in pairs(VERB) do verbsSorted[#verbsSorted + 1] = en end
    table.sort(verbsSorted)
    for _, en in ipairs(verbsSorted) do
        local v = VERB[en]
        local inf = v.inf
        if not inf:find(" ") then
            addRev(inf, en, "inf")
            for p = 1, 5 do
                local pres = conj(inf, p)
                local enp = (p == 3) and engS(en) or (PRON_EN[p] .. " " .. en)
                if en == "be" then enp = ({ "I am", "you are", "is", "we are", "they are" })[p] end
                addRev(pres, enp, "verb")
                local pret = conj(inf, p, "pret")
                local enpast = engPast(en, v)
                if en == "be" then enpast = (p == 1 or p == 3) and "was" or "were" end
                addRev(pret, (p == 3) and enpast or (PRON_EN[p] .. " " .. enpast), "verb")
                local cnd = conj(inf, p, "cond")
                addRev(cnd, (p == 3) and ("would " .. en) or (PRON_EN[p] .. " would " .. en), "verb")
            end
            addRev(gerund(inf), engIng(en), "ger")
            addRev(participle(inf), engPP(en, v), "pp")
            addRev(imperative(inf), en, "verb")
        end
    end
    -- "estar" is "be" too
    for p = 1, 5 do
        addRev(conj("estar", p), ({ "I am", "you are", "is", "we are", "they are" })[p], "verb", true)
        addRev(conj("estar", p, "pret"), ({ "I was", "you were", "was", "we were", "they were" })[p], "verb", true)
        addRev(conj("estar", p, "imperf"), ({ "I was", "you were", "was", "we were", "they were" })[p], "verb", true)
        addRev(conj("ser", p, "imperf"), ({ "I was", "you were", "was", "we were", "they were" })[p], "verb", true)
        addRev(conj("haber", p), ({ "I have", "you have", "has", "we have", "they have" })[p], "verb", true)
    end
    addRev("estar", "be", "inf", true)
    addRev("ser", "be", "inf", true)
    addRev("hay", "there is", "verb", true)
    addRev("había", "there was", "verb", true)
    REVKIND["hay"] = "verb"
end
T.buildReverse = buildReverse

-- Spanish words that only appear in Spanish (used to spot Spanish chat)
local MARKERS = {}
for w in ([[que qué el la los las es está están estoy estás soy eres somos son pero por para con una uno unos unas muy hola gracias
alguien quiero quieres tengo tienes puedo puedes necesito necesitas vamos vale donde dónde como cómo cuando cuándo también
ahora aquí allí bueno buena buenas buenos nadie sí tú yo él ella nosotros ellos ustedes mi tu su mis tus sus del al hay
grupo busco vendo compro hermandad mazmorra misión jefe nivel tanque curas sanador oro plata cobre amigo amigos chicos
porque pq xq tmb tb también estaba eso esto esta este ese esa jaja jajaja jeje dale venga tío tio mucho mucha muchas muchos
nada algo todo todos todas cuánto cuanto cuesta favor perdón lo siento ayuda alguno ninguno ya luego mañana hoy noche día
espera sígueme invita invítame inv voy vas va van fui hice tiene tenemos tienen quien quién cual cuál cosa gente hablo
hablas español inglés sabes sé entiendo creo pues bien mal mejor peor entonces sin hasta desde sobre entre después antes
xd qe q k ke dnd bn tmb wey güey vato chido genial verdad claro oye mira]]):gmatch("%S+") do MARKERS[lowerES(w)] = true end
-- English words that also look Spanish don't count
local NOTMARK = { a = true, no = true, me = true, son = true, he = true, has = true, van = true, ya = false, red = true, mi = true, con = true, pie = true, sin = true, k = true, q = true, va = true, sus = true, tu = true, como = true, dale = true, mira = true, nada = true, este = true, ese = true, un = true, ha = true }

function T.LooksSpanish(msg)
    if not msg or msg == "" then return false end
    if not REV.gracias then buildReverse() end
    local esOnly = 0
    local clean = msg:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|H.-|h(.-)|h", ""):gsub("%[.-%]", "")
    local words, sp, en, accents = 0, 0, 0, 0
    if clean:find("[¿¡ñÑáéíóúÁÉÍÓÚ]") then accents = 1 end
    for word in clean:gmatch("[%a\128-\255]+") do
        local wl = lowerES(word)
        words = words + 1
        if MARKERS[wl] and not NOTMARK[wl] then sp = sp + 1 end
        local ew = wl:lower()
        local isEn = not wl:find("[\128-\255]") and (WORD[ew] or NOUN[ew] or VERB[ew] or ADJ[ew] or EXPAND[ew] or PHRASE1[ew] or SUBJ[ew] or DET[ew] or POSS[ew] or BE[ew] or MODAL[ew] or nounOf(ew) or verbOf(ew))
        if isEn then en = en + 1
        elseif REV[wl] or REV[stripAccents(wl)] then esOnly = esOnly + 1 end
    end
    if words == 0 then return false end
    if esOnly >= 2 and esOnly + sp > en then return true end
    local score = sp + accents * 2
    if score >= 2 and sp >= en * 0.6 then return true end
    if words <= 3 and score >= 1 and en == 0 then return true end
    return false
end

local OBJ_ES = { me = "me", te = "you", lo = "it", la = "her", le = "him", nos = "us", les = "them", los = "them", las = "them" }
local SUBJ_DROP = { yo = true, ["tú"] = true, tu = false, nosotros = true, ellos = true, ellas = true, ustedes = true }

function T.ToEnglish(msg)
    if not REV.gracias then buildReverse() end
    local items = {}
    -- keep links and bracketed names as they are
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
        elseif c:find("[%a\128-\255]") then
            s, e = msg:find("^[%a\128-\255]+", i)
            local word = msg:sub(s, e)
            if word == "¿" or word == "¡" or word:find("^\194[\161\191]") then
                local rest = word:gsub("^\194[\161\191]", "")
                if rest ~= "" then items[#items + 1] = { w = lowerES(rest), raw = rest } end
            else
                items[#items + 1] = { w = lowerES(word), raw = word }
            end
            i = e + 1
        elseif c:find("%d") then
            s, e = msg:find("^%d[%w%.,]*", i)
            items[#items + 1] = { keep = msg:sub(s, e) }
            i = e + 1
        elseif c:find("%s") then
            i = i + 1
        else
            items[#items + 1] = { p = c }
            i = i + 1
        end
    end
    -- phrases, then words
    local outw = {}
    local z = 1
    while z <= #items do
        local it = items[z]
        local done = false
        if it.w then
            for len = math.min(MAXRP, #items - z + 1), 2, -1 do
                local keys, ok = {}, true
                for q = z, z + len - 1 do
                    if not items[q].w then ok = false break end
                    keys[#keys + 1] = items[q].w
                end
                if ok then
                    local key = concat(keys, " ")
                    local hit = REVP[key] or REVP[stripAccents(key)]
                    if hit then outw[#outw + 1] = { s = hit, kind = "phrase" }; z = z + len; done = true; break end
                end
            end
            if not done then
                local w = it.w
                local hit = REV[w] or REV[stripAccents(w)]
                local kind = REVKIND[w] or REVKIND[stripAccents(w)]
                if SUBJ_DROP[w] and items[z + 1] and items[z + 1].w then
                    local k2 = REVKIND[items[z + 1].w] or REVKIND[stripAccents(items[z + 1].w)]
                    if k2 == "verb" then hit = "" end
                end
                if OBJ_ES[w] and items[z + 1] and items[z + 1].w then
                    local k2 = REVKIND[items[z + 1].w] or REVKIND[stripAccents(items[z + 1].w)]
                    if k2 == "verb" or k2 == "pp" then hit, kind = OBJ_ES[w], "obj" end
                end
                if hit == nil then
                    -- infinitive / command + pronoun: "ayudarme", "dámelo"
                    for _, cl in ipairs({ "melo", "telo", "selo", "me", "te", "lo", "la", "le", "nos", "los", "las", "les", "se" }) do
                        if #w > #cl + 2 and w:sub(-#cl) == cl then
                            local base = stripAccents(w:sub(1, -#cl - 1))
                            local b = REV[base]
                            if b then
                                local o = ({ me = "me", te = "you", lo = "it", la = "her", le = "him", nos = "us", los = "them", las = "them", les = "them", se = "", melo = "it to me", telo = "it to you", selo = "it" })[cl]
                                hit = b .. (o ~= "" and (" " .. o) or "")
                                kind = REVKIND[base]
                                break
                            end
                        end
                    end
                end
                if hit == nil then hit = it.raw end
                outw[#outw + 1] = { s = hit, kind = kind or "x" }
                z = z + 1
            end
        else
            outw[#outw + 1] = { s = it.keep or it.p, kind = it.p and "p" or "x" }
            z = z + 1
        end
    end
    -- small reorderings: noun + adjective -> adjective + noun; object pronoun after its verb;
    -- "want" + infinitive -> "want to"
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
    for q = 2, #outw - 1 do
        local a, b = outw[q - 1], outw[q]
        if (a.kind == "verb" or a.kind == "inf") and b.kind ~= "phrase" and (items and true) then
            if b.s == "to the" then b.s = "the" elseif b.s == "to" and outw[q + 1] and outw[q + 1].kind ~= "inf" then b.s = "" end
        end
    end
    for q = 2, #outw do
        local a, b = outw[q - 1], outw[q]
        if b.kind == "inf" and a.kind == "verb" and not a.s:find("can$") and not a.s:find("could$") and not a.s:find("should$") and not a.s:find("would") then
            b.s = "to " .. b.s
        end
    end
    local parts = {}
    for _, o in ipairs(outw) do
        if o.s and o.s ~= "" then
            if o.kind == "p" and #parts > 0 and o.s:find("[%.,!%?;:]") then parts[#parts] = parts[#parts] .. o.s
            else parts[#parts + 1] = o.s end
        end
    end
    local s = concat(parts, " ")
    s = s:gsub("%s+", " "):gsub("^%s+", ""):gsub("%s+$", "")
    s = s:gsub("[¿¡]", "")
    return s
end
