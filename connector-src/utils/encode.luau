-- Writes Lua values as short, exact text that is always valid UTF-8, within fixed limits.
local Encode = {}

local MaxDepth = 8
local MaxEntries = 1000
local MaxCharacters = 2000000
local LineWidth = 100
local Escapes = { ["\n"] = "\\n", ["\r"] = "\\r", ["\t"] = "\\t", ['"'] = '\\"', ["\\"] = "\\\\" }

local describe

local function escape(character)
    return Escapes[character] or string.format("\\x%02X", string.byte(character))
end

--// JSON cannot carry bytes that are not UTF-8, so they are written as \xNN \\--
function Encode.clean(text)
    local valid, bad = utf8.len(text)
    if valid then return text end

    local pieces, start = {}, 1
    while bad do
        table.insert(pieces, string.sub(text, start, bad - 1))
        table.insert(pieces, escape(string.sub(text, bad, bad)))
        start = bad + 1
        valid, bad = utf8.len(text, start)
    end
    table.insert(pieces, string.sub(text, start))
    return table.concat(pieces)
end

--// Returns the text cut between two characters, and a note about the rest \\--
function Encode.cut(text, limit)
    if #text <= limit then return text, "" end

    local last = limit
    while last > 0 and bit32.band(string.byte(text, last + 1), 0xC0) == 0x80 do last -= 1 end
    return string.sub(text, 1, last), "...(+" .. (#text - last) .. " bytes)"
end

local function quote(text, state)
    local shown, rest = Encode.cut(text, state.maxString)
    return '"' .. Encode.clean((string.gsub(shown, '[%c"\\]', escape))) .. '"' .. rest
end

local function toFloat(value)
    return (string.unpack("f", string.pack("f", value)))
end

local function number(value)
    if value ~= value then return "nan" end
    if math.abs(value) == math.huge then return if value > 0 then "math.huge" else "-math.huge" end
    if value % 1 == 0 and math.abs(value) < 2 ^ 63 then return string.format("%d", value) end
    if toFloat(value) ~= value then return string.format("%.14g", value) end

    -- Most Roblox properties are 32-bit floats; their further digits are noise.
    local short = string.format("%.7g", value)
    return if toFloat(tonumber(short)) == value then short else string.format("%.9g", value)
end

local function instance(value)
    local path = value:GetFullName()
    if value == game then
        path = "game"
    elseif not value:IsDescendantOf(game) then
        path ..= ", not in the game"
    end
    return "<" .. value.ClassName .. " " .. Encode.clean(path) .. ">"
end

local function cframe(value)
    local x, y, z = value:ToOrientation()
    local text = "CFrame(" .. number(value.X) .. ", " .. number(value.Y) .. ", " .. number(value.Z)
    local angles = {}
    for index, angle in { x, y, z } do angles[index] = number(math.round(math.deg(angle) * 100) / 100) end
    local rotation = table.concat(angles, ", ")
    return text .. (if rotation == "0, 0, 0" then ")" else "; degrees " .. rotation .. ")")
end

local function other(value, kind)
    if kind == "Instance" then return instance(value) end
    if kind == "CFrame" then return cframe(value) end
    if kind == "EnumItem" or kind == "Enum" then return tostring(value) end
    if kind == "thread" then return "<thread " .. coroutine.status(value) .. ">" end
    if kind == "buffer" then return "<buffer " .. buffer.len(value) .. " bytes>" end
    if kind == "function" then
        local source, line, name = debug.info(value, "sln")
        local place = if source == "[C]" then source else source .. ":" .. line
        return "<function " .. (if name and name ~= "" then name .. " " else "") .. Encode.clean(place) .. ">"
    end

    local text = string.gsub(tostring(value), "%-?%d+%.%d+[eE]?[%-+]?%d*", function(digits)
        return number(tonumber(digits) or 0)
    end)
    return kind .. "(" .. Encode.clean(text) .. ")"
end

local function compareKeys(left, right)
    local leftType, rightType = type(left), type(right)
    if leftType ~= rightType then return leftType < rightType end
    if leftType == "number" or leftType == "string" then return left < right end
    return tostring(left) < tostring(right)
end

--// Reads tables raw, so metamethods of the game never run \\--
local function encodeTable(value, state, depth)
    if state.open[value] then return "<cycle>" end
    if next(value) == nil then return "{}" end
    if depth >= MaxDepth then return "<table>" end
    state.open[value] = true

    local entries, keys, omitted = {}, {}, 0
    local length = rawlen(value)
    for index = 1, math.min(length, MaxEntries) do
        table.insert(entries, describe(rawget(value, index), state, depth + 1))
    end
    omitted = length - #entries
    for key in next, value do
        if type(key) == "number" and key % 1 == 0 and key >= 1 and key <= length then continue end
        if #entries + #keys < MaxEntries then
            table.insert(keys, key)
        else
            omitted += 1
        end
    end
    table.sort(keys, compareKeys)
    for _, key in keys do
        local name = if type(key) == "string" and string.find(key, "^[%a_][%w_]*$")
            then key
            else "[" .. describe(key, state, MaxDepth) .. "]"
        table.insert(entries, name .. " = " .. describe(rawget(value, key), state, depth + 1))
    end
    if omitted > 0 then table.insert(entries, "<" .. omitted .. " more>") end
    state.open[value] = nil

    local line = "{" .. table.concat(entries, ", ") .. "}"
    if #line <= LineWidth and not string.find(line, "\n", 1, true) then return line end
    return "{\n  " .. string.gsub(table.concat(entries, ",\n"), "\n", "\n  ") .. "\n}"
end

function describe(value, state, depth)
    if state.size > MaxCharacters then return "<cut>" end

    local kind = typeof(value)
    local text
    if kind == "table" then return encodeTable(value, state, depth) end
    if kind == "string" then
        text = quote(value, state)
    elseif kind == "number" then
        text = number(value)
    elseif kind == "nil" or kind == "boolean" then
        text = tostring(value)
    else
        local ok, result = pcall(other, value, kind)
        text = if ok then result else "<" .. kind .. ">"
    end
    state.size += #text
    return text
end

local function newState(maxString)
    return { maxString = maxString or 500, size = 0, open = {} }
end

function Encode.value(value, maxString)
    return describe(value, newState(maxString), 0)
end

--// The returned values of a call. A single text with line breaks is given as it is \\--
function Encode.values(values, maxString)
    local state = newState(maxString)
    if values.n == 0 then return "no value returned" end
    if values.n == 1 and type(values[1]) == "string" and string.find(values[1], "\n", 1, true) then
        local shown, rest = Encode.cut(values[1], state.maxString)
        return Encode.clean(shown) .. rest
    end

    local texts = {}
    for index = 1, values.n do texts[index] = describe(values[index], state, 0) end
    local line = table.concat(texts, ", ")
    return if #line <= LineWidth and not string.find(line, "\n", 1, true) then line else table.concat(texts, ",\n")
end

return Encode
