local Console = require("../connector-src/utils/console")

local now = 1000
local console = Console(function() return now end)
local shown = {}
local record = console:Recorder("Output", function(...) table.insert(shown, table.pack(...)) end)

-- The line still reaches the console of the executor, and the values in it stay as they were.
record("round", 5, nil, true)
assert(#shown == 1 and shown[1].n == 4 and shown[1][2] == 5)
assert(console:Since(0) == "round 5 nil true")
local mark = console.count
assert(console:Since(mark) == "")
record("second")
console:Recorder("Warning", function() end)("third")
assert(console:Since(mark) == "second\nthird")

local function entry(kind, message, timestamp)
    return { message = message, messageType = { Name = "Message" .. kind }, timestamp = timestamp }
end
local function report(expected, history, options)
    local text = console:Report(history, options)
    assert(text == expected, "expected\n" .. expected .. "\ngot\n" .. text)
end

-- Both sources in one list, newest first, the same line only once.
now = 1100
local history = { entry("Error", "Shop:5: nil", 1010), entry("Warning", "Infinite yield", 1020), entry("Error", "Shop:5: nil", 1095.4) }
report(
    "4 of 5 lines, newest first (6 with repeats):\n[Error x2, 5s ago] Shop:5: nil\n[Warning, 80s ago] Infinite yield\n[Warning, 100s ago] third\n[Output, 100s ago] second",
    history,
    { limit = 4 }
)
report("1 of 1 lines (2 with repeats):\n[Error x2, 5s ago] Shop:5: nil", history, { limit = 10, level = "Error" })
report("1 of 1 lines:\n[Error, 5s ago] Shop:5: nil", history, { limit = 10, sinceSeconds = 30 })
report("1 of 1 lines:\n[Output, 100s ago] round 5 nil true", history, { limit = 10, filter = "round 5" })
report(
    "2 of 2 lines, newest first:\n[Error, 0s ago] a\n    Stack Begin\n    Script 'x', Line 1\n    Stack End\n[Error, 5s ago] mcp:1: b",
    { entry("Error", "mcp:1: b\n\n    Stack Begin\n    Stack End", 1095), entry("Error", "a\n    Stack Begin\n    Script 'x', Line 1\n    Stack End", 1100) },
    { limit = 10, level = "Error" }
)
report("0 lines.", history, { limit = 10, filter = "nothing like this" })
report("6 lines: 2 Error, 2 Output, 2 Warning.", history, { limit = 10, summaryOnly = true })
report("2 of 2 lines, oldest first:\n[Output, 100s ago] round 5 nil true\n[Output, 100s ago] second", {}, { limit = 10, level = "Output", oldestFirst = true })

-- Long lines are cut and old lines are dropped.
record(string.rep("x", 700))
assert(string.find(console:Report({}, { limit = 1 }), "...(+200 bytes)", 1, true))
for index = 1, 600 do record("line " .. index) end
assert(string.find(console:Report({}, { limit = 200, summaryOnly = true }), "500 lines", 1, true))
assert(not string.find(console:Since(0), "line 100\n", 1, true))
print("connector console tests passed")
