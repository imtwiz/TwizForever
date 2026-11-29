-- TwizTranslate: Korean grammar - polite 해요 style, verb at the end, 은/는 이/가 을/를 particles chosen by
-- the last sound of the word, postpositions (던전에, 친구와). Verbs in the pack are dictionary forms (가다, 먹다);
-- the 아/어 form is worked out from the stem, with P.aform for the irregular ones (돕다 -> 도와).
local _, NS = ...
local L = { code = "ko", name = "한국어", short = "한", english = "Korean" }
NS.LANGS = NS.LANGS or {}
NS.LANGS.ko = L
L.pack = NS.PACKS.ko
local S = NS.SOV
local mark = S.mark
local split, join, batchim = S.split, S.join, S.batchim

local AFORM = L.pack.aform or {}
local function stemOf(v) return (v:gsub("다$", "")) end
local function lastSyl(s)
    local last, t = S.lastChar(s)
    local rest = table.concat(t, "", 1, #t - 1)
    return last, rest, t
end
-- 아/어 form: 가 -> 가, 먹 -> 먹어, 하 -> 해, 마시 -> 마셔, 오 -> 와, 모르 -> 몰라
local acache = {}
local function aform(stem)
    if acache[stem] then return acache[stem] end
    local r = AFORM[stem]
    if not r then
        local last, rest, chars = lastSyl(stem)
        local l, v, t = split(last)
        if not l then r = stem .. "해"
        elseif last == "하" then r = rest .. "해"
        elseif t ~= 0 then r = stem .. ((v == 0 or v == 8) and "아" or "어")
        elseif l == 5 and v == 18 and #chars > 1 then -- 르: 모르 -> 몰라, 부르 -> 불러
            local pl, pv = split(chars[#chars - 1])
            local before = table.concat(chars, "", 1, #chars - 2)
            r = before .. join(pl, pv, 8) .. ((pv == 0 or pv == 8) and "라" or "러")
        elseif v == 0 or v == 4 or v == 1 or v == 5 or v == 6 or v == 7 then r = stem
        elseif v == 8 then r = rest .. join(l, 9)
        elseif v == 13 then r = rest .. join(l, 14)
        elseif v == 20 then r = rest .. join(l, 6)
        elseif v == 11 then r = rest .. join(l, 10)
        elseif v == 18 then
            local prev = chars[#chars - 1] and select(2, split(chars[#chars - 1]))
            r = rest .. join(l, (prev == 0 or prev == 8) and 0 or 4)
        else r = stem .. "어" end
    end
    acache[stem] = r
    return r
end
-- add a final consonant to the last syllable (ㄹ = 8, ㄴ = 4, ㅆ = 20)
local function addFinal(s, t)
    local last, rest = lastSyl(s)
    local l, v, t0 = split(last)
    if not l or t0 ~= 0 then return nil end
    return rest .. join(l, v, t)
end
local function past(stem) return (addFinal(aform(stem), 20) or (aform(stem) .. "었")) .. "어요" end
local function pres(stem) return aform(stem) .. "요" end
-- 을/ㄹ + something: 갈 수 있어요, 먹을 수 있어요, 만들 수 있어요
local function rl(stem, what)
    if AFORM[stem .. "/rl"] then return AFORM[stem .. "/rl"] .. " " .. what end
    local _, tl = batchim(stem)
    if tl == 8 then return stem .. " " .. what end
    local a = addFinal(stem, 8)
    if a then return a .. " " .. what end
    return stem .. "을 " .. what
end
-- 하다 verbs put 안 in the middle: 공격 안 해요
local function negPres(stem, form)
    local last, rest, chars = lastSyl(stem)
    if last == "하" and #chars > 1 then return rest .. " 안 " .. form:sub(#rest + 1) end
    return "안 " .. form
end
L.aform, L.past, L.pres = aform, past, pres

-- adjectives are dictionary forms too (강하다): 강한 before a noun, 강해요 as the predicate
function L.adj(m, g, pl, apo, ctx)
    ctx = ctx or {}
    if ctx.quant then return "모든" end
    if not m:find("다$") then return m end
    local stem = stemOf(m)
    if ctx.pred then return m end
    if stem:find("있$") or stem:find("없$") then return stem .. "는" end
    if AFORM[stem .. "/attr"] then return AFORM[stem .. "/attr"] end
    local last, rest = lastSyl(stem)
    local l, v, tl = split(last)
    if l and tl == 8 then return rest .. join(l, v, 4) end -- 멀다 -> 먼
    local a = addFinal(stem, 4)
    if a then return a end
    return stem .. "은"
end
function L.nounExtra(e) e.mw = (e.g == "-") and "" or e.g; e.g = "m" end
function L.plural(x) return x end

-- ------------------------------------------------------------------ verb pieces (finished in render)
function L.conj(inf, p, tense) return mark("V", tense or "", inf) end
function L.imp(inf, neg) if neg then return mark("IMPN", inf) end return mark("IMP", inf) end
L.ger = nil
function L.pp(inf) return addFinal(stemOf(inf), 4) or (stemOf(inf) .. "은") end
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
function L.howMany() return "몇" end
function L.dir(x) return x end
function L.pastTense() return "pret" end
L.predFixed = true

L.dropSubj = false
L.joiner = " "
L.noCaps = true
L.adjAllPre = true
L.qInvert = true
L.subj = { "저", "당신", "그", "우리", "그들", "여러분" }
L.she, L.it = "그녀", ""
L.obj = { me = "저", you = "당신", him = "그", her = "그녀", it = "그것", us = "우리", them = "그들" }
L.prepObj = L.obj
L.objMode = "zh"

local POSS = { my = "제", your = "당신의", his = "그의", her = "그녀의", its = "그", our = "우리", their = "그들의" }
function L.poss(p) return POSS[p] end
function L.det(d)
    if d == "this" or d == "these" then return "이" end
    if d == "that" or d == "those" then return "그" end
    if d == "some" then return "몇몇" end
    return ""
end
function L.num(n, head)
    local mw = head and head.mw
    if mw == "" then return n end
    return n .. (mw or "개") .. "의"
end
function L.compound(mod, head) return mod .. " " .. head end
function L.possessor(np, name) return name .. "의 " .. np end

L.w = { que = "고", para = "", to = "에", a_inf = "", there_is = mark("BE", "there", ""), there_was = mark("BE", "there", "pret"),
    never = "절대", maybe = "아마", that_pron = "그것", each = "각각", too_end = "도", some = "몇 개", the = "", a = "",
    in_time = " 후에", all = "모두", like_prep = "처럼", during = "", which = "뭐", lets = mark("LETS"), letMe = mark("LETME"), with = "와/과",
    thatOne = "", ["not"] = "" }
L.pred = { back = "돌아올게요", home = "집", away = "자리 비움", here = "여기", there = "거기", afk = "자리 비움", oom = "마나 없음",
    online = "온라인", offline = "오프라인", inside = "안", outside = "밖", ok = "괜찮다", okay = "괜찮다", fine = "괜찮다",
    alone = "혼자", close = "가깝다", near = "가깝다", far = "멀다", coming = "가는 중" }
L.intens = { very = "정말", really = "진짜", so = "너무", too = "너무", pretty = "꽤", quite = "꽤", super = "완전",
    extremely = "엄청", kinda = "좀" }
L.indef = { someone = "누가", anyone = "누가", somebody = "누가", anybody = "누가", everyone = "모두",
    everybody = "모두", nobody = "아무도", noone = "아무도" }

-- ------------------------------------------------------------------ putting the clause together
local R = { sp = " " }
R.dropYou = { ["당신"] = true, ["여러분"] = false }
R.youSet = { ["당신"] = true, ["여러분"] = true }
R.meSet = { ["저"] = true, ["우리"] = true }
R.dropMe = { ["저"] = true }
R.indefSubj = { ["누가"] = true, ["아무도"] = true }
R.andAttach = function(prev) return batchim(prev) and "과" or "와" end
R.leadMap = { ["와/과"] = "그리고", ["그리고"] = "그리고" }
R.embedQ = "지"
R.goVerb = "가다"
R.withObj = { ["돕다"] = "와/과" }
R.locPrep = { ["에"] = "에", ["에서"] = "에" }
R.topicWords = { ["이것"] = true, ["그것"] = true, ["모두"] = true }
R.whWhere = { from = "어디", to = "어디서" }
local PART = { wa = { "는", "은" }, ga = { "가", "이" }, wo = { "를", "을" } }
function R.np(s, case)
    if case == "ni" then
        local person = R.meSet[s] or s == "그" or s == "그녀" or s == "그들" or s == "당신"
        return s .. (person and "에게" or "에")
    end
    local p = PART[case]
    if not p then return s end
    if s == "저" and case == "ga" then return "제가" end
    if s == "누가" then return s end
    return s .. (batchim(s) and p[2] or p[1])
end
local PERSON = { ["저"] = true, ["우리"] = true, ["그"] = true, ["그녀"] = true, ["그들"] = true, ["당신"] = true }
function R.post(s, prep)
    if prep == "에" and PERSON[s] then return s .. "에게" end
    local a, b = prep:match("^(.-)/(.+)$")
    if a then
        if a == "로" then local has, t = batchim(s); return s .. ((has and t ~= 8) and "으로" or "로") end
        return s .. (batchim(s) and b or a)
    end
    return s .. prep
end
R.objCase = { ["가다"] = "ni", ["오다"] = "ni", ["돌아가다"] = "ni", ["들어가다"] = "ni", ["참여하다"] = "ni", ["타다"] = "wo", ["도착하다"] = "ni",
    ["필요하다"] = "ga", ["되다"] = "ga", ["없다"] = "ga", ["있다"] = "ga" }
R.auxVerb = { ["원하다"] = "want", ["필요하다"] = "must", ["좋아하다"] = "like", ["해 보다"] = "try", ["시작하다"] = "start", ["그만하다"] = "stop" }

local function yo(stem, neg, pst)
    if neg and stem == "알" then return pst and "몰랐어요" or "몰라요" end
    if neg and stem == "있" then return pst and "없었어요" or "없어요" end
    if neg then return negPres(stem, pst and past(stem) or pres(stem)) end
    return pst and past(stem) or pres(stem)
end
local LOCW = { ["여기"] = true, ["거기"] = true, ["저기"] = true }
local function copula(pred, neg, pst)
    local b = batchim(pred)
    if neg then return pred .. (b and "이" or "가") .. (pst and " 아니었어요" or " 아니에요") end
    if pst then return pred .. (b and "이었어요" or "였어요") end
    return pred .. (b and "이에요" or "예요")
end
-- plain forms for a clause inside another one: "[동굴이 북쪽이라]고 생각해요", "[우체통이 어딘]지 몰라요"
local ADJVERB = { ["있"] = true, ["없"] = true, ["필요하"] = true }
local function plainPres(st, adjLike)
    if adjLike then return st .. "다" end
    local last, rest = lastSyl(st)
    local l, v, t = split(last)
    if l and t == 8 then return rest .. join(l, v, 4) .. "다" end
    if l and t == 0 then return rest .. join(l, v, 4) .. "다" end
    return st .. "는다"
end
local function renderPlain(info, pred, predKind, ex)
    local pst = info.tense == "pret" or info.tense == "perf" or info.tense == "imperf"
    local neg, embed = info.neg, info.plain == "지"
    local s
    local function verbish(st, adjLike)
        if embed then
            if pst then return (addFinal(aform(st), 20) or aform(st)) .. "는지" end
            if adjLike then return (L.adj(st .. "다", "m", false, false, { attr = true })) .. "지" end
            local last, rest = lastSyl(st)
            local l, v, t = split(last)
            local base = (l and t == 8) and (rest .. join(l, v, 0)) or st
            return (neg and "안 " or "") .. base .. "는지"
        end
        local x = pst and ((addFinal(aform(st), 20) or aform(st)) .. "다") or plainPres(st, adjLike)
        if neg and st == "알" then x = pst and "몰랐다" or "모른다" end
        if neg and st == "있" then x = pst and "없었다" or "없다" end
        if neg and st ~= "알" and st ~= "있" then x = "안 " .. x end
        return x .. "고"
    end
    if info.raw and not info.verb and not info.be then return info.raw .. " " .. info.plain end
    if info.be and not info.verb then
        if info.be == "there" then return (pred and (R.np(pred, "ga") .. " ") or "") .. verbish(neg and "없" or "있", true) end
        if not pred then return embed and "인지" or "라고" end
        if predKind == "loc" or (LOCW[pred] and ex and ex.person) then
            local p = LOCW[pred] and (pred .. "에") or pred
            return p .. " " .. verbish(neg and "없" or "있", true)
        end
        if pred:find("다$") then return verbish(stemOf(pred), true) end
        local b = batchim(pred)
        if neg then return pred .. (b and "이" or "가") .. (embed and " 아닌지" or " 아니라고") end
        if embed then return pred .. (b and "인지" or "인지") end
        return pred .. (b and "이라고" or "라고")
    end
    if not info.verb then return info.plain end
    local st = stemOf(info.verb)
    if info.prog then return st .. (embed and "고 있는지" or "고 있다고") end
    if info.mod == "can" then return rl(st, embed and "수 있는지" or "수 있다고") end
    if info.mod == "want" then return st .. (embed and "고 싶은지" or "고 싶다고") end
    return verbish(st, ADJVERB[st])
end
function R.render(info, pred, predKind, ex)
    if info.plain then return renderPlain(info, pred, predKind, ex) end
    local pst = info.tense == "pret" or info.tense == "perf" or info.tense == "imperf"
    local neg = info.neg
    if info.raw and not info.verb and not info.be then return info.raw end
    if info.be and not info.verb then
        if info.be == "there" then
            local v = neg and (pst and "없었어요" or "없어요") or (pst and "있었어요" or "있어요")
            return pred and (R.np(pred, "ga") .. " " .. v) or v
        end
        if not pred then return neg and "아니에요" or (pst and "이었어요" or "이에요") end
        if pred:find("요$") then return pred end
        if predKind == "loc" or (LOCW[pred] and ex and ex.person) then
            local p = LOCW[pred] and (pred .. "에") or pred
            return p .. " " .. (neg and (pst and "없었어요" or "없어요") or (pst and "있었어요" or "있어요"))
        end
        if pred:find("다$") then return yo(stemOf(pred), neg, pst) end -- adjective: 강해요
        return copula(pred, neg, pst)
    end
    local v = info.verb
    if not v then return "" end
    local inner = ""
    if info.outer then inner = stemOf(v) .. "는 것을 "; v = info.outer end
    local st = stemOf(v)
    local a = aform(st)
    local out
    if info.imp then out = neg and (st .. "지 마세요") or (a .. "주세요")
    elseif info.lets then out = st .. "자"
    elseif info.letme then out = a .. " 볼게요"
    elseif info.mod == "want" then out = st .. (neg and "고 싶지 않아요" or (pst and "고 싶었어요" or "고 싶어요"))
    elseif info.mod == "can" then
        if info.q and info.me and not neg and not info.wh then out = a .. "도 돼요"
        elseif info.q and not neg and not info.me then out = a .. "줄 수 있어요"
        else out = rl(st, neg and (pst and "수 없었어요" or "수 없어요") or (pst and "수 있었어요" or "수 있어요")) end
    elseif info.mod == "should" or info.mod == "must" then
        out = neg and (st .. "지 않아도 돼요") or (a .. (pst and "야 했어요" or "야 해요"))
    elseif info.mod == "try" then out = a .. (pst and " 봤어요" or " 봐요")
    elseif info.mod == "like" then out = st .. (neg and "는 것을 안 좋아해요" or "는 것을 좋아해요")
    elseif info.mod == "start" then out = st .. "기 시작해요"
    elseif info.mod == "stop" then out = st .. "는 것을 그만해요"
    elseif info.prog then out = st .. (neg and "고 있지 않아요" or (pst and "고 있었어요" or "고 있어요"))
    elseif info.fut and not neg then out = rl(st, "거예요")
    else out = yo(st, neg, pst) end
    return inner .. out
end
function L.whMove(out)
    if #out > 1 then
        for z = #out, 1, -1 do if out[z].s == "부탁해요" then table.remove(out, z) end end
    end
    local ctx = { whObj = { ["뭐"] = "what", ["누구"] = "who" } }
    local sawMod = false
    for _, e in ipairs(out) do
        if S.isMark(e.s) and e.s:find("^\5MOD") then sawMod = true
        elseif sawMod and e.kind == "subj" then ctx.q = true end
    end
    S.build(out, R, ctx)
end
function L.question(s) if s:sub(-1) == "?" then return s end return s .. "?" end
function L.post(s)
    return (s:gsub("  +", " "))
end

-- ------------------------------------------------------------------ reading Korean (the English line under it)
local SUFFIX = { "이에요", "예요", "에서는", "에게서", "에서", "에게", "으로", "까지", "부터", "하고", "이랑", "랑", "은", "는", "이", "가", "을", "를",
    "에", "도", "의", "로", "와", "과", "요" }
function L.revStrip(w, R)
    for _, sfx in ipairs(SUFFIX) do
        if #w > #sfx + 2 and w:sub(-#sfx) == sfx then
            local base = w:sub(1, -#sfx - 1)
            if R.word[base] then return R.word[base] end
        end
    end
end
function L.revExtra(add)
    local t = L.t
    if not t then return end
    for en, v in pairs(t.VERB) do
        local ok = pcall(function()
            local st = stemOf(v.inf)
            add(v.inf, en, "inf")
            add(pres(st), en, "verb", true)
            add(past(st), en .. "ed", "verb", true)
            add(aform(st) .. "주세요", "please " .. en, "verb", true)
            add(st .. "고", en .. " and", "verb")
            add(st .. "자", "let's " .. en, "verb", true)
            add(aform(st) .. "줘", en .. " for me", "verb", true)
        end)
    end
    for en, a in pairs(t.ADJ) do
        pcall(function()
            if a.x:find("다$") then
                local st = stemOf(a.x)
                add(pres(st), en, "adj", true)
                add(L.adj(a.x, "m", false, false, { attr = true }), en, "adj", true)
            end
        end)
    end
end
