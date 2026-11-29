-- TwizTranslate: Spanish grammar (verb endings, gender, word order rules the engine asks for)
local _, NS = ...
local U = NS.U
local split, strip = U.split, U.strip
local L = { code = "es", name = "Español", short = "ES", english = "Spanish" }
NS.LANGS = NS.LANGS or {}
NS.LANGS.es = L
L.pack = NS.PACKS.es
local IRR = L.pack.irregular

local ACUTE = { a = "á", e = "é", i = "í", o = "ó", u = "ú" }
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
L.stressAccent = stressAccent

local function plural(w)
    if w:find(" ") then
        local a, rest = w:match("^(%S+)(.*)$")
        return plural(a) .. rest
    end
    if w:find("[aeiou]$") or w:find("\195[\161\169\179]$") then return w .. "s" end
    if w:find("z$") then return w:sub(1, -2) .. "ces" end
    local base, acc, last = w:match("^(.-)(\195[\160-\191])([ns])$")
    if base then return base .. strip(acc) .. last .. "es" end
    return w .. "es"
end
L.plural = plural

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
-- adjective in the right gender and number; apo = right before a masculine singular noun
function L.adj(m, g, pl, apo)
    local sp = SPECIAL_ADJ[m]
    if sp then
        if apo and not pl and g ~= "f" and sp[5] then return sp[5] end
        return sp[(g == "f" and 2 or 1) + (pl and 2 or 0)]
    end
    local f = m
    if m:find("o$") then f = m:sub(1, -2) .. "a"
    elseif NATIONAL[m] then f = strip(m) .. "a" end
    local w = (g == "f") and f or m
    if pl then
        if w:find(" ") then return w end
        if NATIONAL[m] and g ~= "f" then return strip(m) .. "es" end
        return plural(w)
    end
    return w
end

local REG_END = {
    ar = { pres = { "o", "as", "a", "amos", "an" }, pret = { "é", "aste", "ó", "amos", "aron" }, ger = "ando", pp = "ado", subj = "es" },
    er = { pres = { "o", "es", "e", "emos", "en" }, pret = { "í", "iste", "ió", "imos", "ieron" }, ger = "iendo", pp = "ido", subj = "as" },
    ir = { pres = { "o", "es", "e", "imos", "en" }, pret = { "í", "iste", "ió", "imos", "ieron" }, ger = "iendo", pp = "ido", subj = "as" },
}
local function verbClass(inf)
    local e = inf:sub(-2)
    if inf:find("ír$") then return "ir" end
    if REG_END[e] then return e end
    return "ar"
end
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
local function splitInf(inf)
    local a, rest = inf:match("^(%S+)(.*)$")
    return a, rest or ""
end

-- person: 1 yo, 2 tú, 3 él, 4 nosotros, 5 ellos, 6 ustedes (= ellos forms)
local function conj(infFull, person, tense)
    local inf, rest = splitInf(infFull)
    person = person or 3
    if person == 6 then person = 5 end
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
L.conj = conj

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
-- returns the command plus words before/after it ("no tires")
function L.imp(inf, neg)
    if neg then return imperative(inf, true), "no", nil end
    return imperative(inf, false)
end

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
L.ger = gerund

local function participle(infFull)
    local inf, rest = splitInf(infFull)
    local irr = IRR[inf] or {}
    if irr.pp then return irr.pp .. rest end
    local cls = verbClass(inf)
    return inf:sub(1, -3) .. REG_END[cls].pp .. rest
end
L.pp = participle

-- ------------------------------------------------------------------ what the engine asks for
L.dropSubj = true
L.invQ = true
L.joiner = " "
L.subj = { "yo", "tú", "él", "nosotros", "ellos", "ustedes" }
L.she, L.it, L.theyF = "ella", "", "ellas"
L.obj = { me = "me", you = "te", him = "lo", her = "la", it = "lo", us = "nos", them = "los" }
L.prepObj = { me = "mí", you = "ti", him = "él", her = "ella", it = "eso", us = "nosotros", them = "ellos" }
L.objMode = "es"
L.personalA = true
L.gustar = { "me", "te", "le", "nos", "les", "les" }
L.whInvert = true
-- a phrase that ends in an infinitive ("puedes hacer") or a command with a pronoun ("ayúdame")
function L.phraseKind(p)
    if p:find("[aeií]r$") then return "inf" end
    if p:find("me$") or p:find("lo$") then return "imp" end
end
function L.haveToInf() return "tener que" end
function L.phraseModal(p)
    return p:find("puedo$") or p:find("puedes$") or p:find("quiero$") or p:find("quieres$") or p:find("necesito$")
end

local POSS = { my = { "mi", "mis" }, your = { "tu", "tus" }, his = { "su", "sus" }, her = { "su", "sus" },
    its = { "su", "sus" }, their = { "su", "sus" }, our = { "nuestro", "nuestros", "nuestra", "nuestras" } }
function L.poss(p, g, pl)
    local t = POSS[p]
    if not t then return nil end
    if #t == 4 then return t[(pl and 2 or 1) + (g == "f" and 2 or 0)] end
    return t[pl and 2 or 1]
end
local DETS = { the = { "el", "la", "los", "las" }, a = { "un", "una" }, an = { "un", "una" }, some = { "unos", "unas" },
    this = { "este", "esta" }, that = { "ese", "esa" }, these = { "estos", "estas" }, those = { "esos", "esas" } }
function L.det(d, g, pl)
    local t = DETS[d]
    if d == "the" then return t[(g == "f" and 2 or 1) + (pl and 2 or 0)] end
    return t[g == "f" and 2 or 1]
end
function L.num(n) return n end
function L.compound(mod, head) return head .. " de " .. mod end
function L.possessor(np, name) return np .. " de " .. name end
function L.negate(s) return "no", s, nil end
function L.copula(person, tense, estar) return conj(estar and "estar" or "ser", person, tense) end
function L.beInf(estar) return estar and "estar" or "ser" end
function L.prog(person, tense, inf) return conj("estar", person, tense), gerund(inf) end
function L.progInf(inf) return "estar", gerund(inf) end
function L.future(person, tense) return conj("ir", person, tense) .. " a" end
function L.haveTo(person, tense) return conj("tener", person, tense) .. " que" end
function L.modal(which, person)
    if which == "can" then return conj("poder", person) end
    if which == "could" then return conj("poder", person, "cond") end
    if which == "should" then return conj("deber", person, "cond") end
    if which == "must" then return conj("tener", person) .. " que" end
end
function L.perf(inf, person, tense) return conj("haber", person, tense == "imperf" and "imperf" or nil) .. " " .. participle(inf) end
function L.perfBeen(person) return conj("haber", person) .. " estado" end
function L.perfProg(inf, person) return conj("haber", person) .. " estado", gerund(inf) end
function L.howMany(g) return g == "f" and "cuántas" or "cuántos" end
function L.dir(x) return "al " .. x end
function L.pastTense() return "pret" end

L.w = { que = "que", para = "para", to = "a", a_inf = "a", there_is = "hay", there_was = "había", never = "nunca",
    maybe = "quizás", that_pron = "eso", each = "cada uno", too_end = "también", some = "algunos", the = "el", a = "un",
    all = "todo", like_prep = "como", during = "durante", which = "cuál", lets = "vamos a", letMe = "déjame",
    with = "con", with_me = "conmigo", with_you = "contigo", at = "en", thatOne = "el" }
L.pred = { back = "de vuelta", home = "en casa", away = "fuera", here = "aquí", there = "allí", afk = "ausente",
    oom = "sin maná", online = "conectado", offline = "desconectado", inside = "dentro", outside = "fuera", ok = "bien",
    okay = "bien", fine = "bien", alone = "solo", close = "cerca", near = "cerca", far = "lejos", coming = "de camino" }
L.intens = { very = "muy", really = "muy", so = "tan", too = "demasiado", pretty = "bastante", quite = "bastante",
    super = "súper", extremely = "muy", kinda = "algo" }
L.indef = { someone = "alguien", anyone = "alguien", somebody = "alguien", anybody = "alguien", everyone = "todos",
    everybody = "todos", nobody = "nadie", noone = "nadie" }

function L.post(s)
    s = (" " .. s .. " "):gsub(" de el ", " del "):gsub(" a el ", " al "):gsub(" de el ", " del "):gsub(" a el ", " al ")
    return (s:gsub("^ ", ""):gsub(" $", ""))
end

-- Spanish words only Spanish uses (to spot Spanish chat)
L.markers = [[que qué el la los las es está están estoy estás soy eres somos son pero por para con una uno unos unas muy hola gracias
alguien quiero quieres tengo tienes puedo puedes necesito necesitas vamos vale donde dónde como cómo cuando cuándo también
ahora aquí allí bueno buena buenas buenos nadie sí tú yo él ella nosotros ellos ustedes mi tu su mis tus sus del al hay
grupo busco vendo compro hermandad mazmorra misión jefe nivel tanque curas sanador oro plata cobre amigo amigos chicos
porque pq xq tmb tb también estaba eso esto esta este ese esa jaja jajaja jeje dale venga tío tio mucho mucha muchas muchos
nada algo todo todos todas cuánto cuanto cuesta favor perdón lo siento ayuda alguno ninguno ya luego mañana hoy noche día
espera sígueme invita invítame inv voy vas va van fui hice tiene tenemos tienen quien quién cual cuál cosa gente hablo
hablas español inglés sabes sé entiendo creo pues bien mal mejor peor entonces sin hasta desde sobre entre después antes
xd qe q k ke dnd bn tmb wey güey vato chido genial verdad claro oye mira]]
L.notMarkers = { a = true, no = true, me = true, son = true, he = true, has = true, van = true, red = true, mi = true, con = true,
    pie = true, sin = true, k = true, q = true, va = true, sus = true, tu = true, como = true, dale = true, mira = true,
    nada = true, este = true, ese = true, un = true, ha = true }
L.accents = { "ñ", "¿", "¡", "á", "í", "ó", "ú" }
L.clitics = { "melo", "telo", "selo", "me", "te", "lo", "la", "le", "nos", "los", "las", "les", "se" }
