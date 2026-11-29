-- TwizTranslate shared helpers (text, UTF-8). Loaded first.
local _, NS = ...
local U = {}
NS.U = U

function U.split(s, sep)
    local t = {}
    for p in (s .. sep):gmatch("(.-)" .. sep) do t[#t + 1] = p end
    return t
end
function U.us(s) return (s:gsub("_", " ")) end

-- Latin-1 letters in UTF-8 are \195 + one byte; capitals are 32 below their small letters
function U.lower(s)
    s = s:lower()
    s = s:gsub("\195([\128-\150\152-\158])", function(b) return "\195" .. string.char(b:byte() + 32) end)
    s = s:gsub("\197\146", "\197\147") -- Œ -> œ
    -- Cyrillic: А-П -> а-п, Р-Я -> р-я, Ё -> ё
    s = s:gsub("\208([\144-\175])", function(b)
        local c = b:byte()
        if c <= 159 then return "\208" .. string.char(c + 32) end
        return "\209" .. string.char(c - 32)
    end)
    return (s:gsub("\208\129", "\209\145"))
end
function U.upperFirst(s)
    local b1, b2 = s:byte(1, 2)
    if b1 == 195 and b2 and b2 >= 160 and b2 <= 190 and b2 ~= 183 then
        return "\195" .. string.char(b2 - 32) .. s:sub(3)
    end
    if b1 == 208 and b2 and b2 >= 176 then return "\208" .. string.char(b2 - 32) .. s:sub(3) end -- а-п
    if b1 == 209 and b2 and b2 >= 128 and b2 <= 143 then return "\208" .. string.char(b2 + 32) .. s:sub(3) end -- р-я
    if b1 == 209 and b2 == 145 then return "\208\129" .. s:sub(3) end -- ё
    return s:sub(1, 1):upper() .. s:sub(2)
end
local STRIP = {
    ["à"] = "a", ["á"] = "a", ["â"] = "a", ["ã"] = "a", ["ä"] = "a", ["ç"] = "c", ["è"] = "e", ["é"] = "e", ["ê"] = "e", ["ë"] = "e",
    ["ì"] = "i", ["í"] = "i", ["î"] = "i", ["ï"] = "i", ["ò"] = "o", ["ó"] = "o", ["ô"] = "o", ["õ"] = "o", ["ö"] = "o",
    ["ù"] = "u", ["ú"] = "u", ["û"] = "u", ["ü"] = "u", ["ÿ"] = "y",
}
function U.strip(s) return (s:gsub("\195[\160-\191]", function(c) return STRIP[c] or c end)) end
-- Chinese characters (U+3400-9FFF) are 3-byte UTF-8 starting \227\144 - \233
function U.hasHan(s) return s:find("[\228-\233][\128-\191][\128-\191]") ~= nil or s:find("\227[\144-\191][\128-\191]") ~= nil end
-- Japanese kana (U+3040-30FF) and Korean hangul (U+1100-11FF, U+3130-318F, U+AC00-D7AF)
function U.hasKana(s) return s:find("\227[\129-\131][\128-\191]") ~= nil end
function U.hasHangul(s) return s:find("[\234-\237][\128-\191][\128-\191]") ~= nil or s:find("\227[\132-\134][\128-\191]") ~= nil or s:find("\225[\132-\135][\128-\191]") ~= nil end
-- Chinese = Chinese characters with no Japanese kana or Korean hangul in the line
function U.isChinese(s) return U.hasHan(s) and not U.hasKana(s) and not U.hasHangul(s) end
function U.hasCJK(s) return U.isChinese(s) end
-- Cyrillic letters (U+0400-04FF) are \208-\211 + one byte
function U.hasCyrillic(s) return s:find("[\208-\211][\128-\191]") ~= nil end
function U.isVowelStart(s)
    return s:find("^[aeiouhAEIOUH]") ~= nil or s:find("^\195[\160-\191]") ~= nil
end
