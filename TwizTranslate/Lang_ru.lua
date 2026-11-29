-- TwizTranslate: Russian grammar - noun cases (меч / меча / мечу / мечом / мече), adjective endings,
-- verb endings, past by -л/-ли, "у меня есть" / "мне нужно" / "мне нравится", no word for "is",
-- perfective verbs for done/will-do actions (убил, помоги) and imperfective for ongoing (убиваю, буду убивать).
local _, NS = ...
local U = NS.U
local split = U.split
local L = { code = "ru", name = "Русский", short = "RU", english = "Russian" }
NS.LANGS = NS.LANGS or {}
NS.LANGS.ru = L
L.pack = NS.PACKS.ru
local IRR = L.pack.irregular

-- UTF-8 helpers: Russian letters are 2 bytes
local function last(w) return w:sub(-2) end
local function cut(w, n) return w:sub(1, -(2 * (n or 1)) - 1) end -- drop n Cyrillic letters
local function endsAny(w, list) for _, e in ipairs(list) do if w:sub(-#e) == e then return true end end return false end
local VELAR_SIB = { "г", "к", "х", "ж", "ш", "ч", "щ" }
local SIB = { "ж", "ш", "ч", "щ", "ц" }
local VOWELS = { "а", "е", "ё", "и", "о", "у", "ы", "э", "ю", "я" }

-- ------------------------------------------------------------------ nouns
local function nounSg(x, g, case, anim)
    if case == "nom" or not case then return x end
    local l = last(x)
    local hard = not endsAny(x, VOWELS) and l ~= "й" and l ~= "ь"
    if g == "f" then
        if l == "а" then
            local st = cut(x)
            if case == "acc" then return st .. "у" end
            if case == "gen" then return st .. (endsAny(st, VELAR_SIB) and "и" or "ы") end
            if case == "dat" or case == "prep" then return st .. "е" end
            if case == "instr" then return st .. (endsAny(st, SIB) and "ей" or "ой") end
        elseif l == "я" then
            local st = cut(x)
            if case == "acc" then return st .. "ю" end
            if case == "gen" then return st .. "и" end
            if case == "dat" or case == "prep" then return st .. (x:sub(-4) == "ия" and "и" or "е") end
            if case == "instr" then return st .. "ей" end
        elseif l == "ь" then
            if case == "acc" then return x end
            if case == "instr" then return x .. "ю" end
            return cut(x) .. "и"
        end
        return x
    end
    if g == "n" then
        local st = cut(x)
        if l == "о" then
            if case == "acc" then return x end
            if case == "gen" then return st .. "а" end
            if case == "dat" then return st .. "у" end
            if case == "instr" then return st .. "ом" end
            if case == "prep" then return st .. "е" end
        elseif l == "е" then
            if case == "acc" then return x end
            if case == "gen" then return st .. "я" end
            if case == "dat" then return st .. "ю" end
            if case == "instr" then return st .. "ем" end
            if case == "prep" then return st .. (x:sub(-4) == "ие" and "и" or "е") end
        end
        return x
    end
    -- masculine
    if case == "acc" and not anim then return x end
    if case == "acc" then case = "gen" end
    if hard then
        local sib = endsAny(x, SIB)
        if case == "gen" then return x .. "а" end
        if case == "dat" then return x .. "у" end
        if case == "instr" then return x .. (sib and "ем" or "ом") end
        if case == "prep" then return x .. "е" end
    elseif l == "й" then
        local st = cut(x)
        if case == "gen" then return st .. "я" end
        if case == "dat" then return st .. "ю" end
        if case == "instr" then return st .. "ем" end
        if case == "prep" then return st .. (x:sub(-4) == "ий" and "и" or "е") end
    elseif l == "ь" then
        local st = cut(x)
        if case == "gen" then return st .. "я" end
        if case == "dat" then return st .. "ю" end
        if case == "instr" then return st .. "ем" end
        if case == "prep" then return st .. "е" end
    elseif l == "а" or l == "я" then -- папа, дядя: like feminine
        return nounSg(x, "f", case == "gen" and "gen" or case, anim)
    end
    return x
end
local function nomPl(x, g)
    local l = last(x)
    local st = cut(x)
    if g == "n" then return l == "о" and st .. "а" or l == "е" and st .. "я" or x end
    if l == "а" then return st .. (endsAny(st, VELAR_SIB) and "и" or "ы") end
    if l == "я" or l == "ь" or l == "й" then return st .. "и" end
    if endsAny(x, VOWELS) then return x end
    return x .. (endsAny(x, VELAR_SIB) and "и" or "ы")
end
local function genPl(x, g)
    local l = last(x)
    local st = cut(x)
    if g == "f" or l == "а" then
        if l == "а" then return st end
        if l == "я" then return st .. "ь" end
        if l == "ь" then return st .. "ей" end
    end
    if g == "n" then return l == "о" and st or st .. "ей" end
    if l == "й" then return st .. "ев" end
    if l == "ь" or endsAny(x, { "ж", "ш", "ч", "щ" }) then return (l == "ь" and st or x) .. "ей" end
    return x .. "ов"
end
local function soft(x) local l = last(x); return l == "й" or l == "ь" or l == "я" or l == "е" end
local function plCase(e, case)
    local x, g = e.x, e.g
    local pl = e.pl or nomPl(x, g)
    if case == "nom" or not case then return pl end
    if case == "acc" then return e.anim and (e.gpl or genPl(x, g)) or pl end
    if case == "gen" then return e.gpl or genPl(x, g) end
    -- dative / instrumental / prepositional plural: from the nominative plural stem
    local st = cut(pl)
    local sft = soft(x) and not (last(pl) == "а" or last(pl) == "ы")
    if case == "dat" then return st .. (sft and "ям" or "ам") end
    if case == "instr" then return st .. (sft and "ями" or "ами") end
    if case == "prep" then return st .. (sft and "ях" or "ах") end
    return pl
end
local function inflectPhrase(x, f)
    -- "почтовый ящик": inflect every word (adjective endings on the adjective words)
    if not x:find(" ") then return f(x, true) end
    local words = {}
    for w in x:gmatch("%S+") do words[#words + 1] = w end
    -- only the head (first noun) and adjectives before it inflect; "камень возвращения" keeps the 2nd word
    local headAt = #words
    for i, w in ipairs(words) do
        if not endsAny(w, { "ый", "ий", "ой", "ая", "яя", "ое", "ее" }) then headAt = i break end
    end
    for i = 1, headAt do
        local w = words[i]
        if i < headAt then
            local st = w:sub(1, -5)
            if w:sub(-4) == "ая" or w:sub(-4) == "ое" then
                w = st .. (endsAny(st, { "г", "к", "х", "ж", "ш", "ч", "щ" }) and "ий" or "ый")
            elseif w:sub(-4) == "яя" or w:sub(-4) == "ее" then w = st .. "ий" end
        end
        words[i] = f(w, i == headAt)
    end
    return table.concat(words, " ")
end

-- ------------------------------------------------------------------ adjectives
local function adjForm(m, g, pl, case, anim)
    if not endsAny(m, { "ый", "ий", "ой" }) then return m end -- invariable (онлайн...)
    local st = cut(m, 2)
    local velar = endsAny(st, { "г", "к", "х" })
    local sib = endsAny(st, { "ж", "ш", "ч", "щ" })
    local softA = m:sub(-4) == "ий" and not velar and not sib
    local y = (velar or sib or softA) and "и" or "ы"
    local o = (sib or softA) and "е" or "о"
    local a = softA and "я" or "а"
    local u = softA and "ю" or "у"
    case = case or "nom"
    if pl then
        if case == "nom" or (case == "acc" and not anim) then return st .. y .. "е" end
        if case == "gen" or case == "prep" or case == "acc" then return st .. y .. "х" end
        if case == "dat" then return st .. y .. "м" end
        if case == "instr" then return st .. y .. "ми" end
    end
    if g == "f" then
        if case == "nom" then return st .. a .. "я" end
        if case == "acc" then return st .. u .. "ю" end
        return st .. o .. "й"
    end
    if case == "nom" then
        if g == "n" then return st .. o .. "е" end
        return m
    end
    if case == "acc" then
        if g == "n" then return st .. o .. "е" end
        if not anim then return m end
        case = "gen"
    end
    if case == "gen" then return st .. o .. "го" end
    if case == "dat" then return st .. o .. "му" end
    if case == "instr" then return st .. y .. "м" end
    if case == "prep" then return st .. o .. "м" end
    return m
end
function L.adj(m, g, pl, apo, ctx)
    ctx = ctx or {}
    local long, short = m:match("^(.-)/(.+)$")
    long = long or m
    if ctx.quant then
        local case = ctx.case or "nom"
        if pl then return ({ nom = "все", acc = ctx.anim and "всех" or "все", gen = "всех", dat = "всем", instr = "всеми", prep = "всех" })[case] or "все" end
        if g == "f" then return ({ nom = "вся", acc = "всю" })[case] or "всей" end
        if g == "n" then return ({ nom = "всё", acc = "всё", gen = "всего", dat = "всему", instr = "всем", prep = "всём" })[case] or "всё" end
        return ({ nom = "весь", acc = ctx.anim and "всего" or "весь", gen = "всего", dat = "всему", instr = "всем", prep = "всём" })[case] or "весь"
    end
    if ctx.pred then
        if pl then return adjForm(long, g, true, "nom") end -- они сильные
        if short and short:find("о$") then
            if g == "n" then return short end -- это дорого
            return adjForm(long, g, false, "nom") -- этот квест трудный
        end
        if short then
            if g == "f" and not short:find("[ая]$") then return (short:gsub("[её]н$", "н")) .. "а" end -- готова
            return short
        end
        return adjForm(long, g, pl, "nom")
    end
    if long:find(" ") then return long end
    local case = ctx.case or "nom"
    -- after 2-4 Russian uses genitive plural adjectives with the noun
    if ctx.num and tonumber(ctx.num) and tonumber(ctx.num) ~= 1 then return adjForm(long, g, true, (case == "nom" or case == "acc") and "gen" or case, false) end
    return adjForm(long, g, pl, case, ctx.anim)
end
function L.nounExtra(e)
    if e.g and e.g:find("a$") then e.anim = true; e.g = e.g:sub(1, 1) end
    if e.pl == "-" then e.pl = nil end
    if e.pl and e.pl:find("|") then e.pl, e.gpl = e.pl:match("^(.-)|(.+)$"); if e.pl == "" then e.pl = nil end end
end
function L.nounForm(e, pl, case, num)
    local n = num and tonumber((num:gsub("[^%d]", "")))
    if n and n ~= 1 then
        local last2 = n % 100
        local d = n % 10
        if (case == "nom" or case == "acc") and not (last2 >= 11 and last2 <= 14) then
            if d == 1 then return inflectPhrase(e.x, function(w) return w end) end
            if d >= 2 and d <= 4 then return inflectPhrase(e.x, function(w, isHead) if isHead then return nounSg(w, e.g, "gen", false) end return adjForm(w, e.g, true, "gen") end) end
        end
        if case == "nom" or case == "acc" then
            return inflectPhrase(e.x, function(w, isHead) if isHead then return plCase({ x = w, g = e.g, gpl = (not e.x:find(" ")) and e.gpl or nil }, "gen") end return adjForm(w, e.g, true, "gen") end)
        end
    end
    if pl then
        if e.pl and not e.x:find(" ") then return plCase(e, case) end
        return inflectPhrase(e.x, function(w, isHead)
            if isHead then return plCase({ x = w, g = e.g, anim = e.anim, pl = (not e.x:find(" ")) and e.pl or nil }, case) end
            return adjForm(w, e.g, true, case, e.anim)
        end)
    end
    return inflectPhrase(e.x, function(w, isHead)
        if isHead then return nounSg(w, e.g, case, e.anim) end
        return adjForm(w, e.g, false, case, e.anim)
    end)
end
function L.plural(x, e) return (e and e.pl) or nomPl(x, e and e.g or "m") end
function L.compound(mod, head, modE) return head .. " " .. (modE and L.nounForm(modE, false, "gen") or mod) end
function L.possessor(np, name) return (np ~= "" and np .. " " or "") .. name end

-- ------------------------------------------------------------------ verbs
local function aspects(inf)
    local impf, pf = inf:match("^(.-)/(.+)$")
    return impf or inf, pf or impf or inf
end
local function reflexive(inf)
    if inf:sub(-4) == "ся" or inf:sub(-4) == "сь" then return inf:sub(1, -5), true end
    return inf, false
end
local function addSja(form, refl)
    if not refl then return form end
    if endsAny(form, VOWELS) then return form .. "сь" end
    return form .. "ся"
end
-- present / perfective-future forms: я, ты, он, мы, они, вы
local function present(infFull, p)
    local inf, rest = infFull:match("^(%S+)(.*)$")
    local irr = IRR[inf]
    if irr and irr.pres then return split(irr.pres, ",")[p] .. rest end
    local base, refl = reflexive(inf)
    local irr2 = IRR[base]
    if irr2 and irr2.pres then return addSja(split(irr2.pres, ",")[p], refl) .. rest end
    local f
    if base:sub(-10) == "овать" or base:sub(-10) == "евать" then
        local st = base:sub(1, -11) .. "у"
        f = ({ st .. "ю", st .. "ешь", st .. "ет", st .. "ем", st .. "ют", st .. "ете" })[p]
    elseif base:sub(-10) == "авать" then
        local st = base:sub(1, -9) -- давать -> да(ю), продавать -> прода(ю)
        f = ({ st .. "ю", st .. "ёшь", st .. "ёт", st .. "ём", st .. "ют", st .. "ёте" })[p]
    elseif base:sub(-6) == "ить" then
        local st = base:sub(1, -7)
        local u = endsAny(st, { "ж", "ш", "ч", "щ" }) and "у" or "ю"
        local a = endsAny(st, { "ж", "ш", "ч", "щ" }) and "ат" or "ят"
        f = ({ st .. u, st .. "ишь", st .. "ит", st .. "им", st .. a, st .. "ите" })[p]
    elseif base:sub(-4) == "ть" then -- -ать / -ять / -еть
        local st = base:sub(1, -5)
        f = ({ st .. "ю", st .. "ешь", st .. "ет", st .. "ем", st .. "ют", st .. "ете" })[p]
    else
        f = base
    end
    return addSja(f, refl) .. rest
end
local function pastForm(infFull, p)
    local inf, rest = infFull:match("^(%S+)(.*)$")
    local irr = IRR[inf]
    if irr and irr.past then local t = split(irr.past, ","); return (p >= 4 and t[2] or t[1]) .. rest end
    local base, refl = reflexive(inf)
    local irr2 = IRR[base]
    local f
    if irr2 and irr2.past then local t = split(irr2.past, ","); f = (p >= 4 and t[2] or t[1])
    else f = base:sub(1, -5) .. (p >= 4 and "ли" or "л") end
    return addSja(f, refl) .. rest
end
local function imperative(infFull, neg)
    local impf, pf = aspects(infFull)
    local v = neg and impf or pf
    local inf, rest = v:match("^(%S+)(.*)$")
    local irr = IRR[inf]
    if irr and irr.imp then return irr.imp .. rest end
    local base, refl = reflexive(inf)
    local irr2 = IRR[base]
    if irr2 and irr2.imp then return addSja(irr2.imp, refl) .. rest end
    local f
    if base:sub(-10) == "овать" then f = base:sub(1, -11) .. "уй"
    elseif base:sub(-10) == "авать" then f = base:sub(1, -5) .. "й"
    elseif base:sub(-6) == "ить" then f = base:sub(1, -7) .. "и"
    elseif base:sub(-6) == "ать" or base:sub(-6) == "ять" or base:sub(-6) == "еть" then f = base:sub(1, -5) .. "й"
    else f = base end
    return addSja(f, refl) .. rest
end
function L.conj(inf, p, tense)
    p = p or 3
    local impf, pf = aspects(inf)
    if tense == "pret" or tense == "perf" then return pastForm(pf, p) end
    if tense == "imperf" then return pastForm(impf, p) end
    if tense == "cond" then return pastForm(pf, p) .. " бы" end
    return present(impf, p)
end
function L.imp(inf, neg)
    if neg then return imperative(inf, true), "не", nil end
    return imperative(inf, false)
end
-- after "буду" (will) the ongoing form; after can/want/need the finished one
function L.inf(inf, aux)
    if inf == "быть" and aux == "fut" then return "" end -- "буду там", not "буду быть там"
    local impf, pf = aspects(inf)
    if aux == "fut" then return impf end
    return pf
end
L.ger = nil
function L.pp(inf) local _, pf = aspects(inf); return pastForm(pf, 1) end

-- ------------------------------------------------------------------ what the engine asks for
L.dropSubj = false
L.joiner = " "
L.adjAllPre = true
L.subj = { "я", "ты", "он", "мы", "они", "вы" }
L.she, L.it = "она", "это"
L.obj = { me = "меня", you = "тебя", him = "его", her = "её", it = "это", us = "нас", them = "их" }
L.objDat = { me = "мне", you = "тебе", him = "ему", her = "ей", it = "ему", us = "нам", them = "им" }
L.prepObj = L.obj
L.objMode = "de"
local PREP_PRON = {
    instr = { me = "мной", you = "тобой", him = "ним", her = "ней", it = "этим", us = "нами", them = "ними" },
    gen = { me = "меня", you = "тебя", him = "него", her = "неё", it = "этого", us = "нас", them = "них" },
    prep = { me = "мне", you = "тебе", him = "нём", her = "ней", it = "этом", us = "нас", them = "них" },
    dat = { me = "мне", you = "тебе", him = "нему", her = "ней", it = "этому", us = "нам", them = "ним" },
    acc = { me = "меня", you = "тебя", him = "него", her = "неё", it = "это", us = "нас", them = "них" },
}
L.prepCase = { with = "instr", ["in"] = "prep", on = "prep", at = "prep", about = "prep", ["for"] = "gen", from = "gen",
    of = "gen", without = "gen", in_time = "acc", near = "gen", after = "gen", ["until"] = "gen", to = "acc", into = "acc", through = "acc",
    behind = "instr", before = "instr", under = "instr", over = "instr", between = "instr", against = "gen", like = "nom" }
function L.prepObjFor(prepEn, k)
    local c = L.prepCase[prepEn or ""] or "acc"
    return (PREP_PRON[c] or PREP_PRON.acc)[k]
end
-- with a noun as the subject: "моему магу нужна вода", "у мага есть"
L.impersonalNoun = { need = { case = "dat", word = "нужно" }, like = { case = "dat", word = "нравится" },
    have = { case = "gen", word = "есть", pre = "у " } }
L.howManyCase = "gen"
L.itG = "n"
L.impersonal = {
    have = { "у меня есть", "у тебя есть", "у него есть", "у нас есть", "у них есть", "у вас есть" },
    need = { "мне нужно", "тебе нужно", "ему нужно", "нам нужно", "им нужно", "вам нужно" },
    like = { "мне нравится", "тебе нравится", "ему нравится", "нам нравится", "им нравится", "вам нравится" },
}

local POSS = { my = "мой", your = "твой", our = "наш" }
local POSS_FIXED = { his = "его", her = "её", its = "его", their = "их" }
local POSS_FORMS = {
    ["мой"] = { m = { nom = "мой", gen = "моего", dat = "моему", instr = "моим", prep = "моём" }, f = { nom = "моя", acc = "мою", other = "моей" },
        n = { nom = "моё", acc = "моё", gen = "моего", dat = "моему", instr = "моим", prep = "моём" }, pl = { nom = "мои", gen = "моих", dat = "моим", instr = "моими", prep = "моих" } },
    ["наш"] = { m = { nom = "наш", gen = "нашего", dat = "нашему", instr = "нашим", prep = "нашем" }, f = { nom = "наша", acc = "нашу", other = "нашей" },
        n = { nom = "наше", acc = "наше", gen = "нашего", dat = "нашему", instr = "нашим", prep = "нашем" }, pl = { nom = "наши", gen = "наших", dat = "нашим", instr = "нашими", prep = "наших" } },
}
local function possForm(stem, g, pl, case, anim)
    if POSS_FIXED[stem] then return POSS_FIXED[stem] end
    local key = stem == "твой" and "мой" or stem
    local t = POSS_FORMS[key]
    local r
    if pl then
        if case == "acc" then r = anim and t.pl.gen or t.pl.nom else r = t.pl[case] or t.pl.nom end
    elseif g == "f" then r = t.f[case] or t.f.other
    elseif g == "n" then r = t.n[case] or t.n.nom
    else
        if case == "acc" then r = anim and t.m.gen or t.m.nom else r = t.m[case] or t.m.nom end
    end
    if stem == "твой" then r = r:gsub("^мо", "тво") end
    return r
end
function L.poss(p, g, pl, case, head)
    if POSS_FIXED[p] then return POSS_FIXED[p] end
    if not POSS[p] then return nil end
    return possForm(POSS[p], g, pl, case or "nom", head and head.anim)
end
local THIS = { m = { nom = "этот", gen = "этого", dat = "этому", instr = "этим", prep = "этом" }, f = { nom = "эта", acc = "эту", other = "этой" },
    n = { nom = "это", acc = "это", gen = "этого", dat = "этому", instr = "этим", prep = "этом" }, pl = { nom = "эти", gen = "этих", dat = "этим", instr = "этими", prep = "этих" } }
function L.det(d, g, pl, case, head)
    case = case or "nom"
    local anim = head and head.anim
    if d == "this" or d == "these" or d == "that" or d == "those" then
        local r
        if pl then r = (case == "acc") and (anim and THIS.pl.gen or THIS.pl.nom) or THIS.pl[case] or THIS.pl.nom
        elseif g == "f" then r = THIS.f[case] or THIS.f.other
        elseif g == "n" then r = THIS.n[case] or THIS.n.nom
        else r = (case == "acc") and (anim and THIS.m.gen or THIS.m.nom) or THIS.m[case] or THIS.m.nom end
        if d == "that" or d == "those" then r = r:gsub("^эт", "т"):gsub("^тот$", "тот") end
        return r
    end
    if d == "some" then return "несколько" end
    return "" -- Russian has no "the" / "a"
end
function L.num(n) return n end
function L.negate(s)
    if s:find(" есть$") then return nil, (s:gsub(" есть$", " нет")), nil end
    local a, rest = s:match("^(%S+) (нужно.*)$")
    if not a then a, rest = s:match("^(%S+) (нравится.*)$") end
    if a then return nil, a .. " не " .. rest, nil end
    return "не", s, nil
end
-- "be": nothing in the present (я готов, где почтовый ящик), был/были in the past
function L.copula(person, tense)
    if tense == "imperf" or tense == "pret" then return (person and person >= 4) and "были" or "был" end
    return ""
end
function L.beInf() return "быть" end
function L.prog(person, tense, inf)
    local impf = aspects(inf)
    if tense == "imperf" or tense == "pret" then return pastForm(impf, person) end
    return present(impf, person)
end
function L.progInf(inf) local impf = aspects(inf); return impf end
function L.future(person) return present("быть", person) end -- буду, будешь...
function L.haveTo(person) return (person and person >= 4) and "должны" or "должен" end
function L.haveToInf() return "должен" end
function L.modal(which, person)
    local mp = (person and person >= 4)
    if which == "can" then return present("мочь", person or 1) end
    if which == "could" then return (mp and "могли" or "мог") .. " бы" end
    if which == "should" then return (mp and "должны" or "должен") end
    if which == "must" then return (mp and "должны" or "должен") end
end
function L.perf(inf, person) local _, pf = aspects(inf); return pastForm(pf, person or 1) end
function L.perfBeen(person) return (person and person >= 4) and "были" or "был" end
function L.perfProg(inf, person) local impf = aspects(inf); return pastForm(impf, person or 1) end
function L.howMany() return "сколько" end
function L.dir(x) return "на " .. nounSg(x, "m", "prep") end
function L.pastTense() return "pret" end
function L.phraseKind() return nil end
L.predFixed = true
L.w = { que = "что", para = "чтобы", to = "в", a_inf = "", there_is = "есть", there_was = "был", never = "никогда не",
    maybe = "может быть", that_pron = "это", each = "каждый", too_end = "тоже", some = "несколько", the = "", a = "",
    all = "всё", like_prep = "как", during = "в течение", which = "какой", lets = "давай", letMe = "дай мне",
    with = "с", thatOne = "", ["not"] = "не", in_time = "через" }
L.pred = { back = "вернулся", home = "дома", away = "отошёл", here = "здесь", there = "там", afk = "афк", oom = "без маны",
    online = "в сети", offline = "не в сети", inside = "внутри", outside = "снаружи", ok = "в порядке", okay = "в порядке",
    fine = "в порядке", alone = "один", close = "рядом", near = "рядом", far = "далеко", coming = "иду" }
L.intens = { very = "очень", really = "очень", so = "так", too = "слишком", pretty = "довольно", quite = "довольно",
    super = "супер", extremely = "очень", kinda = "немного" }
L.indef = { someone = "кто-нибудь", anyone = "кто-нибудь", somebody = "кто-нибудь", anybody = "кто-нибудь",
    everyone = "все", everybody = "все", nobody = "никто", noone = "никто" }

-- "мне нужно танк" -> "мне нужен танк" (agrees with the thing you need)
function L.postClause(out)
    for z, e in ipairs(out) do
        if e.impersonal and e.s:find("нужно$") then
            local nx = out[z + 1]
            if nx and nx.kind == "noun" and not nx.s:find("^%d") then
                local f = nx.pl and "нужны" or nx.g == "f" and "нужна" or nx.g == "n" and "нужно" or "нужен"
                e.s = e.s:gsub("нужно$", f)
            end
        end
        if e.impersonal and e.s:find("нравится$") then
            local nx = out[z + 1]
            if nx and nx.kind == "noun" and nx.pl then e.s = e.s:gsub("нравится$", "нравятся") end
        end
    end
    -- "с" before two consonants like "с мной" -> "со мной"
    for z = 1, #out - 1 do
        if out[z].s == "с" and out[z + 1].s:find("^мн") then out[z].s = "со" end
        if out[z].s == "в" and (out[z + 1].s:find("^мн") or out[z + 1].s:find("^в[^аеиоуыэюяё]")) then out[z].s = "во" end
    end
end
function L.post(s)
    s = s:gsub("буду вернулся", "вернусь"):gsub("будем вернулись", "вернёмся"):gsub("будешь вернулся", "вернёшься")
    return (s:gsub("  +", " "))
end

-- reverse: every case of every noun and adjective
function L.revExtra(add)
    local t = L.t
    if not t then return end
    for en, e in pairs(t.NOUN) do
        local enPl = en .. "s"
        for _, c in ipairs({ "acc", "gen", "dat", "instr", "prep" }) do
            pcall(function() add(L.nounForm(e, false, c), en, "noun") end)
            pcall(function() add(L.nounForm(e, true, c), enPl, "noun") end)
        end
    end
    for en, a in pairs(t.ADJ) do
        local long = a.x:match("^(.-)/") or a.x
        local short = a.x:match("/(.+)$")
        if short then add(short, en, "adj"); add(short .. "а", en, "adj"); add(short .. "ы", en, "adj") end
        for _, g in ipairs({ "m", "f", "n" }) do
            for _, c in ipairs({ "nom", "acc", "gen", "dat", "instr", "prep" }) do
                pcall(function() add(adjForm(long, g, false, c, false), en, "preadj") end)
                pcall(function() add(adjForm(long, g, true, c, true), en, "preadj") end)
            end
        end
    end
    for en, v in pairs(t.VERB) do
        local impf, pf = aspects(v.inf)
        for _, inf in ipairs({ impf, pf }) do
            if not inf:find(" ") then
                add(inf, en, "inf")
                pcall(function()
                    add(pastForm(inf, 1), en .. "ed", "verb"); add(pastForm(inf, 4), en .. "ed", "verb")
                    add(pastForm(inf, 1):gsub("л$", "ла"):gsub("лся$", "лась"), en .. "ed", "verb")
                end)
                pcall(function() add(imperative(inf .. "/" .. inf), en, "verb") end)
            end
        end
    end
end

L.markers = [[я ты он она мы вы они и в на не что это как где кто когда почему да нет привет спасибо пожалуйста
есть нужно нужен нужна хочу хочешь могу можешь можно давай пойдём идём го группа подземелье данж танк хил хилер
рейд гильдия квест босс помоги помогите кто-нибудь кто-то все всем всех тут там здесь сейчас уже ещё тоже очень
хорошо ладно ок норм лол ахах хаха спс плз пж мне тебе у меня у тебя с со для из по за от до мой моя твой твоя]]
L.notMarkers = {}
