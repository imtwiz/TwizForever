-- Layout checker for the simulator: resolves recorded anchors into screen rectangles and
-- reports visible text that overlaps other text or controls, or runs outside its window.
-- Text width is estimated from the characters (colors stripped, |T icons ~12px).
local LC = {}

local SCREEN_W, SCREEN_H = 1920, 1080
local CHAR = { GameFontHighlightSmall = 5.6, GameFontNormalSmall = 5.6, GameFontDisableSmall = 5.6,
               GameFontNormal = 6.6, GameFontHighlight = 6.6, GameFontHighlightLarge = 8.2, GameFontNormalLarge = 8.2 }

local function Plain(t)
    t = tostring(t or "")
    local icons = 0
    t = t:gsub("|T.-|t", function() icons = icons + 1; return "" end)
    t = t:gsub("|A.-|a", function() icons = icons + 1; return "" end)
    t = t:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|H.-|h", ""):gsub("|h", "")
    return t, icons
end
LC.Plain = Plain

function LC.TextWidth(fs)
    local t, icons = Plain(fs.__text)
    local w = 0
    for line in (t .. "\n"):gmatch("(.-)\n") do w = math.max(w, #line) end
    return w * (CHAR[fs.__font or ""] or 5.6) + icons * 13
end

local function H(p) return p:find("LEFT") and "L" or p:find("RIGHT") and "R" or "C" end
local function V(p) return p:find("TOP") and "T" or p:find("BOTTOM") and "B" or "C" end

local cache
local function Rect(f, depth)
    if f == nil or f == UIParent then return { l = 0, r = SCREEN_W, t = SCREEN_H, b = 0 } end
    if cache[f] then return cache[f] end
    depth = (depth or 0) + 1
    if depth > 60 then return { l = 0, r = 0, t = 0, b = 0 } end
    cache[f] = { l = 0, r = 0, t = 0, b = 0 } -- guards against anchor loops
    local pts = f.__points or {}
    local parent = f.__parent
    local L, R, CX, T, B, CY
    for point, a in pairs(pts) do
        local rr = Rect(a.rel or parent, depth)
        local hx = H(a.relPoint) == "L" and rr.l or H(a.relPoint) == "R" and rr.r or (rr.l + rr.r) / 2
        local vy = V(a.relPoint) == "T" and rr.t or V(a.relPoint) == "B" and rr.b or (rr.t + rr.b) / 2
        hx, vy = hx + (a.x or 0), vy + (a.y or 0)
        local h, v = H(point), V(point)
        if h == "L" then L = hx elseif h == "R" then R = hx else CX = hx end
        if v == "T" then T = vy elseif v == "B" then B = vy else CY = vy end
    end
    local isText = f.__kind == "FontString"
    local w = (isText and not (L and R)) and ((f.__wset and f.__w) or LC.TextWidth(f)) or f.__w or 0
    if isText and f.__wset and not (L and R) then w = math.min(f.__w, LC.TextWidth(f)) end
    local h = isText and not (T and B) and 12 or f.__h or 0
    if not next(pts) then
        local pr = Rect(parent, depth); L, T = pr.l, pr.t
    end
    if L and not R then R = L + w elseif R and not L then L = R - w elseif not L and not R then
        local cx = CX or 0; L, R = cx - w / 2, cx + w / 2 end
    if T and not B then B = T - h elseif B and not T then T = B + h elseif not T and not B then
        local cy = CY or 0; T, B = cy + h / 2, cy - h / 2 end
    -- a text string never draws wider than its text (justified inside its box)
    if isText and L and R then
        local tw = LC.TextWidth(f)
        if tw < (R - L) then
            local j = f.__justH or "CENTER"
            if j == "LEFT" then R = L + tw elseif j == "RIGHT" then L = R - tw else local m = (L + R) / 2; L, R = m - tw / 2, m + tw / 2 end
        end
    end
    local r = { l = L, r = R, t = T, b = B }
    cache[f] = r
    return r
end

local function Visible(f, root)
    while f do
        if f.__shown == false then return false end
        if f == root then return true end
        f = f.__parent
    end
    return false
end
local function Under(f, root) while f do if f == root then return true end f = f.__parent end return false end
local function Ancestor(a, b) local p = b.__parent while p do if p == a then return true end p = p.__parent end return false end

-- name for reports: the closest field name a parent keeps it under, else its text
local function Label(f)
    local t = Plain(f.__text)
    if t == "" and f.__fs then t = Plain(f.__fs.__text) end
    if t == "" then for _, o in ipairs(SIM.allStubs) do if o.__parent == f and o.__kind == "FontString" and o.__text ~= "" then t = Plain(o.__text) break end end end
    local name
    local p = f.__parent
    if p then for k, v in pairs(p) do if v == f and type(k) == "string" and not k:find("^__") then name = k end end end
    local r = Rect(f)
    return (name or f.__kind) .. (t ~= "" and (' "' .. t:sub(1, 24) .. '"') or "") .. ("@%d,%d"):format(r.l - (LC.ox or 0), (LC.oy or 0) - r.t)
end
local function Path(f, root)
    local parts = {}
    local x = f
    while x and x ~= root and #parts < 4 do parts[#parts + 1] = Label(x); x = x.__parent end
    local out = {}
    for i = #parts, 1, -1 do out[#out + 1] = parts[i] end
    return table.concat(out, ".")
end

-- check everything visible under root; returns a list of problems
function LC.Check(root, all)
    cache = {}
    local rootR = Rect(root)
    LC.ox, LC.oy = rootR.l, rootR.t
    local texts, boxes = {}, {}
    for _, f in ipairs(all) do
        if f ~= root and Under(f, root) and Visible(f, root) then
            if f.__kind == "FontString" and Plain(f.__text):find("%S") then texts[#texts + 1] = f
            elseif f.__kind == "Button" or f.__kind == "EditBox" or f.__kind == "CheckButton" then boxes[#boxes + 1] = f end
        end
    end
    local problems = {}
    local function add(msg) problems[#problems + 1] = msg end
    local function overlap(a, b, slack)
        local ra, rb = Rect(a), Rect(b)
        local w = math.min(ra.r, rb.r) - math.max(ra.l, rb.l)
        local h = math.min(ra.t, rb.t) - math.max(ra.b, rb.b)
        return w > slack and h > slack, w, h
    end
    for i, a in ipairs(texts) do
        local ra = Rect(a)
        if ra.l < rootR.l - 1 or ra.r > rootR.r + 1 or ra.t > rootR.t + 1 or ra.b < rootR.b - 1 then
            add(("outside window: %s [%d..%d]"):format(Path(a, root), ra.l - rootR.l, ra.r - rootR.l))
        end
        for j = i + 1, #texts do
            local b = texts[j]
            local hit, w, h = overlap(a, b, 1)
            if hit then add(("text over text (%dx%d): %s  <->  %s"):format(w, h, Path(a, root), Path(b, root))) end
        end
        for _, b in ipairs(boxes) do
            if not Ancestor(b, a) then
                local rb = Rect(b)
                local inside = ra.l >= rb.l - 1 and ra.r <= rb.r + 1 and ra.t <= rb.t + 1 and ra.b >= rb.b - 1
                local hit, w, h = overlap(a, b, 1)
                if hit and not inside then add(("text over control (%dx%d): %s  <->  %s"):format(w, h, Path(a, root), Path(b, root))) end
            end
        end
    end
    for i, a in ipairs(boxes) do
        for j = i + 1, #boxes do
            local b = boxes[j]
            if not Ancestor(a, b) and not Ancestor(b, a) then
                local hit, w, h = overlap(a, b, 1)
                if hit then add(("control over control (%dx%d): %s  <->  %s"):format(w, h, Path(a, root), Path(b, root))) end
            end
        end
    end
    return problems
end

function LC.Rect(f) cache = {} return Rect(f) end
return LC
