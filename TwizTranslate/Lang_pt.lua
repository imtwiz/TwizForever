-- TwizTranslate: Portuguese (Brazilian) grammar - verb endings, você (+ he/she verb forms), o/a, gender,
-- plurals (-ão -> -ões), adjective after the noun, "me ajuda" pronoun order, do/da/no/na contractions
local _, NS = ...
local U = NS.U
local split, strip = U.split, U.strip
local L = { code = "pt", name = "Português", short = "PT", english = "Portuguese" }
NS.LANGS = NS.LANGS or {}
NS.LANGS.pt = L
L.pack = NS.PACKS.pt
local IRR = L.pack.irregular

local function plural(w)
    if w:find(" ") then local a, r = w:match("^(%S+)(.*)$"); return plural(a) .. r end
    if w:find("ão$") then return w:sub(1, -4) .. "ões" end
    if w:find("[aeiou]$") or w:find("\195[\161\169\179\170\180\162]$") then return w .. "s" end
    if w:find("m$") then return w:sub(1, -2) .. "ns" end
    if w:find("al$") or w:find("ol$") or w:find("ul$") then return w:sub(1, -2) .. "is" end
    if w:find("el$") then return w:sub(1, -3) .. "éis" end
    if w:find("il$") then return w:sub(1, -2) .. "s" end
    if w:find("[rzs]$") then
        local base, acc, last = w:match("^(.-)(\195[\160-\191])([s])$")
        if base then return base .. strip(acc) .. last .. "es" end
        return w .. "es"
    end
    return w .. "s"
end
function L.plural(w) return plural(w) end

local SPECIAL = {
    ["todo"] = { "todo", "toda", "todos", "todas" }, ["cada"] = { "cada", "cada", "cada", "cada" },
    ["mais"] = { "mais", "mais", "mais", "mais" }, ["menos"] = { "menos", "menos", "menos", "menos" },
    ["muitos"] = { "muito", "muita", "muitos", "muitas" }, ["poucos"] = { "pouco", "pouca", "poucos", "poucas" },
    ["bom"] = { "bom", "boa", "bons", "boas" }, ["mau"] = { "mau", "má", "maus", "más" },
    ["grátis"] = { "grátis", "grátis", "grátis", "grátis" }, ["perto"] = { "perto", "perto", "perto", "perto" },
    ["longe"] = { "longe", "longe", "longe", "longe" }, ["bem"] = { "bem", "bem", "bem", "bem" },
    ["algum"] = { "algum", "alguma", "alguns", "algumas" }, ["nenhum"] = { "nenhum", "nenhuma", "nenhuns", "nenhumas" },
    ["rosa"] = { "rosa", "rosa", "rosa", "rosa" }, ["massa"] = { "massa", "massa", "massa", "massa" },
    ["legal"] = { "legal", "legal", "legais", "legais" }, ["laranja"] = { "laranja", "laranja", "laranja", "laranja" },
}
function L.adj(m, g, pl)
    local sp = SPECIAL[m]
    if sp then return sp[(g == "f" and 2 or 1) + (pl and 2 or 0)] end
    if m:find(" ") then return m end
    local f = m
    if m:find("o$") then f = m:sub(1, -2) .. "a"
    elseif m:find("ês$") then f = m:sub(1, -4) .. "esa"
    elseif m:find("or$") then f = m .. "a" end
    local w = (g == "f") and f or m
    if pl then
        if m:find("ês$") and g ~= "f" then return m:sub(1, -4) .. "eses" end
        return plural(w)
    end
    return w
end

local REG = {
    ar = { pres = { "o", "a", "a", "amos", "am", "am" }, pret = { "ei", "ou", "ou", "amos", "aram", "aram" }, ger = "ando", pp = "ado",
        imperf = { "ava", "ava", "ava", "ávamos", "avam", "avam" } },
    er = { pres = { "o", "e", "e", "emos", "em", "em" }, pret = { "i", "eu", "eu", "emos", "eram", "eram" }, ger = "endo", pp = "ido",
        imperf = { "ia", "ia", "ia", "íamos", "iam", "iam" } },
    ir = { pres = { "o", "e", "e", "imos", "em", "em" }, pret = { "i", "iu", "iu", "imos", "iram", "iram" }, ger = "indo", pp = "ido",
        imperf = { "ia", "ia", "ia", "íamos", "iam", "iam" } },
}
local function class(inf)
    if inf == "pôr" then return "er" end
    local e = inf:sub(-2)
    return REG[e] and e or "ar"
end
local function splitInf(inf)
    local a, rest = inf:match("^(%S+)(.*)$")
    return a, rest or ""
end
-- person: 1 eu, 2 você (= ele forms), 3 ele, 4 nós, 5 eles, 6 vocês (= eles forms)
local function conj(infFull, p, tense)
    local inf, rest = splitInf(infFull)
    p = p or 3
    local irr = IRR[inf] or {}
    local c = class(inf)
    local stem = inf:sub(1, -3)
    local idx = (p == 2) and 3 or (p == 6) and 5 or p
    local out
    if tense == "pret" then
        if irr.pret then out = split(irr.pret, ",")[idx]
        else
            local s = stem
            if idx == 1 and c == "ar" then
                if s:find("c$") then s = s:sub(1, -2) .. "qu"
                elseif s:find("g$") then s = s .. "u"
                elseif s:find("ç$") then s = s:sub(1, -3) .. "c" end
            end
            out = s .. REG[c].pret[idx]
        end
    elseif tense == "imperf" then
        if irr.imperf then out = split(irr.imperf, ",")[idx] else out = stem .. REG[c].imperf[idx] end
    elseif tense == "cond" then
        out = (irr.cond or inf) .. ({ "ia", "ia", "ia", "íamos", "iam", "iam" })[idx]
    else
        if irr.pres then out = split(irr.pres, ",")[idx]
        elseif idx == 1 and irr.eu then out = irr.eu
        else out = stem .. REG[c].pres[idx] end
    end
    return out .. rest
end
L.conj = conj
-- Brazilian commands use the "você/ele" form: ajuda, espera, vem, vai; "não puxa"
function L.imp(inf, neg)
    local irr = IRR[splitInf(inf)] or {}
    local s = irr.imp or conj(inf, 3)
    if neg then return s, "não", nil end
    return s
end
function L.ger(infFull)
    local inf, rest = splitInf(infFull)
    if inf == "pôr" then return "pondo" .. rest end
    return inf:sub(1, -3) .. REG[class(inf)].ger .. rest
end
function L.pp(infFull)
    local inf, rest = splitInf(infFull)
    local irr = IRR[inf] or {}
    return (irr.pp or (inf:sub(1, -3) .. REG[class(inf)].pp)) .. rest
end

L.dropSubj = false
L.joiner = " "
L.subj = { "eu", "você", "ele", "nós", "eles", "vocês" }
L.she, L.it, L.theyF = "ela", "isso", "elas"
-- me/te/nos go before the verb (você pode me ajudar, me ajuda); it/him/her/them after (mata ele)
L.obj = { me = "me", you = "te", us = "nos", him = "ele", her = "ela", it = "isso", them = "eles" }
L.objAfter = { him = true, her = true, it = true, them = true }
L.prepObj = { me = "mim", you = "você", him = "ele", her = "ela", it = "isso", us = "nós", them = "eles" }
L.objMode = "pt"
L.whInvert = true

local POSS = { my = { "meu", "minha", "meus", "minhas" }, your = { "seu", "sua", "seus", "suas" },
    his = { "seu", "sua", "seus", "suas" }, her = { "seu", "sua", "seus", "suas" }, its = { "seu", "sua", "seus", "suas" },
    our = { "nosso", "nossa", "nossos", "nossas" }, their = { "seu", "sua", "seus", "suas" } }
function L.poss(p, g, pl)
    local t = POSS[p]
    if not t then return nil end
    return t[(g == "f" and 2 or 1) + (pl and 2 or 0)]
end
local DETS = { the = { "o", "a", "os", "as" }, a = { "um", "uma", "uns", "umas" }, an = { "um", "uma", "uns", "umas" },
    some = { "uns", "umas", "uns", "umas" }, this = { "esse", "essa", "esses", "essas" }, that = { "aquele", "aquela", "aqueles", "aquelas" },
    these = { "esses", "essas", "esses", "essas" }, those = { "aqueles", "aquelas", "aqueles", "aquelas" } }
function L.det(d, g, pl) return DETS[d][(g == "f" and 2 or 1) + (pl and 2 or 0)] end
function L.num(n) return n end
function L.compound(mod, head) return head .. " de " .. mod end
function L.possessor(np, name) return (np ~= "" and np .. " de " or "o de ") .. name end
function L.negate(s) return "não", s, nil end
function L.copula(person, tense, estar) return conj(estar and "estar" or "ser", person, tense) end
function L.beInf(estar) return estar and "estar" or "ser" end
function L.prog(person, tense, inf) return conj("estar", person, tense), L.ger(inf) end
function L.progInf(inf) return "estar", L.ger(inf) end
function L.future(person, tense) return conj("ir", person, tense) end
function L.haveTo(person, tense) return conj("ter", person, tense) .. " que" end
function L.haveToInf() return "ter que" end
function L.modal(which, person)
    if which == "can" then return conj("poder", person) end
    if which == "could" then return conj("poder", person, "cond") end
    if which == "should" then return conj("dever", person, "cond") end
    if which == "must" then return conj("ter", person) .. " que" end
end
-- Brazilian Portuguese says "I killed" for "I have killed"
function L.perf(inf, person, tense) return conj(inf, person, tense == "imperf" and "imperf" or "pret") end
function L.perfBeen(person) return conj("estar", person, "pret") end
function L.perfProg(inf, person) return conj("estar", person, "pret"), L.ger(inf) end
function L.howMany(g) return g == "f" and "quantas" or "quantos" end
function L.dir(x) return "ao " .. x end
function L.pastTense() return "pret" end
function L.phraseKind(p)
    if p:find("^me %S+$") then return "imp" end
    if p:find("[aei]r$") then return "inf" end
end
-- "é essa missão difícil?" -> "essa missão é difícil?"
function L.postClause(out)
    local f = 1
    while out[f] and out[f].s == "" do f = f + 1 end
    local a, b = out[f], out[f + 1]
    if a and b and a.kind == "verb" and a.be and b.kind == "noun" then out[f], out[f + 1] = b, a end
end
L.predFixed = true
L.w = { que = "que", para = "para", to = "para", a_inf = "a", there_is = "tem", there_was = "tinha", never = "nunca",
    maybe = "talvez", that_pron = "isso", each = "cada um", too_end = "também", some = "alguns", the = "o", a = "um",
    all = "tudo", like_prep = "como", during = "durante", which = "qual", lets = "vamos", letMe = "me deixa",
    with = "com", with_me = "comigo", with_you = "com você", at = "em", thatOne = "o", ["not"] = "não" }
L.pred = { back = "de volta", home = "em casa", away = "fora", here = "aqui", there = "lá", afk = "afk",
    oom = "sem mana", online = "online", offline = "offline", inside = "dentro", outside = "fora", ok = "bem",
    okay = "bem", fine = "bem", alone = "sozinho", close = "perto", near = "perto", far = "longe", coming = "a caminho" }
L.intens = { very = "muito", really = "muito", so = "tão", too = "demais", pretty = "bem", quite = "bem",
    super = "super", extremely = "muito", kinda = "meio" }
L.intens.too = "muito"
L.indef = { someone = "alguém", anyone = "alguém", somebody = "alguém", anybody = "alguém", everyone = "todo mundo",
    everybody = "todo mundo", nobody = "ninguém", noone = "ninguém" }

function L.post(s)
    s = " " .. s .. " "
    s = s:gsub(" de o ", " do "):gsub(" de a ", " da "):gsub(" de os ", " dos "):gsub(" de as ", " das ")
        :gsub(" em o ", " no "):gsub(" em a ", " na "):gsub(" em os ", " nos "):gsub(" em as ", " nas ")
        :gsub(" a o ", " ao "):gsub(" a a ", " à "):gsub(" a os ", " aos "):gsub(" a as ", " às ")
        :gsub(" por o ", " pelo "):gsub(" por a ", " pela ")
        :gsub(" de esse ", " desse "):gsub(" de essa ", " dessa "):gsub(" em esse ", " nesse "):gsub(" em essa ", " nessa ")
        :gsub(" de aquele ", " daquele "):gsub(" de aquela ", " daquela ")
    -- "precisar" + thing -> "precisar de"
    s = s:gsub(" (precis%a+) (%S)", function(v, c)
        if c:find("[%.,!%?]") then return " " .. v .. " " .. c end
        return " " .. v .. " de " .. c
    end)
    s = s:gsub(" de ([%a\195]+[aei]r) ", " %1 ") -- "preciso de ir" -> "preciso ir"
    s = s:gsub(" de o ", " do "):gsub(" de a ", " da "):gsub(" de os ", " dos "):gsub(" de as ", " das ")
    s = s:gsub(" (gost%a+) (%S)", function(v, c)
        if c:find("[%.,!%?]") or c == "de" then return " " .. v .. " " .. c end
        return " " .. v .. " de " .. c
    end)
    s = s:gsub(" de o ", " do "):gsub(" de a ", " da "):gsub(" de os ", " dos "):gsub(" de as ", " das ")
        :gsub(" de esse ", " desse "):gsub(" de essa ", " dessa "):gsub(" de isso ", " disso ")
        :gsub(" de aqui ", " daqui "):gsub(" de ali ", " dali ")
        :gsub(" de (s?u?a?s?) ", function(p) return " de " .. p .. " " end)
    for _, pz in ipairs({ { "seu", "do" }, { "sua", "da" }, { "seus", "dos" }, { "suas", "das" }, { "meu", "do" }, { "minha", "da" },
        { "meus", "dos" }, { "minhas", "das" }, { "nosso", "do" }, { "nossa", "da" } }) do
        s = s:gsub(" de " .. pz[1] .. " ", " " .. pz[2] .. " " .. pz[1] .. " ")
    end
    return (s:gsub("^ ", ""):gsub(" $", ""))
end

L.markers = [[não nao você voce vc vcs obrigado obrigada brigado valeu eu ele ela nós eles elas está estou tá to tô é são com uma um
mas para pra pro por pelo pela muito muita também tambem aqui ali agora já ainda sim oi olá ola tudo bem beleza blz kkk kkkk kkkkk
rs alguém alguem preciso quero pode posso vamos vou vai grupo masmorra chefe missão nível tanque cura obg vlw flw tmj mano cara
fazer tem têm tenho meu minha seu sua nosso nossa dele dela isso isto esse essa aquele sou foi fui era vai ser então entao
porque pq quando onde como quem qual quanto quantos hoje amanhã ontem noite dia bom boa boas obrigadão ajuda me ajuda]]
L.notMarkers = { a = true, me = true, eu = false, sim = true, mas = false, com = true, um = true, nos = true, no = true,
    pra = false, to = true, pro = true, rs = false, cara = false, tem = true, ola = false, como = true, era = true, foi = false }
L.accents = { "ã", "õ", "ê", "ô", "ç", "à" }
L.clitics = { "-me", "-te", "-lo", "-la" }
