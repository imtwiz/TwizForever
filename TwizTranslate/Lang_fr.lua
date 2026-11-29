-- TwizTranslate: French grammar (conjugation, le/la/les, ne...pas, j'/l' elision, du/au)
local _, NS = ...
local U = NS.U
local split = U.split
local L = { code = "fr", name = "Français", short = "FR", english = "French" }
NS.LANGS = NS.LANGS or {}
NS.LANGS.fr = L
L.pack = NS.PACKS.fr
local IRR = L.pack.irregular
-- verbs that take "être" in the past ("je suis allé")
local ETRE = { aller = 1, venir = 1, partir = 1, arriver = 1, entrer = 1, sortir = 1, mourir = 1, rester = 1, tomber = 1,
    ["naître"] = 1, retourner = 1, revenir = 1, devenir = 1, monter = 1, descendre = 1, rentrer = 1 }

local function splitInf(inf)
    local a, rest = inf:match("^(%S+)(.*)$")
    return a, rest or ""
end
local function class(inf)
    if inf:find("er$") then return "er" end
    if inf:find("ir$") then return "ir" end
    return "re"
end
local ENDS = {
    er = { "e", "es", "e", "ons", "ent", "ez" },
    ir = { "is", "is", "it", "issons", "issent", "issez" },
    re = { "s", "s", "", "ons", "ent", "ez" },
}
-- person: 1 je, 2 tu, 3 il, 4 nous, 5 ils, 6 vous
local function present(inf, p)
    local irr = IRR[inf]
    if irr and irr.pres then return split(irr.pres, ",")[p] end
    local c = class(inf)
    local stem = inf:sub(1, -3)
    local e = ENDS[c][p]
    if c == "er" and p == 4 then
        if stem:find("g$") then stem = stem .. "e" elseif stem:find("c$") then stem = stem:sub(1, -2) .. "ç" end
    end
    return stem .. e
end
local function pp(infFull)
    local inf, rest = splitInf(infFull)
    local irr = IRR[inf]
    if irr and irr.pp then return irr.pp .. rest end
    local c = class(inf)
    local stem = inf:sub(1, -3)
    return stem .. (c == "er" and "é" or c == "ir" and "i" or "u") .. rest
end
L.pp = pp
local function conj(infFull, p, tense)
    local inf, rest = splitInf(infFull)
    p = p or 3
    local irr = IRR[inf] or {}
    if tense == "pret" or tense == "perf" then
        local aux = ETRE[inf] and "être" or "avoir"
        return present(aux, p) .. " " .. pp(inf) .. rest
    elseif tense == "imperf" then
        local stem = irr.imperf or present(inf, 4):gsub("ons$", "")
        return stem .. ({ "ais", "ais", "ait", "ions", "aient", "iez" })[p] .. rest
    elseif tense == "cond" then
        local stem = irr.cond or (inf:find("re$") and inf:sub(1, -2) or inf)
        return stem .. ({ "ais", "ais", "ait", "ions", "aient", "iez" })[p] .. rest
    end
    return present(inf, p) .. rest
end
L.conj = conj
function L.imp(infFull, neg)
    local inf, rest = splitInf(infFull)
    local irr = IRR[inf] or {}
    local s = irr.imp or present(inf, 2)
    if not irr.imp and (class(inf) == "er" or irr.impER) then s = s:gsub("s$", "") end
    s = s .. rest
    if neg then return s, "ne", "pas" end
    return s
end
L.ger = nil -- French has no "-ing": "je cherche" for "I am looking"

local function plural(w)
    if w:find(" ") then local a, r = w:match("^(%S+)(.*)$"); return plural(a) .. r end
    if w:find("[sxz]$") then return w end
    if w:find("eau$") or w:find("au$") or w:find("eu$") then return w .. "x" end
    if w:find("al$") then return w:sub(1, -3) .. "aux" end
    return w .. "s"
end
function L.plural(w) return plural(w) end

local FEM = { beau = "belle", nouveau = "nouvelle", vieux = "vieille", blanc = "blanche", long = "longue", gros = "grosse",
    gentil = "gentille", fou = "folle", frais = "fraîche", bon = "bonne", gras = "grasse", bas = "basse", ["épais"] = "épaisse",
    faux = "fausse", doux = "douce", roux = "rousse", sec = "sèche", public = "publique", favori = "favorite" }
local INVAR = { super = 1, cool = 1, marron = 1, orange = 1, chic = 1, sympa = 1, ["élite"] = 1, bien = 1, gratuit = nil, ["prêt"] = nil }
local function fem(m)
    if FEM[m] then return FEM[m] end
    if INVAR[m] or m:find("e$") then return m end
    if m:find("eux$") then return m:sub(1, -2) .. "se" end
    if m:find("if$") then return m:sub(1, -2) .. "ve" end
    if m:find("er$") then return m:sub(1, -3) .. "ère" end
    if m:find("el$") or m:find("en$") or m:find("on$") or m:find("et$") then return m .. m:sub(-1) .. "e" end
    return m .. "e"
end
function L.adj(m, g, pl)
    if m == "tout" then return pl and (g == "f" and "toutes" or "tous") or (g == "f" and "toute" or "tout") end
    if m:find(" ") then return m end
    if INVAR[m] then return m end
    local w = (g == "f") and fem(m) or m
    if pl then
        if w == "beau" then return "beaux" elseif w == "nouveau" then return "nouveaux" end
        if w:find("[sx]$") then return w end
        if w:find("al$") and g ~= "f" then return w:sub(1, -3) .. "aux" end
        return w .. "s"
    end
    return w
end

L.dropSubj = false
L.joiner = " "
L.subj = { "je", "tu", "il", "nous", "ils", "vous" }
L.she, L.it = "elle", "\3ce"
L.obj = { me = "me", you = "te", him = "le", her = "la", it = "le", us = "nous", them = "les" }
L.objImp = { me = "moi", you = "toi", him = "le", her = "la", it = "le", us = "nous", them = "les" }
L.prepObj = { me = "moi", you = "toi", him = "lui", her = "elle", it = "ça", us = "nous", them = "eux" }
L.objMode = "fr"
L.whInvert = true

local POSS = { my = { "mon", "ma", "mes" }, your = { "ton", "ta", "tes" }, his = { "son", "sa", "ses" }, her = { "son", "sa", "ses" },
    its = { "son", "sa", "ses" }, our = { "notre", "notre", "nos" }, their = { "leur", "leur", "leurs" } }
function L.poss(p, g, pl)
    local t = POSS[p]
    if not t then return nil end
    if pl then return t[3] end
    return t[g == "f" and 2 or 1]
end
local DETS = { the = { "le", "la", "les" }, a = { "un", "une", "des" }, an = { "un", "une", "des" }, some = { "des", "des", "des" },
    this = { "ce", "cette", "ces" }, that = { "ce", "cette", "ces" }, these = { "ces", "ces", "ces" }, those = { "ces", "ces", "ces" } }
function L.det(d, g, pl)
    local t = DETS[d]
    if pl then return t[3] end
    return t[g == "f" and 2 or 1]
end
function L.num(n) return n end
function L.compound(mod, head) return head .. " de " .. mod end
function L.possessor(np, name) return (np ~= "" and np .. " de " or "celui de ") .. name end
function L.negate(s, tense, vk)
    if vk == "inf" then return "ne pas", s, nil end
    local a, rest = s:match("^(%S+)(.*)$")
    if not a then return "ne", s, "pas" end
    return "ne", a .. " pas" .. rest, nil
end
function L.copula(person, tense) return conj("être", person, tense) end
function L.beInf() return "être" end
function L.prog(person, tense, inf) return conj(inf, person, tense) end
function L.progInf(inf) return inf end
function L.future(person, tense) return conj("aller", person, tense) end
function L.haveTo(person, tense) return conj("devoir", person, tense) end
function L.haveToInf() return "devoir" end
function L.modal(which, person)
    if which == "can" then return conj("pouvoir", person) end
    if which == "could" then return conj("pouvoir", person, "cond") end
    if which == "should" then return conj("devoir", person, "cond") end
    if which == "must" then return conj("devoir", person) end
end
function L.perf(inf, person, tense)
    if tense == "imperf" then
        local aux = ETRE[splitInf(inf)] and "être" or "avoir"
        return conj(aux, person, "imperf") .. " " .. pp(inf)
    end
    return conj(inf, person, "pret")
end
function L.perfBeen(person) return conj("avoir", person) .. " été" end
function L.perfProg(inf, person) return conj(inf, person, "pret") end
function L.howMany() return "combien de" end
function L.dir(x) return "au " .. x end
function L.pastTense() return "pret" end
function L.phraseKind(p)
    if p:find("%-moi$") or p:find("%-le$") then return "imp" end
    if p:find("[ei]r$") or p:find("re$") then return "inf" end
end
L.predFixed = true
L.w = { que = "que", para = "pour", to = "à", a_inf = "à", there_is = "il y a", there_was = "il y avait", never = "jamais",
    maybe = "peut-être", that_pron = "ça", each = "chacun", too_end = "aussi", some = "quelques-uns", the = "le", a = "un",
    all = "tout", like_prep = "comme", during = "pendant", which = "quel", lets = "on va", letMe = "laisse-moi",
    with = "avec", thatOne = "celui", ["not"] = "pas" }
L.pred = { back = "de retour", home = "à la maison", away = "absent", here = "ici", there = "là", afk = "absent",
    oom = "sans mana", online = "en ligne", offline = "hors ligne", inside = "dedans", outside = "dehors", ok = "bien",
    okay = "bien", fine = "bien", alone = "seul", close = "près", near = "près", far = "loin", coming = "en route" }
L.intens = { very = "très", really = "vraiment", so = "si", too = "trop", pretty = "assez", quite = "assez",
    super = "super", extremely = "extrêmement", kinda = "un peu" }
L.indef = { someone = "quelqu'un", anyone = "quelqu'un", somebody = "quelqu'un", anybody = "quelqu'un",
    everyone = "tout le monde", everybody = "tout le monde", nobody = "personne", noone = "personne" }

-- clause touch-ups: "est cette quête difficile" -> "cette quête est difficile", quel/quelle, qu'est-ce que
function L.postClause(out)
    local f = 1
    while out[f] and out[f].s == "" do f = f + 1 end
    local a, b = out[f], out[f + 1]
    if a and b and a.kind == "verb" and a.be and b.kind == "noun" then out[f], out[f + 1] = b, a end
    for z = 1, #out - 1 do
        if out[z].s == "quel" then
            for y = z + 1, #out do if out[y].kind == "noun" then if out[y].g == "f" then out[z].s = "quelle" end break end end
        end
    end
    if a and a.kind == "wh" and a.s == "quoi" and b and b.kind == "subj" then a.s = "qu'est-ce que" end
end

local V = "([aeiouyhAEIOUYH\195])"
function L.post(s)
    s = " " .. s .. " "
    s = s:gsub("\3ce est ", "c'est "):gsub("\3ce était ", "c'était "):gsub("\3ce sera ", "ce sera "):gsub("\3ce ", "ça ")
    s = s:gsub(" ne ne ", " ne ")
    -- elision: je ai -> j'ai, le ami -> l'ami, ne est -> n'est, que il -> qu'il
    for _ = 1, 2 do
        s = s:gsub(" (j)e " .. V, " %1'%2"):gsub(" ([mtsnd])e " .. V, " %1'%2"):gsub(" (l)[ea] " .. V, " %1'%2")
            :gsub(" (qu)e " .. V, " %1'%2"):gsub(" (jusqu)e " .. V, " %1'%2")
    end
    s = s:gsub(" ce " .. V, " cet %1"):gsub(" ([mts])a " .. V, " %1on %2")
    s = s:gsub(" à le ", " au "):gsub(" à les ", " aux "):gsub(" de le ", " du "):gsub(" de les ", " des ")
    s = s:gsub(" de des ", " de "):gsub("'h", "'h")
    s = s:gsub(" si il", " s'il")
    -- "avoir besoin" + thing -> "besoin de"/"d'"
    s = s:gsub(" besoin (%S)", function(c) if c:find("[%.,!%?]") then return " besoin " .. c end return " besoin de " .. c end)
    s = s:gsub(" de ([aeiouyhAEIOUYH\195])", " d'%1"):gsub(" de le ", " du "):gsub(" de les ", " des "):gsub(" de des ", " de ")
    return (s:gsub("^ ", ""):gsub(" $", ""))
end

L.markers = [[le la les des du et est je tu il elle nous vous ils elles sont suis avec pour pas ne une mais qui que quoi où
comment pourquoi quand bonjour salut merci oui non très bien aussi ça c'est j'ai donc alors besoin groupe donjon quête
cherche cherchons veux voulez peux pouvez dois faut ici là maintenant encore déjà toujours jamais rien personne quelqu'un
mon ma mes ton ta tes son sa ses notre votre leur leurs ce cette ces au aux sur dans chez avoir être fait faire vais va
allez allons mdr ptdr stp svp désolé bravo gg bisous pote mec merci beaucoup bonne nuit soir matin aujourd'hui demain]]
L.notMarkers = { a = true, on = true, son = true, me = true, tu = true, la = true, sur = true, pour = true, une = false, est = false }
L.accents = { "è", "ê", "à", "ç", "ù", "â", "î", "ô", "û", "œ" }
L.clitics = { "-moi", "-toi", "-le", "-la", "-les", "-nous", "-lui" }
L.advPerf = "afterAux"
