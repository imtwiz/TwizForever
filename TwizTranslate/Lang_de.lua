-- TwizTranslate: German grammar (conjugation, der/die/das with cases, adjective endings,
-- verb at the end after modals/perfect, "nicht"/"kein", "kannst du...?" questions)
local _, NS = ...
local U = NS.U
local split = U.split
local L = { code = "de", name = "Deutsch", short = "DE", english = "German" }
NS.LANGS = NS.LANGS or {}
NS.LANGS.de = L
L.pack = NS.PACKS.de
local IRR = L.pack.irregular
-- verbs that take "sein" in the perfect ("ich bin gegangen")
local SEIN = { gehen = 1, kommen = 1, fahren = 1, fliegen = 1, laufen = 1, sterben = 1, fallen = 1, bleiben = 1, sein = 1,
    werden = 1, reisen = 1, rennen = 1, schwimmen = 1, springen = 1, reiten = 1, ["an~kommen"] = 1, ["zurück~kommen"] = 1,
    passieren = 1, ["auf~stehen"] = 1, ["ein~steigen"] = 1, folgen = 1 }
local INSEP = { "be", "ver", "er", "zer", "ent", "emp", "ge", "miss", "über", "wider" }

local function splitInf(inf)
    local a, rest = inf:match("^(%S+)(.*)$")
    return a, rest or ""
end
local function parts(inf) -- "auf~machen" -> "auf", "machen"
    local pre, base = inf:match("^(.-)~(.+)$")
    return pre, base or inf
end
local function stemOf(base)
    if base:find("[le]rn$") or base:find("eln$") then return base:sub(1, -2) end
    if base:find("en$") then return base:sub(1, -3) end
    return base:sub(1, -2)
end
-- person: 1 ich, 2 du, 3 er, 4 wir, 5 sie, 6 ihr
local function present(base, p)
    local irr = IRR[base]
    if irr and irr.pres then return split(irr.pres, ",")[p] end
    local stem = stemOf(base)
    if p == 4 or p == 5 then return base end
    local e
    if stem:find("[dt]$") or (stem:find("[^lrh][mn]$") and not stem:find("mm$")) then
        e = ({ "e", "est", "et", nil, nil, "et" })[p]
    elseif stem:find("[sßxz]$") then
        e = ({ "e", "t", "t", nil, nil, "t" })[p]
    else
        e = ({ "e", "st", "t", nil, nil, "t" })[p]
    end
    if base:find("[le]rn$") and p == 1 then return stem .. "e" end
    return stem .. e
end
local function participle(infFull)
    local inf, rest = splitInf(infFull)
    local pre, base = parts(inf)
    local irr = IRR[base]
    local pp
    if irr and irr.pp then pp = irr.pp
    else
        local stem = stemOf(base)
        local t = stem:find("[dt]$") and "et" or "t"
        local nog = base:find("ieren$")
        for _, x in ipairs(INSEP) do if base:sub(1, #x) == x and #base > #x + 3 then nog = true end end
        pp = (nog and "" or "ge") .. stem .. t
    end
    return (pre or "") .. pp .. rest
end
L.pp = participle

local function conj(infFull, p, tense)
    local inf, rest = splitInf(infFull)
    p = p or 3
    local pre, base = parts(inf)
    local irr = IRR[base] or {}
    if tense == "pret" or tense == "perf" or tense == "imperf" then
        if irr.pret then return split(irr.pret, ",")[p] .. rest, pre end
        if tense == "imperf" and not irr.pret then -- "was ...ing" etc: simple past of regular verbs
            local stem = stemOf(base)
            local t = stem:find("[dt]$") and "ete" or "te"
            return stem .. t .. ({ "", "st", "", "n", "n", "t" })[p] .. rest, pre
        end
        local aux = SEIN[inf] and "sein" or "haben"
        return present(aux, p), participle(inf) .. rest
    elseif tense == "cond" then
        if irr.cond then return split(irr.cond, ",")[p], pre end
        return ({ "würde", "würdest", "würde", "würden", "würden", "würdet" })[p], (inf:gsub("~", "")) .. rest
    end
    return present(base, p) .. rest, pre
end
L.conj = conj
function L.imp(infFull, neg)
    local inf, rest = splitInf(infFull)
    local pre, base = parts(inf)
    local irr = IRR[base] or {}
    local s
    if irr.imp then s = irr.imp
    elseif irr.pres then
        s = split(irr.pres, ",")[2]:gsub("e?st$", ""):gsub("ä", "a"):gsub("äu", "au")
        if s:find("[dt]$") then s = s .. "e" end
    else s = stemOf(base) .. "e" end
    if pre then s = s .. " " .. pre end
    s = s .. rest
    if neg then return s, nil, "nicht" end
    return s
end
L.ger = nil

L.dropSubj = false
L.qInvert = true
L.infEnd = true
L.negEnd = true
L.zu = true
L.adjAllPre = true
L.subVerbEnd = true
L.quantAfterDet = true
L.quantNoDet = true
L.quantWord = "ganz"
L.joiner = " "
L.defaultG = "n"
L.subj = { "ich", "du", "er", "wir", "sie", "ihr" }
L.she, L.it = "sie", "es"
L.obj = { me = "mich", you = "dich", him = "ihn", her = "sie", it = "es", us = "uns", them = "sie" }
L.objDat = { me = "mir", you = "dir", him = "ihm", her = "ihr", it = "ihm", us = "uns", them = "ihnen" }
L.prepObj = L.objDat
L.objMode = "de"
L.datPreps = { with = 1, from = 1, of = 1, to = 1, at = 1, ["in"] = 1, on = 1, near = 1, behind = 1, after = 1, before = 1,
    since = 1, by = 1, under = 1, over = 1, between = 1 }
local ACC_PREP = { ["for"] = 1, without = 1, against = 1, through = 1, around = 1, ["until"] = 1 }
function L.prepObjFor(prepEn, k) return ACC_PREP[prepEn or ""] and L.obj[k] or L.objDat[k] end

local DEF = { nom = { m = "der", f = "die", n = "das", pl = "die" }, acc = { m = "den", f = "die", n = "das", pl = "die" },
    dat = { m = "dem", f = "der", n = "dem", pl = "den" } }
local INDEF_END = { nom = { m = "", f = "e", n = "", pl = "e" }, acc = { m = "en", f = "e", n = "", pl = "e" },
    dat = { m = "em", f = "er", n = "em", pl = "en" } }
local DIES = { nom = { m = "dieser", f = "diese", n = "dieses", pl = "diese" }, acc = { m = "diesen", f = "diese", n = "dieses", pl = "diese" },
    dat = { m = "diesem", f = "dieser", n = "diesem", pl = "diesen" } }
local function gk(g, pl) return pl and "pl" or (g == "f" and "f" or g == "m" and "m" or "n") end
function L.det(d, g, pl, case)
    case = case or "nom"
    local k = gk(g, pl)
    if d == "the" or d == "that" or d == "those" then return DEF[case][k] end
    if d == "this" or d == "these" then return DIES[case][k] end
    if d == "some" then return case == "dat" and "einigen" or "einige" end
    if pl then return "" end
    return "ein" .. INDEF_END[case][k]
end
local POSS = { my = "mein", your = "dein", his = "sein", her = "ihr", its = "sein", our = "unser", their = "ihr" }
function L.poss(p, g, pl, case)
    local stem = POSS[p]
    if not stem then return nil end
    local e = INDEF_END[case or "nom"][gk(g, pl)]
    if stem == "unser" and e ~= "" then return "unser" .. e end
    return stem .. e
end
local WEAK = { nom = { m = "e", f = "e", n = "e", pl = "en" }, acc = { m = "en", f = "e", n = "e", pl = "en" },
    dat = { m = "en", f = "en", n = "en", pl = "en" } }
local MIXED = { nom = { m = "er", f = "e", n = "es", pl = "en" }, acc = { m = "en", f = "e", n = "es", pl = "en" },
    dat = { m = "en", f = "en", n = "en", pl = "en" } }
local STRONG = { nom = { m = "er", f = "e", n = "es", pl = "e" }, acc = { m = "en", f = "e", n = "es", pl = "e" },
    dat = { m = "em", f = "er", n = "em", pl = "en" } }
local INVAR = { lila = 1, rosa = 1, super = 1, cool = 1, orange = 1, online = 1, offline = 1, afk = 1, ["gratis"] = 1, ["kostenlos"] = nil }
function L.adj(m, g, pl, apo, ctx)
    ctx = ctx or {}
    if ctx.quant then return pl and "alle" or "ganze" end
    if ctx.pred or INVAR[m] or m:find(" ") then return m end
    local tab = (ctx.det == "def") and WEAK or (ctx.det == "indef") and MIXED or STRONG
    local e = tab[ctx.case or "nom"][gk(g, pl)]
    local stem = m
    if m == "hoch" then stem = "hoh" end
    if m:find("el$") and not m:find("[aeiou]el$") and e ~= "" then stem = m:sub(1, -3) .. "l" end -- dunkel -> dunkle
    if stem:find("e$") and e:find("^e") then e = e:sub(2) end
    return stem .. e
end
function L.plural(x, e) return (e and e.pl) or (x:find("e$") and x .. "n" or x .. "e") end
function L.datPlural(s) if s:find("[ns]$") or s:find("a$") or s:find("o$") then return s end return s .. "n" end
function L.num(n) return n end
local function lowerFirst(s) return s:sub(1, 1):lower() .. s:sub(2) end
function L.compound(mod, head) return mod .. lowerFirst(head) end
function L.possessor(np, name) return (np ~= "" and np .. " von " or "der von ") .. name end
function L.negate(s) return nil, s, "nicht" end
function L.copula(person, tense) return (conj("sein", person, tense)) end
function L.beInf() return "sein" end
function L.prog(person, tense, inf) local s, t = conj(inf, person, tense == "imperf" and "imperf" or nil); return s .. (t and t ~= "" and (" " .. t) or "") end
function L.progInf(inf) return (inf:gsub("~", "")) end
function L.future(person, tense) return (conj(tense == "imperf" and "wollen" or "werden", person, tense)) end
function L.haveTo(person, tense) return (conj("müssen", person, tense)) end
function L.haveToInf() return "müssen" end
function L.modal(which, person)
    if which == "can" then return (conj("können", person)) end
    if which == "could" then return (conj("können", person, "cond")) end
    if which == "should" then return (conj("sollen", person, "cond")) end
    if which == "must" then return (conj("müssen", person)) end
end
function L.perf(inf, person, tense)
    local aux = SEIN[splitInf(inf)] and "sein" or "haben"
    if tense == "imperf" then return (conj(aux, person, "imperf")), participle(inf) end
    return present(aux, person), participle(inf)
end
function L.perfBeen(person) return present("sein", person), "gewesen" end
function L.perfProg(inf, person) local s, t = L.perf(inf, person); return s, nil, t end
function L.howMany() return "wie viele" end
function L.dir(x) return "im " .. x end
function L.pastTense() return "pret" end
function L.phraseKind(p) if p:find("en$") then return "inf" end end
L.predFixed = true
L.w = { que = "dass", para = "um", to = "zu", a_inf = "", there_is = "es gibt", there_was = "es gab", never = "nie",
    maybe = "vielleicht", that_pron = "das", each = "jeder", too_end = "auch", some = "einige", the = "der", a = "ein",
    all = "alles", like_prep = "wie", during = "während", which = "was", lets = "lass uns", letMe = "lass mich",
    with = "mit", thatOne = "der", ["not"] = "nicht", when_conj = "wenn" }
L.pred = { back = "zurück", home = "zu Hause", away = "weg", here = "hier", there = "da", afk = "afk", oom = "ohne Mana",
    online = "online", offline = "offline", inside = "drinnen", outside = "draußen", ok = "okay", okay = "okay", fine = "gut",
    alone = "allein", close = "in der Nähe", near = "in der Nähe", far = "weit weg", coming = "unterwegs" }
L.intens = { very = "sehr", really = "wirklich", so = "so", too = "zu", pretty = "ziemlich", quite = "ziemlich",
    super = "super", extremely = "extrem", kinda = "irgendwie" }
L.indef = { someone = "jemand", anyone = "jemand", somebody = "jemand", anybody = "jemand", everyone = "alle",
    everybody = "alle", nobody = "niemand", noone = "niemand" }

-- "ich habe nicht ein Schwert" -> "ich habe kein Schwert"
function L.postClause(out)
    local negAt
    for z, e in ipairs(out) do if e.kind == "negpost" then negAt = z end end
    if not negAt then return end
    for z, e in ipairs(out) do
        if e.kind == "noun" and e.s:find("^eine?[mnrs]? ") then
            e.s = "k" .. e.s
            table.remove(out, negAt)
            return
        end
    end
end
function L.post(s)
    s = s:gsub("zu (%a+)~(%a+)", "%1zu%2"):gsub("(%a+)~(%a+)", "%1%2"):gsub("~", "")
    s = s:gsub(" zu dem ", " zum "):gsub(" zu der ", " zur "):gsub(" in dem ", " im "):gsub(" an dem ", " am "):gsub(" von dem ", " vom ")
        :gsub(" bei dem ", " beim "):gsub(" in das ", " ins ")
    s = s:gsub("  +", " ")
    return s
end

L.markers = [[der die das den dem des und ist ich du er sie es wir ihr sind bin bist hast habe hat haben nicht kein keine
mit für auf aus bei nach von zu zum zur ein eine einen einem einer wer was wo wie warum wann ja nein danke bitte hallo
servus moin tschüss genau auch noch schon mal doch gut sehr hier dort jetzt heute morgen gruppe suche suchen brauche
brauchen heiler tank dungeon instanz quest bitte kann kannst können will willst muss musst gibt mein dein sein unser euer
ihre leute jemand niemand alle alles nichts etwas oder aber weil wenn dass gleich sofort kurz moment lol xd]]
L.notMarkers = { die = true, was = true, so = true, man = true, an = true, also = true, hat = true, war = true, bin = true, mit = false }
L.accents = { "ä", "ö", "ß", "Ä", "Ö", "Ü" }
L.advPerf = "after"
