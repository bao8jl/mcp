local Encode = require("../connector-src/utils/encode")
local Console = require("../connector-src/utils/console")
local Resolve = require("../connector-src/utils/resolve")

local Classes = { TextButton = { "GuiButton" }, TextLabel = {}, Folder = {}, Part = { "BasePart" }, RemoteEvent = {}, StringValue = { "ValueBase" } }
local function Object(class, name, properties, children)
    local self = properties or {}
    self.IsFakeInstance, self.ClassName, self.Name, self.Children = true, class, name, children or {}
    for _, child in self.Children do child.Parent = self end
    function self:GetChildren() return self.Children end
    function self:IsA(wanted) return wanted == class or table.find(Classes[class] or {}, wanted) ~= nil end
    function self:IsDescendantOf() return true end
    function self:GetFullName() return if self.Parent and self.Parent ~= game then self.Parent:GetFullName() .. "." .. self.Name else self.Name end
    function self:QueryDescendants(selector)
        local found = {}
        local function walk(parent)
            for _, child in parent.Children do
                if child.ClassName == selector then table.insert(found, child) end
                walk(child)
            end
        end
        walk(self)
        return found
    end
    return self
end

local Button = Object("TextButton", "Buy", { Text = "Buy\nnow", MouseButton1Down = {}, MouseButton1Up = {}, MouseButton1Click = {}, Activated = {}, MouseButton2Click = {} })
local Box = Object("TextBox", "Name", { Text = "old" })
function Box:CaptureFocus() self.Focused = true end
function Box:ReleaseFocus(enter) self.Focused, self.Entered = false, enter end
local Parts = {}
for index = 1, 5 do Parts[index] = Object("Part", "Part" .. index) end
game = Object("DataModel", "Game", { PlaceId = 113191753203169, GameId = 5, PlaceVersion = 7, JobId = "job" }, {
    Object("Folder", "Shop", nil, { Button, Object("TextLabel", "Price", { Text = "5" }), Object("Folder", "Empty") }),
    Object("Folder", "Map", nil, Parts),
    Object("StringValue", "Mode", { Value = "Easy" }),
})
Object("Folder", "Menu", nil, { Box }).Parent = game

-- The shim keeps game local to this file; code that is loaded from text needs the global.
getfenv().game = game

local console = Console(os.clock)
print = console:Recorder("Output", function() end)
local identity
function setthreadidentity(level) identity = level end

local bridge = { Callbacks = {} }
function bridge:BindToType(name, callback) self.Callbacks[name] = callback end
local context = {
    Encode = Encode,
    Console = console,
    Resolve = Resolve,
    LogService = { GetLogHistory = function() return { { message = "game line", messageType = { Name = "MessageError" }, timestamp = os.clock() } } end },
    MarketplaceService = { GetProductInfo = function() error("HTTP 429") end },
    VirtualInputManager = {
        SendTextInputCharacterEvent = function(_, character)
            assert(Box.Focused and utf8.len(character) == 1)
            Box.Text ..= character
        end,
    },
    RobloxReplicatedStorage = { GetServerType = { InvokeServer = function() return "StandardServer" end } },
}
local registrars = {
    require("../connector-src/bridge/handlers/core"),
    require("../connector-src/bridge/handlers/instances"),
    require("../connector-src/bridge/handlers/input"),
    require("../connector-src/bridge/handlers/remote-spy"),
}
for _, register in registrars do register(context, bridge) end
local call = function(name, data) return bridge.Callbacks[name](data) end
local function same(actual, expected)
    assert(actual == expected, "expected\n" .. expected .. "\ngot\n" .. tostring(actual))
end

-- Printed lines come back with the result.
local output, fields = call("execute", { source = "print('one', 2) print('three')" })
assert(output == "finished" and fields.printed == "one 2\nthree" and fields.error == nil)
output, fields = call("execute", { source = "print('before') error('broken')", label = "C:\\x\\Shop.lua" })
assert(output == "failed" and string.find(fields.printed, "^before") and string.find(fields.error, "^Shop%.lua:1: broken"), fields.error)
assert(not string.find(fields.error, "bundle", 1, true), "the trace ends with the code itself: " .. fields.error)
output, fields = call("get-data-by-code", { source = "print('seen') return 113191753203169, 'x'" })
assert(output == '113191753203169, "x"' and fields.printed == "seen")
getfenv().level = function() return identity end
assert(call("get-data-by-code", { source = "return level()", threadContext = 2 }) == "2" and identity == 8)
assert(string.find(call("get-console-output", { limit = 10, level = "Error" }), "game line", 1, true))
assert(string.find(call("get-console-output", { limit = 10, filter = "three" }), "Output, 0s ago] three", 1, true))

-- Paths work as they are shown, and results are short lines.
same(call("search-instances", { root = "game", selector = "TextButton" }), '1 found:\nShop.Buy [TextButton] Text = "Buy\\nnow"')
same(call("search-instances", { root = "Map", selector = "Part", limit = 2 }), "5 found, the first 2:\nMap.Part1 [Part]\nMap.Part2 [Part]")
same(call("search-instances", { root = "game", selector = "StringValue" }), '1 found:\nMode [StringValue] Value = "Easy"')
same(call("search-instances", { root = "game", selector = "Decal" }), "0 found.")
same(
    call("get-descendants-tree", { root = "game", maxDepth = 2, maxChildren = 3 }),
    "Game [DataModel] 3\n  Shop [Folder] 3\n    Buy [TextButton]\n    Price [TextLabel]\n    Empty [Folder]\n  Map [Folder] 5\n    Part1 [Part]\n    Part2 [Part]\n    Part3 [Part]\n    ... 2 more\n  Mode [StringValue]"
)
same(call("get-descendants-tree", { root = "Shop", maxDepth = 1, classFilter = "" }), "Shop [Folder] 3\n  Buy [TextButton]\n  Price [TextLabel]\n  Empty [Folder]")
same(call("get-descendants-tree", { root = "game", maxDepth = 2, classFilter = "GuiButton" }), "Game [DataModel] 3\n  Shop [Folder] 3\n    Buy [TextButton]")
same(call("get-descendants-tree", { root = "game", maxDepth = 2, summaryOnly = true }), "Game [DataModel] 3\n11 below it down to depth 2: Part 5, Folder 3, StringValue 1, TextButton 1, TextLabel 1")

-- One part that fails does not take the others with it.
local info = call("get-game-info", {})
assert(string.find(info, "PlaceId = 113191753203169", 1, true) and string.find(info, "HTTP 429", 1, true), info)
assert(string.find(info, 'ServerType = "StandardServer"', 1, true), info)

-- A click is the left button only, and says whether anything listens.
local fired = {}
function firesignal(signal) table.insert(fired, signal) end
function getconnections(signal) return if signal == Button.Activated then { 1, 2 } else {} end
same(call("click-button", { path = "Shop.Buy" }), "Clicked Shop.Buy. Listeners: MouseButton1Down 0, MouseButton1Up 0, MouseButton1Click 0, Activated 2.")
assert(#fired == 4 and not table.find(fired, Button.MouseButton2Click))
same(call("click-button", { path = "Shop.Buy", action = "MouseButton2Click" }), "Clicked Shop.Buy. Listeners: MouseButton2Click 0. No script listens, so nothing happened.")

-- Text is set, or typed letter by letter into the box and nowhere else.
getfenv().Box = Box
same(call("type-text-box", { path = "Box", text = "Ánh", enter = true }), 'Typed into Menu.Name. Its text is now "Ánh".')
assert(Box.Entered == true and not Box.Focused)
same(call("type-text-box", { path = "Box", text = " 5é", useKeyPress = true }), 'Typed into Menu.Name. Its text is now "Ánh 5é".')
assert(Box.Entered == false)
local ok, message = pcall(call, "type-text-box", { path = "Shop.Buy", text = "x" })
assert(not ok)
same(message, "Shop.Buy is a TextButton, not a TextBox.")

-- The busiest remotes come first, also when there are more than the limit.
local logs = {}
for index = 1, 30 do
    local calls = {}
    for number = 1, index do calls[number] = { Arguments = { "a", number, n = 2 }, Line = 12, Origin = Button } end
    logs[index] = { Instance = Object("RemoteEvent", "Remote" .. index), Calls = calls, Blocked = index == 30, Method = "FireServer" }
    logs[index].Block = function(log) log.Blocked = not log.Blocked end
end
local spy = { shared = { Logs = { Outgoing = logs, Incoming = {} } } }
function getgenv() return { Cobalt = spy } end
same(
    call("remote-spy", { operation = "list", limit = 2, summaryOnly = true, direction = "Both" }),
    "30 found, the 2 with most calls:\nOutgoing Remote30 [RemoteEvent] FireServer x30, blocked\nOutgoing Remote29 [RemoteEvent] FireServer x29"
)
same(
    call("remote-spy", { operation = "list", limit = 5, nameFilter = "remote2", maxCallsPerRemote = 1, direction = "Outgoing" }):match("^(.-\n.-\n.-)\n"),
    '11 found, the 5 with most calls:\nOutgoing Remote29 [RemoteEvent] FireServer x29\n  29. from Shop.Buy:12: "a", 29'
)
for _, operation in { "block", "block", "unblock" } do
    local wanted = tostring(operation == "block")
    same(call("remote-spy", { operation = operation, remoteName = "Remote3", direction = "Outgoing" }), "Blocked = " .. wanted .. " for Remote3")
    assert(tostring(logs[3].Blocked) == wanted and logs[30].Blocked)
end
same(call("remote-spy", { operation = "status" }), "Cobalt is loaded. Outgoing remotes: 30, incoming remotes: 0.")
ok, message = pcall(call, "remote-spy", { operation = "ignore", remoteName = "Nope", direction = "Incoming" })
same(message, "No remote 'Nope' in the Incoming logs. It has to be logged at least once.")

-- Only a lost connection or a closed server is rejoined, never a kick.
local teleported
context.TeleportService = { Teleport = function(_, place) teleported = place end }
context.Players = { LocalPlayer = {} }
context.GuiService = { GetErrorMessage = function() return "The message" end }
local function shows(name, value) context.GuiService.GetErrorCode = function() return { Name = name, Value = value } end end
for _, case in {
    { "OK", 0, "still connected" }, { "DisconnectLuaKick", 267, '"The message" (DisconnectLuaKick)' },
    { "DisconnectOnRemoteSysStats", 268, "tell the user" }, { "DisconnectDuplicatePlayer", 264, "tell the user" },
    { "DisconnectModeratedGame", 287, "tell the user" }, { "SomethingNew", 999, "tell the user" }, { "PlacelaunchCreatorBan", 600, "tell the user" },
} do
    shows(case[1], case[2])
    ok, message = pcall(call, "rejoin", {})
    assert(not ok and string.find(message, case[3], 1, true) and teleported == nil, tostring(message))
end
for value, name in { [277] = "DisconnectConnectionLost", [278] = "DisconnectIdle", [288] = "ServerShutdown", [1025] = "DisconnectTransportIoError" } do
    teleported = nil
    shows(name, value)
    same(call("rejoin", {}), '"The message" (' .. name .. ")")
    assert(teleported == game.PlaceId)
end
print("connector handler tests passed")
