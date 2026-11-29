-- TwizTranslate: Japanese grammar - polite です/ます style, verb at the end, は/が/を particles,
-- postpositions (ダンジョンに, 友達と), か for questions. Verbs in the pack are dictionary forms
-- (手伝う, 倒す, 食べる); ichidan verbs (食べる, 見る...) are listed in P.ichidan.
local _, NS = ...
local L = { code = "ja", name = "日本語", short = "日", english = "Japanese" }
NS.LANGS = NS.LANGS or {}
NS.LANGS.ja = L
L.pack = NS.PACKS.ja
local S = NS.SOV
local mark = S.mark

local ICHI = {}
for w in (L.pack.ichidan or ""):gmatch("%S+") do ICHI[w] = true end
-- last kana of a godan verb -> i-stem, te-form, a-stem
local GODAN = {
    ["う"] = { "い", "って", "わ" }, ["く"] = { "き", "いて", "か" }, ["ぐ"] = { "ぎ", "いで", "が" },
    ["す"] = { "し", "して", "さ" }, ["つ"] = { "ち", "って", "た" }, ["ぬ"] = { "に", "んで", "な" },
    ["ぶ"] = { "び", "んで", "ば" }, ["む"] = { "み", "んで", "ま" }, ["る"] = { "り", "って", "ら" },
}
local SURU, KURU = "する", "来る"
-- dict form -> { dict, stem (ます), te, nai (ない stem), caus (させて) }
local cache = {}
local function forms(v)
    if cache[v] then return cache[v] end
    local f
    if v:sub(-#SURU) == SURU then
        local b = v:sub(1, -#SURU - 1)
        f = { dict = v, stem = b .. "し", te = b .. "して", nai = b .. "し", caus = b .. "させて" }
    elseif v == KURU or v == "くる" then
        f = { dict = v, stem = "来", te = "来て", nai = "来", caus = "来させて" }
    elseif v:sub(-3) == "行く" then
        local b = v:sub(1, -4)
        f = { dict = v, stem = b .. "行き", te = b .. "行って", nai = b .. "行か", caus = b .. "行かせて" }
    elseif ICHI[v] then
        local b = v:sub(1, -4)
        f = { dict = v, stem = b, te = b .. "て", nai = b, caus = b .. "させて" }
    else
        local last = v:sub(-3)
        local g = GODAN[last]
        if g then
            local b = v:sub(1, -4)
            f = { dict = v, stem = b .. g[1], te = b .. g[2], nai = b .. g[3], caus = b .. g[3] .. "せて" }
        else -- not a verb we can bend (a loanword, a phrase): add する
            f = { dict = v .. "する", stem = v .. "し", te = v .. "して", nai = v .. "し", caus = v .. "させて" }
        end
    end
    f.ta = f.te:gsub("て$", "た"):gsub("で$", "だ")
    cache[v] = f
    return f
end
L.forms = forms

-- adjectives: "easy 簡単/na" is a na-adjective (簡単な); plain ones ending in い are i-adjectives
local NA = {}
local function adjBase(m) local b, k = m:match("^(.-)/(%a+)$"); if b then NA[b] = k end; return b or m end
local function isI(m) return not NA[m] and m:sub(-3) == "い" end
function L.adj(m, g, pl, apo, ctx)
    ctx = ctx or {}
    if ctx.quant then return "全部の" end
    m = adjBase(m)
    if ctx.pred then return m end
    if NA[m] == "na" then return m .. "な" end
    if NA[m] == "no" then return m .. "の" end
    return m
end
function L.nounExtra(e) e.mw = (e.g == "-") and "" or e.g; e.g = "m" end
function L.plural(x) return x end

-- ------------------------------------------------------------------ verb pieces (finished in render)
function L.conj(inf, p, tense) return mark("V", tense or "", inf) end
function L.imp(inf, neg) if neg then return mark("IMPN", inf) end return mark("IMP", inf) end
L.ger = nil
function L.pp(inf) return forms(inf).ta end
function L.negate(s) return mark("NEG"), s, nil end
function L.copula(person, tense, estar, what) return mark("BE", what or "", tense or "") end
function L.beInf(estar, what) return mark("BE", what or "", "") end
function L.prog(person, tense, inf) return mark("PROG", tense or "", inf) end
function L.progInf(inf) return mark("PROG", "", inf) end
function L.future() return mark("FUT") end
function L.haveTo(person, tense) return mark("MUST", tense or "") end
function L.haveToInf() return mark("MUST", "") end
function L.modal(which) return mark("MOD", which == "could" and "can" or which) end
function L.perf(inf) return mark("V", "pret", inf) end
function L.perfBeen() return mark("BE", "none", "pret") end
function L.perfProg(inf) return mark("PROG", "", inf) end
function L.howMany() return "いくつ" end
function L.dir(x) return x end
function L.pastTense() return "pret" end
L.predFixed = true

L.dropSubj = false
L.joiner = ""
L.npJoin = ""
L.noCaps = true
L.adjAllPre = true
L.subj = { "私", "あなた", "彼", "私たち", "彼ら", "みんな" }
L.she, L.it = "彼女", ""
L.obj = { me = "私", you = "あなた", him = "彼", her = "彼女", it = "それ", us = "私たち", them = "彼ら" }
L.prepObj = L.obj
L.objMode = "zh"
L.qInvert = true
L.punct = { [","] = "、", ["!"] = "！", ["."] = "。", ["?"] = "？", [";"] = "、", [":"] = "：" }

local POSS = { my = "私の", your = "あなたの", his = "彼の", her = "彼女の", its = "その", our = "私たちの", their = "彼らの" }
function L.poss(p) return POSS[p] end
function L.det(d, g, pl, case, head)
    if d == "this" then return "この" end
    if d == "that" then return "その" end
    if d == "these" then return "これらの" end
    if d == "those" then return "それらの" end
    if d == "some" then return "いくつかの" end
    return ""
end
function L.num(n, head)
    local mw = head and head.mw
    if mw == "" then return n end
    return n .. (mw or "個") .. "の"
end
function L.compound(mod, head) return mod .. head end
function L.possessor(np, name) return name .. "の" .. np end

L.w = { que = "と", para = "", to = "に", a_inf = "", there_is = mark("BE", "there", ""), there_was = mark("BE", "there", "pret"),
    never = "一度も", maybe = "たぶん", that_pron = "それ", each = "それぞれ", too_end = "も", some = "いくつか", the = "", a = "",
    in_time = "後に", all = "全部", like_prep = "みたいに", during = "", which = "何", lets = mark("LETS"), letMe = mark("LETME"), with = "と",
    thatOne = "", ["not"] = "" }
L.pred = { back = "戻ります", home = "家", away = "留守", here = "ここ", there = "そこ", afk = "離席中", oom = "MP切れ",
    online = "オンライン", offline = "オフライン", inside = "中", outside = "外", ok = "大丈夫", okay = "大丈夫", fine = "大丈夫",
    alone = "一人", close = "近い", near = "近い", far = "遠い", coming = "向かっているところ" }
L.intens = { very = "とても", really = "本当に", so = "すごく", too = "あまりにも", pretty = "けっこう", quite = "かなり", super = "超",
    extremely = "非常に", kinda = "ちょっと" }
L.indef = { someone = "誰か", anyone = "誰か", somebody = "誰か", anybody = "誰か", everyone = "みんな",
    everybody = "みんな", nobody = "誰も", noone = "誰も" }

-- ------------------------------------------------------------------ putting the clause together
local R = { sp = "" }
R.dropYou = { ["あなた"] = true }
R.youSet = { ["あなた"] = true, ["みんな"] = true }
R.indefSubj = { ["誰か"] = true, ["誰も"] = true }
R.meSet = { ["私"] = true, ["私たち"] = true }
R.dropMe = { ["私"] = true }
R.andAttach = function() return "と" end
R.embedQ = "か"
R.goVerb = "行く"
R.withObj = { ["手伝う"] = "と" }
R.locPrep = { ["で"] = "に", ["に"] = "に" }
R.leadMap = { ["と"] = "そして", ["か"] = "または" }
R.whWhere = { from = "どこ", to = "どこで" }
local PART = { wa = "は", ga = "が", wo = "を", ni = "に" }
function R.np(s, case) return s .. (PART[case] or "") end
function R.post(s, prep) return s .. prep end
-- verbs that act like adjectives (欲しいです, 必要です, 好きです) and take が
local ADJV = { ["欲しい"] = "i", ["必要"] = "na", ["好き"] = "na", ["大好き"] = "na", ["嫌い"] = "na", ["大丈夫"] = "na" }
R.objCase = { ["行く"] = "ni", ["来る"] = "ni", ["戻る"] = "ni", ["入る"] = "ni", ["参加する"] = "ni", ["乗る"] = "ni", ["着く"] = "ni", ["ついていく"] = "ni",
    ["欲しい"] = "ga", ["必要"] = "ga", ["好き"] = "ga", ["大好き"] = "ga", ["嫌い"] = "ga", ["分かる"] = "ga", ["できる"] = "ga", ["要る"] = "ga" }
R.auxVerb = { ["欲しい"] = "want", ["必要"] = "must", ["好き"] = "like", ["大好き"] = "like", ["やってみる"] = "try", ["始める"] = "start", ["止める"] = "stop" }

local LOCW = { ["ここ"] = true, ["そこ"] = true, ["あそこ"] = true }
local function desu(pred, neg, past, iAdj)
    -- already a finished verb (高すぎます, 戻ります)
    if pred:find("ます$") or pred:find("です$") or pred:find("ました$") then return pred end
    -- 迷った / 疲れた / 怒っている -> 〜ています
    if not iAdj and (pred:find("た$") or pred:find("だ$") or pred:find("ている$")) then
        local te = pred:find("ている$") and pred:sub(1, -7) or (pred:sub(1, -4) .. (pred:find("だ$") and "で" or "て"))
        if neg then return te .. (past and "いませんでした" or "いません") end
        return te .. (past and "いました" or "います")
    end
    if iAdj then
        local b = pred == "いい" and "よ" or pred:sub(1, -4)
        if neg then return b .. (past and "くなかったです" or "くないです") end
        if past then return b .. "かったです" end
        return pred .. "です"
    end
    if neg then return pred .. (past and "じゃなかったです" or "じゃないです") end
    return pred .. (past and "でした" or "です")
end
local function masu(f, neg, past)
    if neg and f.dict == "知っている" then return past and "知りませんでした" or "知りません" end
    if neg then return f.stem .. (past and "ませんでした" or "ません") end
    return f.stem .. (past and "ました" or "ます")
end
-- plain forms for a clause inside another one: "[洞窟は北だ]と思います", "[ポストがどこ]か知りません"
local function plainV(f, neg, past)
    if neg then return f.nai .. (past and "なかった" or "ない") end
    return past and f.ta or f.dict
end
local function plainDa(pred, neg, past, iAdj, q)
    if iAdj then
        local b = pred == "いい" and "よ" or pred:sub(1, -4)
        if neg then return b .. (past and "くなかった" or "くない") end
        return past and (b .. "かった") or pred
    end
    if neg then return pred .. (past and "じゃなかった" or "じゃない") end
    if past then return pred .. "だった" end
    return q and pred or (pred .. "だ")
end
local function renderPlain(info, pred, predKind, ex)
    local past = info.tense == "pret" or info.tense == "perf" or info.tense == "imperf"
    local neg, q = info.neg, info.plain == "か"
    local s
    if info.raw and not info.verb and not info.be then s = info.raw
    elseif info.be and not info.verb then
        if info.be == "there" then s = (pred and (pred .. "が") or "") .. (neg and (past and "なかった" or "ない") or (past and "あった" or "ある"))
        elseif not pred then s = q and "" or "だ"
        elseif pred:find("ます$") then s = pred
        elseif predKind == "loc" or (LOCW[pred] and ex and ex.person) then
            local v = (ex and ex.person) and "い" or "あ"
            s = (predKind == "loc" and pred or (pred .. "に")) .. (neg and (past and (v == "い" and "いなかった" or "なかった") or (v == "い" and "いない" or "ない")) or (v == "い" and (past and "いた" or "いる") or (past and "あった" or "ある")))
        else s = plainDa(pred, neg, past, (predKind == "adj" or predKind == "adv") and isI(pred), q) end
    elseif info.verb then
        local v = info.verb
        if ADJV[v] then s = plainDa(v, neg, past, ADJV[v] == "i", q)
        else
            local f = forms(v)
            if info.prog then s = f.te .. (neg and "いない" or (past and "いた" or "いる"))
            elseif info.mod == "can" then s = f.dict .. (neg and "ことができない" or "ことができる")
            elseif info.mod == "want" then s = f.stem .. (neg and "たくない" or "たい")
            elseif info.mod == "must" or info.mod == "should" then s = f.nai .. "なければならない"
            else s = plainV(f, neg, past) end
        end
    end
    return (s or "") .. info.plain
end
function R.render(info, pred, predKind, ex)
    if info.plain then return renderPlain(info, pred, predKind, ex) end
    local past = info.tense == "pret" or info.tense == "perf" or info.tense == "imperf"
    local neg = info.neg
    if info.raw and not info.verb and not info.be then return info.raw end
    if info.be and not info.verb then
        if info.be == "there" then
            return (pred and (pred .. "が") or "") .. (neg and (past and "ありませんでした" or "ありません") or (past and "ありました" or "あります"))
        end
        if not pred then return neg and "じゃないです" or (past and "でした" or "です") end
        if predKind == "loc" then
            local v = (ex and ex.person) and "い" or "あり"
            return pred .. v .. (neg and (past and "ませんでした" or "ません") or (past and "ました" or "ます"))
        end
        if LOCW[pred] and ex and ex.person then
            return pred .. (neg and (past and "にいませんでした" or "にいません") or (past and "にいました" or "にいます"))
        end
        return desu(pred, neg, past, predKind == "adj" and isI(pred) or (predKind == "adv" and isI(pred)))
    end
    local v = info.verb
    if not v then return "" end
    local inner = ""
    if info.outer then inner = forms(v).dict .. "のを"; v = info.outer end
    if ADJV[v] then return inner .. desu(v, neg, past, ADJV[v] == "i") end
    local f = forms(v)
    local out
    if info.imp then
        out = neg and (f.nai .. "ないでください") or (f.te .. "ください")
    elseif info.lets then out = f.stem .. "ましょう"
    elseif info.letme then out = f.caus .. "ください"
    elseif info.mod == "want" then
        out = f.stem .. (neg and (past and "たくなかったです" or "たくないです") or (past and "たかったです" or "たいです"))
    elseif info.mod == "can" then
        if info.q and info.me and not neg and not info.wh then out = f.te .. "もいいですか"
        elseif info.q and not neg and not info.me then out = f.te .. "くれますか"
        else out = f.dict .. (neg and (past and "ことができませんでした" or "ことができません") or (past and "ことができました" or "ことができます")) end
    elseif info.mod == "should" then out = f.dict .. (neg and "べきじゃないです" or "べきです")
    elseif info.mod == "must" then out = neg and (f.nai .. "なくてもいいです") or (f.nai .. (past and "なければなりませんでした" or "なければなりません"))
    elseif info.mod == "try" then out = f.te .. (past and "みました" or "みます")
    elseif info.mod == "like" then out = f.dict .. (neg and "のが好きじゃないです" or "のが好きです")
    elseif info.mod == "start" then out = f.stem .. (past and "始めました" or "始めます")
    elseif info.mod == "stop" then out = f.dict .. "のをやめます"
    elseif info.prog then
        out = f.te .. (neg and (past and "いませんでした" or "いません") or (past and "いました" or "います"))
    else
        out = masu(f, neg, past)
    end
    return inner .. out
end

function L.whMove(out)
    -- "please" is already in ください / ます
    if #out > 1 then
        for z = #out, 1, -1 do if out[z].s == "お願いします" then table.remove(out, z) end end
    end
    local ctx = { whObj = { ["何"] = "what", ["誰"] = "who" } }
    -- a subject that comes after "can" means the English was a question (can you...)
    local sawMod = false
    for _, e in ipairs(out) do
        if S.isMark(e.s) and e.s:find("^\5MOD") then sawMod = true
        elseif sawMod and e.kind == "subj" then ctx.q = true end
    end
    S.build(out, R, ctx)
end
local QEND = { ["か"] = true, ["ね"] = true, ["よ"] = true, ["い"] = false }
function L.question(s, hasWh)
    if s:sub(-3) == "？" then s = s:sub(1, -4) elseif s:sub(-1) == "?" then s = s:sub(1, -2) end
    local last = s:sub(-3)
    if QEND[last] or s:sub(-#"ください") == "ください" then return s .. "？" end
    if s:find("[%w]$") then return s .. "？" end
    return s .. "か？"
end
function L.post(s) return (s:gsub("レベル(%d+)", "レベル%1")) end

-- ------------------------------------------------------------------ reading Japanese (the English line under it)
L.cjkSeg = true
function L.revExtra(add)
    local t = L.t
    if not t then return end
    for en, v in pairs(t.VERB) do
        local inf = v.inf
        if not ADJV[inf] then
            local ok, f = pcall(forms, inf)
            if ok and f then
                add(f.dict, en, "inf")
                add(f.stem .. "ます", en, "verb", true)
                add(f.stem .. "ました", en .. "ed", "verb", true)
                add(f.stem .. "ません", "don't " .. en, "verb", true)
                add(f.stem .. "ませんでした", "didn't " .. en, "verb", true)
                add(f.stem .. "たい", "want to " .. en, "verb", true)
                add(f.stem .. "ましょう", "let's " .. en, "verb", true)
                add(f.te .. "ください", "please " .. en, "verb", true)
                add(f.te .. "いる", en .. "ing", "verb", true)
                add(f.te .. "います", en .. "ing", "verb", true)
                add(f.te, en, "verb")
                add(f.ta, en .. "ed", "verb")
                add(f.nai .. "ない", "don't " .. en, "verb", true)
            end
        end
    end
end
