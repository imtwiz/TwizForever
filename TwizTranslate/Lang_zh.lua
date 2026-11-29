-- TwizTranslate: Chinese (Simplified) grammar - no verb endings or gender; measure words (一个),
-- 了 for the past, 不/没 for "not", 吗 for yes/no questions, question words where Chinese puts them.
local _, NS = ...
local L = { code = "zh", name = "中文", short = "中", english = "Chinese" }
NS.LANGS = NS.LANGS or {}
NS.LANGS.zh = L
L.pack = NS.PACKS.zh

local LE = "了"
local function past(inf) if inf:sub(-#LE) == LE then return inf end return inf .. LE end
function L.conj(inf, p, tense)
    if tense == "pret" or tense == "perf" then return past(inf) end
    if tense == "cond" then return "会" .. inf end
    return inf
end
function L.imp(inf, neg) if neg then return inf, "别", nil end return inf end
L.ger = nil
function L.pp(inf) return past(inf) end
function L.plural(x) return x end
function L.adj(m, g, pl, apo, ctx)
    ctx = ctx or {}
    if ctx.quant then return pl and "所有的" or "整" end
    if ctx.attr and #m > 3 and not m:find("的$") then return m .. "的" end
    return m
end
function L.nounExtra(e) e.mw = (e.g == "-") and "" or e.g; e.g = "m" end

L.dropSubj = false
L.joiner = ""
L.npJoin = ""
L.noCaps = true
L.adjAllPre = true
L.subj = { "我", "你", "他", "我们", "他们", "你们" }
L.she, L.it = "她", ""
L.obj = { me = "我", you = "你", him = "他", her = "她", it = "它", us = "我们", them = "他们" }
L.prepObj = L.obj
L.objMode = "zh"
L.punct = { [","] = "，", ["!"] = "！", ["."] = "。", ["?"] = "？", [";"] = "；", [":"] = "：" }

local POSS = { my = "我的", your = "你的", his = "他的", her = "她的", its = "它的", our = "我们的", their = "他们的" }
function L.poss(p) return POSS[p] end
function L.det(d, g, pl, case, head)
    local mw = (head and head.mw) or "个"
    if d == "the" then return "" end
    if d == "a" or d == "an" then return "一" .. mw end
    if d == "some" then return "一些" end
    if d == "this" then return "这" .. mw end
    if d == "that" then return "那" .. mw end
    if d == "these" then return "这些" end
    if d == "those" then return "那些" end
    return ""
end
function L.num(n, head) return n .. ((head and head.mw) or "个") end
function L.compound(mod, head) return mod .. head end
function L.possessor(np, name) return name .. "的" .. np end
function L.negate(s, tense)
    if s == "很" then return "不", "", nil end
    if tense == "pret" or tense == "perf" then return "没", (s:gsub(LE .. "$", "")), nil end
    if s:sub(1, 3) == "有" then return "没", s, nil end
    return "不", s, nil
end
function L.copula(person, tense, estar, what)
    if what == "adj" then return "很" end
    if what == "pred" or what == "pp" then return "" end
    if what == "loc" then return "在" end
    return "是"
end
function L.beInf(estar, what)
    if what == "loc" then return "在" end
    if what == "adj" or what == "pred" or what == "pp" then return "" end
    return "是"
end
function L.prog(person, tense, inf) return "在" .. inf end
function L.progInf(inf) return "在" .. inf end
function L.future() return "会" end
function L.haveTo() return "得" end
function L.haveToInf() return "得" end
function L.modal(which)
    return ({ can = "能", could = "可以", should = "应该", must = "必须" })[which]
end
function L.perf(inf) return past(inf) end
function L.perfBeen() return "一直" end
function L.perfProg(inf) return "一直在" .. inf end
function L.howMany() return "多少" end
function L.dir(x) return x end
function L.pastTense() return "pret" end
L.predFixed = true
L.w = { que = "", para = "", to = "", a_inf = "", there_is = "有", there_was = "有过", never = "从不", maybe = "也许",
    that_pron = "那个", each = "每个", too_end = "也", some = "一些", the = "", a = "一个", all = "都", like_prep = "像",
    during = "", which = "什么", lets = "我们", letMe = "让我", with = "和", thatOne = "", ["not"] = "不" }
L.pred = { back = "回来", home = "家", away = "不在", here = "这里", there = "那里", afk = "暂离", oom = "没蓝了",
    online = "在线", offline = "离线", inside = "里面", outside = "外面", ok = "没事", okay = "没事", fine = "没事",
    alone = "一个人", close = "很近", near = "很近", far = "很远", coming = "来了" }
L.intens = { very = "非常", really = "真", so = "这么", too = "太", pretty = "挺", quite = "挺", super = "超",
    extremely = "非常", kinda = "有点" }
L.indef = { someone = "有人", anyone = "有人", somebody = "有人", anybody = "有人", everyone = "大家",
    everybody = "大家", nobody = "没有人", noone = "没有人" }

-- Chinese word order for questions: "where is the mailbox" -> 邮箱在哪里, "what do you need" -> 你需要什么
local END_WH = { where = 1, what = 1, who = 1, which = 1 }
local function firstNE(out, f) f = f or 1; while out[f] and out[f].s == "" do f = f + 1 end; return f end
function L.whMove(out)
    -- 是 + thing + adjective ("is this quest hard") -> thing 很 adjective
    local f = firstNE(out)
    local v, n, a3 = out[f], out[f + 1], out[f + 2]
    if v and n and a3 and v.s == "是" and n.kind == "noun" and a3.kind == "adj" then v.s = "很" end
    -- "where / what / who": to the end of the clause (邮箱在哪里, 你需要什么)
    for z = #out, 1, -1 do
        local e = out[z]
        if e.kind == "wh" and END_WH[e.wh or ""] and z < #out then
            table.remove(out, z)
            out[#out + 1] = e
        elseif e.kind == "wh" and e.s == "多少" and out[z + 1] and out[z + 1].kind == "noun" then
            local nn = table.remove(out, z + 1)
            table.remove(out, z)
            out[#out + 1] = e
            out[#out + 1] = nn
        end
    end
    f = firstNE(out)
    local a = out[f]
    if a and a.kind == "wh" and not END_WH[a.wh or ""] and a.s ~= "多少" then
        do -- how / why / when go right after the subject
            local s = f + 1
            while out[s] and out[s].s == "" do s = s + 1 end
            if out[s] and out[s].kind == "subj" then table.remove(out, f); table.insert(out, s, a) end
        end
    end
    -- "是/在/很 + thing" at the start (English question order) -> thing first
    f = 1
    while out[f] and out[f].s == "" do f = f + 1 end
    local v, n = out[f], out[f + 1]
    if v and n and v.kind == "verb" and v.be and (n.kind == "noun" or n.kind == "pron") then out[f], out[f + 1] = n, v end
    -- 很 + 非常/太 -> just 非常/太; no 很 before 很棒 / 准备好了 / 迷路了
    for z = 1, #out - 1 do
        local nx = out[z + 1]
        if out[z].s == "很" and (nx.kind == "adv" or nx.s:find("^很") or nx.s:find("^太") or nx.s:find("了$") or nx.s:find("^非常")) then out[z].s = "" end
    end
    -- 请 goes first
    local last = #out
    while last > 0 and out[last].s == "" do last = last - 1 end
    if last > 1 and out[last].s == "请" then local q = table.remove(out, last); table.insert(out, firstNE(out), q) end
end
function L.question(s, hasWh)
    if s:sub(-3) == "？" then s = s:sub(1, -4) elseif s:sub(-1) == "?" then s = s:sub(1, -2) end
    if hasWh or s:find("吗$") or s:find("呢$") or s:find("吧$") then return s .. "？" end
    return s .. "吗？"
end
function L.post(s) return (s:gsub("级(%d+)", "%1级")) end
