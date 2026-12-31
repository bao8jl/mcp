local Encode = require("../connector-src/utils/encode")
local Console = require("../connector-src/utils/console")
local Timeline = require("../connector-src/utils/timeline")

local function same(actual, expected)
    assert(actual == expected, "expected\n" .. expected .. "\ngot\n" .. tostring(actual))
end
local function body(text) return (string.gsub(text, "^[^\n]*\n[^\n]*\n?", "")) end

local time = 100
local function clock() return time end
local function at(seconds) time = 100 + seconds end

-- Only changes are kept; a number that goes one way is one line, a state is a line each time.
local line = Timeline(clock)
line:Sample({ Money = 5, State = "Idle" })
same(line:Read({}), 'Recording for 0 s: 0 events.\nNow: Money = 5, State = "Idle"')
at(1) line:Sample({ Money = 5, State = "Idle" })
at(2) line:Sample({ Money = 10, State = "Idle" })
at(3) line:Sample({ Money = 30, State = "Attack" })
at(4) line:Sample({ Money = 20, State = "Idle" })
same(line:Read({}), 'Recording for 4 s: 4 events.\nNow: Money = 20, State = "Idle"\n2.0-3.0s Money: 5 -> 30 (2 changes)\n3.0s State: "Idle" -> "Attack"\n4.0s Money: 30 -> 20\n4.0s State: "Attack" -> "Idle"')

-- Something that happens in between splits the line, so the order of cause and effect stays.
at(0) line = Timeline(clock)
at(0) line:Sample({ Money = 0 })
at(1) line:Sample({ Money = 1 })
line:Add("-> Buy", '"Sword"')
at(2) line:Sample({ Money = 2 })
same(body(line:Read({})), '1.0s Money: 0 -> 1\n1.0s -> Buy: "Sword"\n2.0s Money: 1 -> 2')

-- A value that appears or goes away is a change too.
at(3) line:Sample({ Target = "Mob" })
assert(string.find(line:Read({}), "Money: 2 -> nil", 1, true) and string.find(line:Read({}), 'Target: nil -> "Mob"', 1, true))

-- Repeats become one line with a count, and a busy subject cannot fill the record.
at(0) line = Timeline(clock)
for index = 0, 9 do at(index) line:Add("error", "attempt to index nil") end
same(body(line:Read({})), "0.0-9.0s error: attempt to index nil (x10)")
at(0) line = Timeline(clock)
for index = 1, 50 do at(index / 100) line:Add("-> Move", tostring(index)) end
same(body(line:Read({})), "0.0s -> Move: 1\n0.0s -> Move: 2\n0.0s -> Move: 3\n0.0s -> Move: 4\n0.0-0.5s -> Move: 5 (x46, with other values)")
at(20) line:Add("-> Move", "51")
assert(string.find(line:Read({}), "20.0s -> Move: 51", 1, true))

-- A read can be narrowed by time and text; the newest lines win.
at(0) line = Timeline(clock)
for index = 1, 30 do at(index * 10) line:Add("text", "Wave " .. index) end
same(body(line:Read({ fromSeconds = 100, toSeconds = 115 })), "100.0s text: Wave 10\n110.0s text: Wave 11")
same(body(line:Read({ filter = "wave 3" })), "30.0s text: Wave 3\n300.0s text: Wave 30")
same(line:Read({ limit = 1 }), "Recording for 300 s: 30 events, the newest 1 of them.\nNow: nothing is sampled\n300.0s text: Wave 30")
for index = 1, 5000 do at(1000 + index * 10) line:Add("text", "More " .. index) end
assert(string.find(line:Read({ limit = 1 }), "5030 events, 3030 oldest dropped", 1, true), line:Read({ limit = 1 }))

-- The handler: runs in the background and collects everything on one line of time.
local waiting
task.wait = function() waiting = coroutine.running() return coroutine.yield() end
local function tick() local thread = waiting waiting = nil coroutine.resume(thread) end
local function Signal()
    local signal = { callbacks = {} }
    function signal:Connect(callback)
        self.callbacks[callback] = true
        return { Disconnect = function() self.callbacks[callback] = nil end }
    end
    function signal:Fire(...) for callback in self.callbacks do callback(...) end end
    return signal
end
local MessageOut, Added, shown = Signal(), Signal(), ""
local claimed
-- The workspace folder of the executor, which outlives the place.
local files = {}
function writefile(name, text) files[name] = text end
function readfile(name) return files[name] end
function isfile(name) return files[name] ~= nil end
function isfolder() return true end
function makefolder() end
local function Label(text, screen, class)
    return { IsFakeInstance = true, Name = "Label", Text = text, IsA = function(_, wanted) return wanted == "TextLabel" end, FindFirstAncestorWhichIsA = function()
        return if screen then { Name = screen, IsA = function(_, wanted) return wanted == (class or "ScreenGui") end } else nil
    end }
end
local env = { Money = 1 }
function getgenv() return env end
function setthreadidentity() end
local console = Console(os.clock)
print = console:Recorder("Output", function() end)
local bridge = { Callbacks = {} }
function bridge:BindToType(name, callback) self.Callbacks[name] = callback end
local register = require("../connector-src/bridge/handlers/record")
register({
    Console = console,
    Encode = Encode,
    LogService = { MessageOut = MessageOut },
    GuiService = { GetErrorMessage = function() return shown end },
    Activity = { Claim = function(_, force) claimed = force end, Own = function() end },
    Players = { LocalPlayer = { UserId = 7, FindFirstChildOfClass = function() return { DescendantAdded = Added } end } },
}, bridge)
local call = function(data) return bridge.Callbacks.record(data) end
local function fails(data, expected)
    local ok, message = pcall(call, data)
    assert(not ok and string.find(message, expected, 1, true), tostring(message))
end

fails({ operation = "read" }, "Nothing is recorded")
fails({ operation = "start", source = "return 5" }, "table of named values")
fails({ operation = "start", source = "return +" }, "mcp:1:")
assert(env.MCP_Recording == nil, "a start that fails leaves nothing behind")

local remote = { IsFakeInstance = true, Name = "Hit", GetFullName = function() return "ReplicatedStorage.Hit" end }
local other = { IsFakeInstance = true, Name = "Ping", GetFullName = function() return "ReplicatedStorage.Ping" end }
local hits, pings = { { Arguments = { "old", n = 1 } } }, {}
env.Cobalt = { shared = { Logs = { Outgoing = { { Instance = remote, Calls = hits }, { Instance = other, Calls = pings } }, Incoming = {} } } }
same(
    call({ operation = "start", source = "local E = getgenv() return function() if E.Broken then error('gone') end return { Money = E.Money } end", remotes = "hit" }),
    "Recording for 0 s: 0 events.\nNow: Money = 1"
)
table.insert(hits, { Arguments = { "Mob", 5, n = 2 }, IsExecutor = true })
table.insert(pings, { Arguments = { n = 0 } })
env.Money = 7
print("farm on")
MessageOut:Fire("broken line\nStack Begin\nStack End", { Name = "MessageError" })
MessageOut:Fire("just text", { Name = "MessageOutput" })
Added:Fire(Label("You got 6 Money", "Notes"))
-- What only counts, floats over the world or belongs to a tool is no news.
Added:Fire(Label("0:59", "Notes"))
Added:Fire(Label("12", "Notes"))
Added:Fire(Label("Zombie", "Tag", "BillboardGui"))
Added:Fire(Label("Loading", "RobloxGui"))
Added:Fire(Label("Nowhere"))
Added:Fire(Label("Hit x1", "Cobalt"))
Added:Fire({ IsFakeInstance = true, Name = "Frame", IsA = function() return false end })
shown = "Lost connection"
tick()
same(body((string.gsub(call({ operation = "read" }), "%d+%.%ds ", ""))), table.concat({
    "error: broken line",
    "print: farm on",
    '-> ReplicatedStorage.Hit: "Mob", 5 (by the executor)',
    "text Notes: You got 6 Money",
    "Roblox shows: Lost connection",
    "Money: 1 -> 7",
}, "\n"))

-- Code that fails later is an event, not the end of the recording.
env.Broken = true
tick()
assert(string.find(call({ operation = "read" }), "code: mcp:1: gone", 1, true), call({ operation = "read" }))
env.Broken, env.Money = nil, 9
local late = Label("", "Notes")
Added:Fire(Label("+50", "Notes"))
Added:Fire(late)
tick()
late.Text = "Filled later"
tick()
assert(string.find(call({ operation = "read" }), "text Notes: Filled later", 1, true))
assert(string.find(call({ operation = "read" }), "text Notes: +50", 1, true))
assert(string.find(call({ operation = "read" }), "Money: 7 -> 9", 1, true))

-- Something the recorder itself cannot read is shown, and the recording goes on.
Added:Fire({ IsFakeInstance = true, Name = "Odd", IsA = function(_, class) return class == "TextLabel" end, FindFirstAncestorWhichIsA = function() error("locked") end, Text = "x" })
tick()
env.Money = 11
tick()
assert(string.find(call({ operation = "read" }), "recorder: .*locked"), call({ operation = "read" }))
assert(string.find(call({ operation = "read" }), "Money: 9 -> 11", 1, true))

-- A stop ends every part; what was recorded stays readable, also for a connector that is loaded later.
assert(string.find(call({ operation = "stop" }), "^Stopped after 0 s: "))
assert(next(MessageOut.callbacks) == nil and next(Added.callbacks) == nil)
env.Money = 100
if waiting then tick() end
assert(waiting == nil, "the loop has ended")
assert(not string.find(call({ operation = "read" }), "100", 1, true))

-- The next place starts without a recording, and reads what the last one left behind.
env.MCP_Recording = nil
local kept = call({ operation = "read", filter = "money" })
assert(string.find(kept, "last recording", 1, true) and string.find(kept, "Money: 9 -> 11", 1, true) and not string.find(kept, "farm on", 1, true), kept)
assert(not string.find(call({ operation = "read", fromSeconds = 9999 }), "farm on", 1, true))

-- While it runs it is saved every 2 seconds, when something happened.
local realClock = os.clock
local clockTime = 5000
os.clock = function() return clockTime end
table.clear(files)
call({ operation = "start", ignore = "score" })
clockTime += 3
Added:Fire(Label("Round over", "Notes"))
Added:Fire(Label("Best score", "Notes"))
tick()
local saved = files[next(files)]
assert(saved and string.find(saved, "Round over", 1, true) and not string.find(saved, "Best score", 1, true), tostring(saved))
table.clear(files)
clockTime += 3
tick()
assert(next(files) == nil, "nothing new is not written again")

-- Traced functions keep working and name their caller; the hook goes away with the recording.
local hooked = {}
function hookfunction(target, replacement) hooked[target] = replacement return function(...) return "real", ... end end
function restorefunction(target) hooked[target] = nil end
local function Fire() end
env.Fire = Fire
fails({ operation = "start", trace = "return { Fire = 5 }" }, "Fire is a number")
call({ operation = "start", trace = "return { Fire = getgenv().Fire }" })
local first, second = hooked[Fire]("Rifle", 3)
assert(first == "real" and second == "Rifle", "the caller gets the real result")
pcall(hooked[Fire], "by pcall")
local traced = call({ operation = "stop" })
assert(string.find(traced, '"by pcall" from .+:%d+') and not string.find(traced, "[C]", 1, true), traced)
assert(string.find(traced, 'call Fire: "Rifle", 3 from .+:%d+'), traced)
assert(hooked[Fire] == nil)

-- A test switches the flags, records, and puts everything back that changed with them.
fails({ operation = "test", flags = { ["Auto Farm"] = true }, seconds = 1 }, "No script with a Library")
local flags, order = { ["Auto Farm"] = false, ["Auto Farm All"] = true, ["Mobs"] = { "Rat" } }, {}
-- The library shows its flags by name only, never as a list.
env.Library = { Flags = setmetatable({}, { __index = flags }), ConfigFlags = {} }
for flag in flags do
    env.Library.ConfigFlags[flag] = function(value)
        table.insert(order, flag)
        flags[flag] = value
        if flag == "Auto Farm" and value then flags["Auto Farm All"] = false end
    end
end
fails({ operation = "test", flags = { ["Auto Fram"] = true }, seconds = 1 }, "There is no flag Auto Fram")
local during
local realWait = task.wait
local steps = 0
task.wait = function(seconds)
    if (seconds or 0) == 0.2 then return realWait() end
    during = during or table.clone(flags)
    clockTime += seconds or 0
    return seconds or 0
end
local report = call({ operation = "test", flags = { ["Auto Farm"] = true, Mobs = { "Wolf" } }, seconds = 2, force = true })
assert(claimed == true)
assert(during["Auto Farm"] == true and during["Auto Farm All"] == false and during.Mobs[1] == "Wolf")
assert(order[1] == "Mobs" and order[2] == "Auto Farm", "options go first")
assert(flags["Auto Farm"] == false and flags["Auto Farm All"] == true and flags.Mobs[1] == "Rat")
assert(string.find(report, "^Stopped after 2 s") and string.find(report, "back as they were", 1, true), report)
during = nil
report = call({ operation = "test", flags = { ["Auto Farm"] = true }, seconds = 1, keep = true })
assert(flags["Auto Farm"] == true and string.find(report, "stay on", 1, true), report)
task.wait, os.clock = realWait, realClock
print("recorder tests passed")
