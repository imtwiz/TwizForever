-- TwizTranslate: shared clause builder for verb-last languages (Japanese, Korean).
-- The engine walks the English sentence and leaves tagged pieces; the verb pieces are markers
-- ("\5V\6pret\6食べる") that this file turns into one finished verb at the end of the clause,
-- with topic / object particles and postpositions put in place.
local _, NS = ...
local S = {}
NS.SOV = S

local M = "\5"
S.M = M
function S.mark(...) return M .. table.concat({ ... }, "\6") end
local function isMark(s) return type(s) == "string" and s:byte(1) == 5 end
S.isMark = isMark
local function parse(s)
    local p = {}
    for x in (s:sub(2) .. "\6"):gmatch("(.-)\6") do p[#p + 1] = x end
    return p
end

local CLUSTER = { verb = true, neg = true, negpost = true, tail = true }
local NPK = { det = true, noun = true, pron = true, x = true }
local SPLIT = { ["and"] = true, but = true, ["or"] = true, because = true, so = true, ["if"] = true, when = true }
local AFTER = { because = true, ["if"] = true, when = true } -- these go after their clause in SOV languages

local function nonEmpty(e) return e and e.s and e.s ~= "" end

-- the verb pieces of one clause -> what the language needs to build its verb
local function readCluster(toks, R)
    local info = { infs = {} }
    for _, e in ipairs(toks) do
        local s = e.s
        if isMark(s) then
            local p = parse(s)
            local t = p[1]
            if t == "NEG" then info.neg = true
            elseif t == "V" then
                if info.verb then info.infs[#info.infs + 1] = p[3] else info.verb, info.tense = p[3], p[2] end
            elseif t == "IMP" then info.verb, info.imp = p[2], true
            elseif t == "IMPN" then info.verb, info.imp, info.neg = p[2], true, true
            elseif t == "PROG" then
                info.prog = true; info.tense = (p[2] ~= "" and p[2]) or info.tense
                if info.verb or info.mod then info.infs[#info.infs + 1] = p[3] else info.verb = p[3] end
            elseif t == "BE" then
                if info.verb or info.mod then info.beInf = p[2] else info.be = p[2]; info.tense = p[3] ~= "" and p[3] or nil end
            elseif t == "MOD" then info.mod = p[2]
            elseif t == "FUT" then info.fut = true
            elseif t == "MUST" then info.mod = "must"; info.tense = p[2] ~= "" and p[2] or info.tense
            elseif t == "LETS" then info.lets = true
            elseif t == "LETME" then info.letme = true
            end
        elseif e.kind == "verb" and e.vk == "inf" and nonEmpty(e) then
            info.infs[#info.infs + 1] = s
        elseif e.kind == "verb" and nonEmpty(e) then
            info.raw = (info.raw and (info.raw .. R.sp) or "") .. s
        end
    end
    -- want / need / try / like + another verb: the second verb is the real one
    local first = info.verb
    if first and info.infs[1] then
        local how = R.auxVerb and R.auxVerb[first]
        if how then info.mod = how; info.verb = table.remove(info.infs, 1)
        else info.outer = first; info.verb = table.remove(info.infs, 1) end
    elseif not first and info.infs[1] then
        info.verb = table.remove(info.infs, 1)
    end
    if info.beInf and not info.verb then info.be = info.beInf end
    -- "we are going to Stormwind": going-to with no verb after it means go
    if info.fut and not info.verb and not info.be and not info.raw then info.verb = R.goVerb end
    return info
end

local function segment(out, R)
    -- split "A and B" into two clauses only when both halves have a verb; "think that ..." always splits
    local segs, cur = {}, {}
    local function hasVerb(from, to)
        for z = from, to do local e = out[z]; if e and (CLUSTER[e.kind] or isMark(e.s)) then return true end end
    end
    for z, e in ipairs(out) do
        local que = e.barrier and e.kind == "conj"
        -- "I don't know [where the mailbox is]": an embedded question
        local embed = R.embedQ and e.kind == "wh" and z > 1 and hasVerb(1, z - 1) and hasVerb(z + 1, #out)
        if embed and #cur > 0 then segs[#segs + 1] = cur; cur = { que = R.embedQ } end
        if not embed and #cur > 0 and (que or (SPLIT[e.en or ""] and (e.kind == "word" or e.kind == "prep" or e.kind == "conj") and hasVerb(1, z - 1) and hasVerb(z + 1, #out))) then
            segs[#segs + 1] = cur; cur = {}
        end
        if que then cur.que = e.s; e.s = "" end
        cur[#cur + 1] = e
    end
    segs[#segs + 1] = cur
    return segs
end

local function isNPTok(e)
    if not e then return false end
    if e.kind == "x" then return (e.s:find("[%w\128-\255]")) ~= nil end
    return NPK[e.kind] or false
end

local function buildSeg(seg, R, ctx)
    local res = { lead = {}, mid = {} }
    local s0 = 1
    while seg[s0] and not nonEmpty(seg[s0]) do s0 = s0 + 1 end
    if seg[s0] and SPLIT[seg[s0].en or ""] and seg[s0].kind ~= "noun" then
        if AFTER[seg[s0].en] then res.trail = seg[s0].s else res.lead[1] = (R.leadMap and R.leadMap[seg[s0].s]) or seg[s0].s end
        s0 = s0 + 1
    end
    local cl, rest = {}, {}
    local vcount = 0
    for z = s0, #seg do
        local e = seg[z]
        if CLUSTER[e.kind] or isMark(e.s) then
            cl[#cl + 1] = e
            if e.kind ~= "neg" and e.kind ~= "negpost" then vcount = vcount + 1 end
        elseif nonEmpty(e) then
            e.afterV = vcount > 0
            e.vno = vcount
            rest[#rest + 1] = e
        end
    end
    local info = #cl > 0 and readCluster(cl, R) or nil
    local isBe = info and info.be and not info.verb
    -- noun-phrase runs, each with the preposition in front of it
    local items = {}
    local z = 1
    while z <= #rest do
        local e = rest[z]
        local prep
        if e.kind == "prep" and rest[z + 1] and (isNPTok(rest[z + 1]) or rest[z + 1].kind == "adj" or rest[z + 1].kind == "wh") then prep = e.s; z = z + 1; e = rest[z] end
        if isNPTok(e) or (e.kind == "adj" and isNPTok(rest[z + 1])) then
            local run = { kind = "np", parts = {}, prep = prep, afterV = e.afterV, vno = e.vno }
            while rest[z] and rest[z].vno == run.vno and (isNPTok(rest[z]) or (rest[z].kind == "adj" and isNPTok(rest[z + 1]))) do
                local r = rest[z]
                run.parts[#run.parts + 1] = r.s
                run.pron = run.pron or r.kind == "pron"
                z = z + 1
                if r.kind == "pron" then break end
                -- "a tank and a healer" stays one phrase
                local nx = rest[z]
                if nx and nx.en == "and" and isNPTok(rest[z + 1]) and rest[z + 1].kind ~= "pron" then
                    if R.andAttach then run.parts[#run.parts] = run.parts[#run.parts] .. R.andAttach(run.parts[#run.parts])
                    else run.parts[#run.parts + 1] = nx.s end
                    z = z + 1
                end
            end
            items[#items + 1] = run
        else
            if prep then items[#items + 1] = { kind = "prep", s = prep } end
            items[#items + 1] = { kind = e.kind, s = e.s, e = e, afterV = e.afterV, vno = e.vno }
            z = z + 1
        end
    end
    local function npText(it) return table.concat(it.parts, R.sp) end
    -- the subject / topic
    local topic, topicPerson
    for idx, it in ipairs(items) do
        if it.kind == "subj" then
            local s = it.s
            table.remove(items, idx)
            -- "help me kill": the engine repeats "me" as the subject of "kill"
            local pv = items[idx - 1]
            if pv and pv.kind == "np" and pv.pron and pv.parts[#pv.parts] == s then s = "" end
            if R.indefSubj and R.indefSubj[s] then topic = R.np(s, "ga")
            elseif s ~= "" and not (R.dropYou and R.dropYou[s]) then topic = R.np(s, seg.que and "ga" or "wa") end
            topicPerson = true
            break
        end
    end
    if not topic and not topicPerson and info then
        for idx, it in ipairs(items) do
            if it.kind == "np" and not it.prep and not it.afterV then topic = R.np(npText(it), seg.que and "ga" or "wa"); table.remove(items, idx) break end
            if R.topicWords and R.topicWords[it.s or ""] and not it.afterV then topic = R.np(it.s, seg.que and "ga" or "wa"); table.remove(items, idx) break end
        end
    end
    local pred, predKind
    if isBe then
        for idx, it in ipairs(items) do
            if it.kind == "wh" then pred, predKind = it.s, "wh"; table.remove(items, idx) break end
        end
        if not pred then
            for idx = #items, 1, -1 do
                local k = items[idx].kind
                if k == "adj" or k == "adv" then pred, predKind = items[idx].s, k; table.remove(items, idx) break end
            end
        end
        -- "in the cave": a place with its postposition is the predicate (洞窟にいます)
        if not pred and R.locPrep then
            for idx = #items, 1, -1 do
                local it = items[idx]
                if it.kind == "np" and it.prep and R.locPrep[it.prep] then pred, predKind = npText(it) .. R.locPrep[it.prep], "loc"; table.remove(items, idx) break end
            end
        end
        if not pred then
            for idx = #items, 1, -1 do
                local it = items[idx]
                local k = it.kind
                if k == "adj" or k == "adv" or k == "word" or k == "phrase" then pred, predKind = it.s, k; table.remove(items, idx) break end
                if k == "np" and not it.prep then pred, predKind = npText(it), "noun"; table.remove(items, idx) break end
            end
        end
        if not topic then
            for idx, it in ipairs(items) do
                if it.kind == "np" and not it.prep then topic = R.np(npText(it), seg.que and "ga" or "wa"); table.remove(items, idx) break end
            end
        end
    end
    -- "help me with this quest" -> "this quest" is what gets helped (このクエストを手伝って / 이 퀘스트를 도와)
    local swapped
    local ww = info and info.verb and R.withObj and R.withObj[info.verb]
    if ww then
        for _, it in ipairs(items) do
            if it.kind == "np" and it.prep == ww then it.prep = nil; it.force = "wo"; swapped = true break end
        end
    end
    -- objects: the first plain noun phrase after each verb
    local special = info and info.verb and R.objCase and R.objCase[info.outer or info.verb]
    local usedV = {}
    for idx, it in ipairs(items) do
        if it.kind == "np" then
            local s = npText(it)
            if it.force then it.s = R.np(s, it.force)
            elseif swapped and it.pron then it.s = ""
            elseif it.prep then it.s = R.post(s, it.prep)
            elseif not isBe and info and (info.verb or info.raw) and not usedV[it.vno or 0] then
                local nx = items[idx + 1]
                if info.outer and it.pron and R.dropMe and R.dropMe[s] then it.s = ""
                elseif it.pron and nx and nx.kind == "np" and not nx.prep then it.s = R.np(s, "ni")
                else
                    local case = special
                    if info.outer and (it.vno or 0) > 1 then case = nil end
                    it.s = R.np(s, case or "wo"); usedV[it.vno or 0] = true
                end
            else it.s = s end
        elseif it.kind == "wh" and not isBe and info then
            if R.whWhere and it.s == R.whWhere.from then it.s = R.whWhere.to
            elseif ctx.whObj and ctx.whObj[it.s] and not usedV[1] and (info.verb or info.raw) then
                it.s = R.np(it.s, special or (ctx.whObj[it.s] == "who" and "ga" or "wo")); usedV[1] = true
            end
        end
    end
    res.topic = topic
    for _, it in ipairs(items) do if it.s and it.s ~= "" then res.mid[#res.mid + 1] = it.s end end
    if info then
        info.q = ctx.q
        info.you = ctx.you
        info.me = ctx.me
        info.wh = ctx.wh
        info.plain = seg.que
        res.verb = R.render(info, pred, predKind, { person = topicPerson })
    elseif pred then res.mid[#res.mid + 1] = pred end
    res.que = seg.que
    return res
end

local function flat(r, into, noVerb)
    for _, x in ipairs(r.lead) do into[#into + 1] = x end
    if r.topic then into[#into + 1] = r.topic end
    for _, x in ipairs(r.mid) do into[#into + 1] = x end
    if not noVerb and r.verb and r.verb ~= "" then into[#into + 1] = r.verb end
    if r.trail then into[#into + 1] = r.trail end
end

-- rebuild one clause (called from the language's whMove)
function S.build(out, R, ctx)
    ctx = ctx or {}
    for _, e in ipairs(out) do
        if e.kind == "subj" and R.youSet and R.youSet[e.s] then ctx.you = true end
        if e.kind == "subj" and R.meSet and R.meSet[e.s] then ctx.me = true end
        if e.kind == "wh" then ctx.wh = true end
    end
    local built = {}
    for _, seg in ipairs(segment(out, R)) do built[#built + 1] = buildSeg(seg, R, ctx) end
    local pieces = {}
    local i = 1
    while i <= #built do
        local r, nx = built[i], built[i + 1]
        if nx and nx.que and r.verb then
            -- "I think [the cave is north]": the inner clause and と go before "think"
            local main = r.verb
            r.verb = nil
            local trail = r.trail; r.trail = nil
            flat(r, pieces)
            flat(nx, pieces) -- its verb already ends in と / 고 / か / 지
            if not nx.verb or nx.verb == "" then pieces[#pieces + 1] = nx.que end
            pieces[#pieces + 1] = main
            if trail then pieces[#pieces + 1] = trail end
            i = i + 2
        else
            flat(r, pieces)
            i = i + 1
        end
    end
    for z = #out, 1, -1 do out[z] = nil end
    for _, s in ipairs(pieces) do out[#out + 1] = { s = s, kind = "x" } end
end

-- ------------------------------------------------------------------ Hangul helpers (Korean)
local function utf8chars(s)
    local t = {}
    for ch in s:gmatch("[%z\1-\127\194-\244][\128-\191]*") do t[#t + 1] = ch end
    return t
end
S.chars = utf8chars
local function cp(ch)
    local b1, b2, b3 = ch:byte(1, 3)
    if b1 and b1 >= 0xE0 and b3 then return (b1 - 0xE0) * 4096 + (b2 - 0x80) * 64 + (b3 - 0x80) end
end
local function fromcp(c)
    return string.char(0xE0 + math.floor(c / 4096), 0x80 + math.floor(c / 64) % 64, 0x80 + c % 64)
end
-- syllable -> lead, vowel, tail indices (or nil if not a Hangul syllable)
function S.split(ch)
    local c = ch and cp(ch)
    if not c or c < 0xAC00 or c > 0xD7A3 then return nil end
    c = c - 0xAC00
    return math.floor(c / 588), math.floor(c / 28) % 21, c % 28
end
function S.join(l, v, t) return fromcp(0xAC00 + (l * 21 + v) * 28 + (t or 0)) end
function S.lastChar(s)
    local t = utf8chars(s)
    return t[#t], t
end
-- does the word end in a consonant (batchim)? digits and Latin count by their Korean reading
local DIGIT_B = { ["0"] = true, ["1"] = true, ["3"] = true, ["6"] = true, ["7"] = true, ["8"] = true }
function S.batchim(s)
    local last = S.lastChar(s)
    if not last then return false end
    local l, v, t = S.split(last)
    if l then return t ~= 0, t end
    if DIGIT_B[last] then return true end
    if last:find("^[%a]$") then return last:lower():find("[lmnr]") ~= nil end
    return false
end
