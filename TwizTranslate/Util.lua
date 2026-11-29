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
    return (s:gsub("\197\146", "\197\147")) -- Œ -> œ
end
function U.upperFirst(s)
    local b1, b2 = s:byte(1, 2)
    if b1 == 195 and b2 and b2 >= 160 and b2 <= 190 and b2 ~= 183 then
        return "\195" .. string.char(b2 - 32) .. s:sub(3)
    end
    return s:sub(1, 1):upper() .. s:sub(2)
end
local STRIP = {
    ["à"] = "a", ["á"] = "a", ["â"] = "a", ["ã"] = "a", ["ä"] = "a", ["ç"] = "c", ["è"] = "e", ["é"] = "e", ["ê"] = "e", ["ë"] = "e",
    ["ì"] = "i", ["í"] = "i", ["î"] = "i", ["ï"] = "i", ["ò"] = "o", ["ó"] = "o", ["ô"] = "o", ["õ"] = "o", ["ö"] = "o",
    ["ù"] = "u", ["ú"] = "u", ["û"] = "u", ["ü"] = "u", ["ÿ"] = "y",
}
function U.strip(s) return (s:gsub("\195[\160-\191]", function(c) return STRIP[c] or c end)) end
-- Chinese/Japanese/Korean characters are 3-byte UTF-8 starting \227-\237
function U.hasCJK(s) return s:find("[\227-\237][\128-\191][\128-\191]") ~= nil end
function U.isVowelStart(s)
    return s:find("^[aeiouhAEIOUH]") ~= nil or s:find("^\195[\160-\191]") ~= nil
end
