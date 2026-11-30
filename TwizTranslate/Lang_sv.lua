-- TwizTranslate: Swedish grammar - en/ett, "the" as an ending (bilen, huset), den stora bilen,
-- adjective endings (stor/stort/stora), verb forms (kastar/kastade/kastat), "inte", "kan du...?" questions
local _, NS = ...
local U = NS.U
local split = U.split
local L = { code = "sv", name = "Svenska", short = "SV", english = "Swedish" }
NS.LANGS = NS.LANGS or {}
NS.LANGS.sv = L
L.pack = NS.PACKS.sv
local IRR = L.pack.irregular

local function splitInf(inf)
    local a, rest = inf:match("^(%S+)(.*)$")
    return a, rest or ""
end
local VOICELESS = { k = 1, p = 1, s = 1, t = 1, x = 1 }
-- verb parts: present, past, supine, command. "hjälpa:2" = second group (hjälper, hjälpte, hjälpt)
local function parts(infRaw)
    local inf, grp = infRaw:match("^(.-):(%d)$")
    inf = inf or infRaw
    local irr = IRR[inf]
    if irr then return inf, irr.pres, irr.past, irr.sup, irr.imp or inf end
    if grp == "2" then
        local stem = inf:sub(1, -2)
        local pres = stem:find("r$") and stem or (stem .. "er")
        local lastC = stem:sub(-1)
        local vl = VOICELESS[lastC]
        local past = stem .. (vl and "te" or (stem:find("d$") and "e" or "de"))
        local sup = stem:find("d$") and stem:sub(1, -2) .. "t" or stem .. "t"
        return inf, pres, past, sup, stem
    end
    if not inf:find("a$") then -- bo, tro, nå
        return inf, inf .. "r", inf .. "dde", inf .. "tt", inf
    end
    return inf, inf .. "r", inf .. "de", inf .. "t", inf
end
function L.conj(infFull, p, tense)
    local raw, rest = splitInf(infFull)
    local inf, pres, past, sup = parts(raw)
    if tense == "pret" or tense == "imperf" then return past .. rest end
    if tense == "perf" then return "har " .. sup .. rest end
    if tense == "cond" then return "skulle " .. inf .. rest end
    return pres .. rest
end
function L.inf(s) local raw, rest = splitInf(s); return (raw:gsub(":%d$", "")) .. rest end
function L.imp(infFull, neg)
    local raw, rest = splitInf(infFull)
    local _, _, _, _, imp = parts(raw)
    if neg then return imp .. rest, nil, "inte" end
    return imp .. rest
end
L.ger = nil
function L.pp(infFull) local raw, rest = splitInf(infFull); local _, _, _, sup = parts(raw); return sup .. rest end

-- ------------------------------------------------------------------ nouns: en/ett, the-ending, plurals
local function defSg(x, g)
    if x:find(" ") then local a, r = x:match("^(%S+)(.*)$"); return defSg(a, g) .. r end
    if g == "n" then
        if x:find("[aeiouyåäö]$") then return x .. "t" end
        if x:find("er$") then return x:sub(1, -3) .. "ret" end
        return x .. "et"
    end
    if x:find("[aeiouyåäö]$") then return x .. "n" end
    if x:find("[ae]l$") or x:find("er$") then return x .. "n" end
    return x .. "en"
end
local function indefPl(e)
    if e.pl then return e.pl end
    local x = e.x
    if e.g == "n" then return x:find("[aeiouyåäö]$") and x .. "n" or x end
    if x:find("a$") then return x:sub(1, -2) .. "or" end
    return x .. "ar"
end
local function defPl(e)
    local pl = indefPl(e)
    if pl:find("r$") then return pl .. "na" end
    if e.g == "n" and pl:find("n$") then return pl .. "a" end
    if pl == e.x then return pl .. "en" end
    return pl .. "na"
end
function L.plural(x, e) return indefPl(e or { x = x, g = "c" }) end
function L.nounForm(e, pl, case, num, det, hasAdj)
    local definite = (det == "the" or det == "this" or det == "that" or det == "these" or det == "those")
    if definite then return pl and defPl(e) or defSg(e.x, e.g) end
    return pl and indefPl(e) or e.x
end

-- ------------------------------------------------------------------ adjectives
local IRR_ADJ = { ["jävla"] = { "jävla", "jävla", "jävla", "jävla" }, ["liten"] = { "liten", "litet", "små", "lilla" }, ["gammal"] = { "gammal", "gammalt", "gamla", "gamla" },
    ["vacker"] = { "vacker", "vackert", "vackra", "vackra" }, ["bra"] = { "bra", "bra", "bra", "bra" },
    ["dålig"] = { "dålig", "dåligt", "dåliga", "dåliga" }, ["blå"] = { "blå", "blått", "blå", "blå" },
    ["ny"] = { "ny", "nytt", "nya", "nya" }, ["fri"] = { "fri", "fritt", "fria", "fria" }, ["redo"] = { "redo", "redo", "redo", "redo" },
    ["gratis"] = { "gratis", "gratis", "gratis", "gratis" }, ["rosa"] = { "rosa", "rosa", "rosa", "rosa" },
    ["lila"] = { "lila", "lila", "lila", "lila" }, ["orange"] = { "orange", "orange", "orange", "orange" },
    ["annan"] = { "annan", "annat", "andra", "andra" }, ["mycket"] = { "mycket", "mycket", "många", "mycket" },
    ["många"] = { "många", "många", "många", "många" }, ["all"] = { "all", "allt", "alla", "alla" },
    ["hel"] = { "hel", "helt", "hela", "hela" }, ["sista"] = { "sista", "sista", "sista", "sista" },
    ["första"] = { "första", "första", "första", "första" }, ["nästa"] = { "nästa", "nästa", "nästa", "nästa" },
    ["samma"] = { "samma", "samma", "samma", "samma" }, ["enda"] = { "enda", "enda", "enda", "enda" },
    ["grym"] = { "grym", "grymt", "grymma", "grymma" }, ["dum"] = { "dum", "dumt", "dumma", "dumma" },
    ["tom"] = { "tom", "tomt", "tomma", "tomma" }, ["snabb"] = { "snabb", "snabbt", "snabba", "snabba" },
    ["bästa"] = { "bästa", "bästa", "bästa", "bästa" }, ["sämsta"] = { "sämsta", "sämsta", "sämsta", "sämsta" } }
local function adjForms(m)
    if IRR_ADJ[m] then return IRR_ADJ[m] end
    local t
    local V = "[aeiouyåäö]"
    if m:find(V .. "t$") then t = m .. "t" -- vit -> vitt
    elseif m:find("t$") then t = m -- kort -> kort
    elseif m:find(V .. "d$") then t = m:sub(1, -2) .. "tt" -- röd -> rött
    elseif m:find("d$") then t = m:sub(1, -2) .. "t" -- hård -> hårt
    elseif m:find(V .. "$") then t = m .. "tt"
    else t = m .. "t" end
    local a
    if m:find("[ae]l$") and not m:find("[aeiouyåäö][ae]l$") then a = m:sub(1, -3) .. "la"
    elseif m:find("[ae]n$") and not m:find("[aeiouyåäö][ae]n$") and #m > 4 then a = m:sub(1, -3) .. "na"
    elseif m:find("er$") and #m > 4 then a = m:sub(1, -3) .. "ra"
    elseif m:find("a$") then a = m
    else a = m .. "a" end
    return { m, t, a, a }
end
function L.adj(m, g, pl, apo, ctx)
    ctx = ctx or {}
    if ctx.quant then return pl and "alla" or (g == "n" and "hela" or "hela") end
    if m:find(" ") then return m end
    local f = adjForms(m)
    if ctx.attr and (ctx.det == "def" or ctx.poss) then return f[4] end -- den stora bilen, min stora bil
    if pl then return f[3] end
    if g == "n" then return f[2] end
    return f[1]
end

-- ------------------------------------------------------------------ what the engine asks for
L.dropSubj = false
L.qInvert = true
L.subjAfterFirst = true
L.advPerf = "afterAux"
L.adjAllPre = true
L.joiner = " "
L.defaultG = "c"
L.subj = { "jag", "du", "han", "vi", "de", "ni" }
L.she, L.it = "hon", "det"
L.obj = { me = "mig", you = "dig", him = "honom", her = "henne", it = "det", us = "oss", them = "dem" }
L.prepObj = L.obj
L.objMode = "zh" -- right after the verb

local POSS = { my = { "min", "mitt", "mina" }, your = { "din", "ditt", "dina" }, our = { "vår", "vårt", "våra" } }
local POSS_FIXED = { his = "hans", her = "hennes", its = "dess", their = "deras" }
function L.poss(p, g, pl)
    if POSS_FIXED[p] then return POSS_FIXED[p] end
    local t = POSS[p]
    if not t then return nil end
    if pl then return t[3] end
    return g == "n" and t[2] or t[1]
end
function L.det(d, g, pl, case, head, hasAdj)
    local n = (g == "n")
    if d == "a" or d == "an" then if pl then return "" end; return n and "ett" or "en" end
    if d == "some" then return "några" end
    if d == "the" then
        if not hasAdj then return "" end -- bilen
        return pl and "de" or (n and "det" or "den") -- den stora bilen
    end
    if d == "this" or d == "these" then return pl and "de här" or (n and "det här" or "den här") end
    if d == "that" or d == "those" then return pl and "de där" or (n and "det där" or "den där") end
    return ""
end
function L.num(n) return n end
function L.compound(mod, head) return mod .. head end -- questföremål
function L.possessor(np, name) return name .. "s " .. np end
function L.negate(s)
    local a, rest = s:match("^(%S+)( .+)$")
    if a then return nil, a .. " inte" .. rest, nil end
    return nil, s, "inte"
end
function L.copula(person, tense) return (tense == "imperf" or tense == "pret") and "var" or "är" end
function L.beInf() return "vara" end
function L.prog(person, tense, inf) return L.conj(inf, person, tense) end
function L.progInf(inf) return L.inf(inf) end
function L.future() return "ska" end
function L.haveTo() return "måste" end
function L.haveToInf() return "måste" end
function L.modal(which)
    return ({ can = "kan", could = "kunde", should = "borde", must = "måste" })[which]
end
function L.perf(inf, person, tense)
    local raw, rest = splitInf(inf)
    local _, _, _, sup = parts(raw)
    return (tense == "imperf" and "hade " or "har ") .. sup .. rest
end
function L.perfBeen() return "har varit" end
function L.perfProg(inf, person) return L.perf(inf, person) end
function L.howMany() return "hur många" end
function L.dir(x) return "i " .. x end
function L.pastTense() return "pret" end
function L.phraseKind() return nil end
L.predFixed = true
L.w = { que = "att", para = "för att", to = "till", a_inf = "", there_is = "det finns", there_was = "det fanns", never = "aldrig",
    maybe = "kanske", that_pron = "det", each = "varje", too_end = "också", some = "några", the = "", a = "en",
    all = "allt", like_prep = "som", during = "i", which = "vilken", lets = "vi", letMe = "låt mig",
    with = "med", thatOne = "", ["not"] = "inte" }
L.pred = { back = "tillbaka", home = "hemma", away = "borta", here = "här", there = "där", afk = "afk", oom = "slut på mana",
    online = "online", offline = "offline", inside = "inne", outside = "ute", ok = "okej", okay = "okej", fine = "bra",
    alone = "ensam", close = "nära", near = "nära", far = "långt borta", coming = "på väg" }
L.intens = { very = "väldigt", really = "verkligen", so = "så", too = "för", pretty = "ganska", quite = "ganska",
    super = "super", extremely = "extremt", kinda = "lite" }
L.indef = { someone = "någon", anyone = "någon", somebody = "någon", anybody = "någon", everyone = "alla",
    everybody = "alla", nobody = "ingen", noone = "ingen" }
-- "jag har inte en mount" -> "jag har ingen mount"
function L.postClause(out)
    for z, e in ipairs(out) do
        if e.kind == "verb" and e.s:find(" inte$") and out[z + 1] and out[z + 1].kind == "noun" then
            local nx = out[z + 1]
            if nx.s:find("^en ") then e.s = e.s:gsub(" inte$", ""); nx.s = nx.s:gsub("^en ", "ingen ")
            elseif nx.s:find("^ett ") then e.s = e.s:gsub(" inte$", ""); nx.s = nx.s:gsub("^ett ", "inget ") end
        end
    end
end
function L.post(s) return (s:gsub("  +", " ")) end

L.markers = [[och är jag du det inte att en ett på med för har kan vill ska tack hej hejsan ja nej vad var hur varför någon
alla grupp grupper behöver söker letar instans uppdrag helare mig dig oss dem de han hon vi ses imorgon idag ikväll
här där nu sen också mycket bra okej fan jävla jävlar helvete skit käften hälsningar tjena tja mvh snälla hjälp hjälpa kom gå vänta så kanske bara ingen inga]]
L.notMarkers = { en = true, on = true, har = false, ja = false, det = false, kan = true, is = true, hej = false, bra = false, du = false, var = true, men = true, de = true, i = true, ha = true, sen = true, kom = true }
L.accents = { "å", "Å" }

-- reverse: "the" forms and plurals of nouns, past tense of verbs (for the English line under Swedish chat)
function L.revExtra(add)
    local t = L.t
    if not t then return end
    for en, e in pairs(t.NOUN) do
        if not e.x:find(" ") then
            pcall(function() add(defSg(e.x, e.g), "the " .. en, "noun") end)
            pcall(function() add(indefPl(e), en .. "s", "noun") end)
            pcall(function() add(defPl(e), "the " .. en .. "s", "noun") end)
        end
    end
    for en, v in pairs(t.VERB) do
        if not v.inf:find(" ") then
            pcall(function()
                local _, pres, past = parts(v.inf)
                -- Swedish verbs don't change by person, so the pronoun before them carries it
                add(past, en == "be" and "was" or (en .. "ed"), "verb", true)
                add(pres, en == "be" and "is" or en, "verb", true)
            end)
        end
    end
end
