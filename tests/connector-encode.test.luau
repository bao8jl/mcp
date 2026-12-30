local Encode = require("../connector-src/utils/encode")

local function shows(expected, ...)
    local text = Encode.values(table.pack(...), 40)
    assert(text == expected, "expected " .. expected .. "\ngot      " .. text)
end

-- Numbers keep every digit that means something.
shows("113191753203169", 113191753203169)
shows("-5, 0, 9007199254740992", -5, 0, 2 ^ 53)
shows("16.1, 0.1, 1234567.5", string.unpack("f", string.pack("f", 16.1)), 0.1, 1234567.5)
shows("1798646941.767, 1e+300", 1798646941.767, 1e300)
shows("math.huge, -math.huge, nan", math.huge, -math.huge, 0 / 0)

-- Strings stay readable and are always valid UTF-8.
shows('"Chào bạn"', "Chào bạn")
shows([["a\"b\\c\t"]], 'a"b\\c\t')
shows([["oops \xC8", "\x01"]], "oops \200", "\1")
shows('"' .. string.rep("a", 39) .. '"...(+4 bytes)', string.rep("a", 39) .. "ếa")
shows("first\nsecond \\xC8", "first\nsecond \200")
shows([["first\nsecond", 1]], "first\nsecond", 1)

-- Values of one call.
shows("no value returned")
shows("nil", nil)
shows("1, nil, true", 1, nil, true)

-- Tables: lists without keys, other keys sorted.
shows("{}", {})
shows("{1, 2, a = 1, [\"b c\"] = {true}}", { 1, 2, a = 1, ["b c"] = { true } })
shows("{[0] = 1, [10] = 2, x = 3}", { [0] = 1, [10] = 2, x = 3 })
local cycle = { name = "loop" }
cycle.self = cycle
shows('{name = "loop", self = <cycle>}', cycle)
local shared = { 1 }
shows("{{1}, {1}}", { shared, shared })
shows('{class = "x"}', setmetatable({ class = "x" }, { __len = error, __tostring = error, __index = error, __iter = error }))

-- Long tables get one entry per line.
local rows = Encode.values(table.pack({ { name = string.rep("a", 38) }, { name = string.rep("b", 38), n = { 1 } } }), 40)
assert(rows == '{\n  {name = "' .. string.rep("a", 38) .. '"},\n  {n = {1}, name = "' .. string.rep("b", 38) .. '"}\n}', rows)

-- Limits hold whatever is returned.
local deep = {}
local inner = deep
for _ = 1, 20 do
    inner.next = {}
    inner = inner.next
end
assert(select(2, string.gsub(Encode.values(table.pack(deep)), "next", "")) == 8)
local list, map = table.create(1500, 1), {}
for index = 1, 1500 do map["key" .. index] = index end
assert(string.find(Encode.values(table.pack(list)), "<500 more>", 1, true))
assert(string.find(Encode.values(table.pack(map)), "<500 more>", 1, true))
local huge = {}
for index = 1, 1000 do huge[index] = table.create(1000, string.rep("x", 100)) end
local started = os.clock()
assert(#Encode.values(table.pack(huge)) < 5000000)
assert(os.clock() - started < 3, "a huge table must not block the game")

-- Everything that is not data is named.
local function Named() end
assert(string.match(Encode.values(table.pack(Named)), "^<function Named .-:%d+>$"))
assert(Encode.values(table.pack(print)) == "<function print [C]>")
assert(Encode.values(table.pack(coroutine.create(Named))) == "<thread suspended>")
assert(Encode.values(table.pack(buffer.create(12))) == "<buffer 12 bytes>")
assert(string.match(Encode.values(table.pack(newproxy(true))), "^userdata"))

assert(Encode.clean("ok ế\n\200\0") == "ok ế\n\\xC8\0")
print("connector encoder tests passed")
