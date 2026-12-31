local Encode = require("../connector-src/utils/encode")
local Console = require("../connector-src/utils/console")
local Resolve = require("../connector-src/utils/resolve")

local Classes = { TextButton = { "GuiButton", "GuiObject" }, TextLabel = { "GuiObject" }, ProximityPrompt = {}, Folder = {}, Part = { "BasePart" }, RemoteEvent = {}, StringValue = { "ValueBase" } }
local function Object(class, name, properties, children)
    local self = properties or {}
    self.IsFakeInstance, self.ClassName, self.Name, self.Children = true, class, name, children or {}
    for _, child in self.Children do child.Parent = self end
    function self:GetChildren() return self.Children end
    function self:IsA(wanted) return wanted == class or table.find(Classes[class] or {}, wanted) ~= nil end
    function self:IsDescendantOf(ancestor) return ancestor == game or self.Parent ~= nil and (self.Parent == ancestor or self.Parent:IsDescendantOf(ancestor)) end
    function self:GetFullName() return if self.Parent and self.Parent ~= game then self.Parent:GetFullName() .. "." .. self.Name else self.Name end
    function self:FindFirstChildWhichIsA(wanted)
        for _, child in self.Children do if child:IsA(wanted) then return child end end
        return nil
    end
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

-- A character that a game can pull back, and a camera that sees only the first part.
local V = {}
V.__index = function(self, key) return if key == "Magnitude" then math.sqrt(self.X ^ 2 + self.Y ^ 2 + self.Z ^ 2) else nil end
V.__add = function(a, b) return Vector3.new(a.X + b.X, a.Y + b.Y, a.Z + b.Z) end
V.__sub = function(a, b) return Vector3.new(a.X - b.X, a.Y - b.Y, a.Z - b.Z) end
V.__mul = function(a, b) return Vector3.new(a.X * b, a.Y * b, a.Z * b) end
Enum = {
    PathStatus = { Success = "Success" }, PathWaypointAction = { Jump = "Jump" }, CameraType = { Scriptable = "Scriptable", Custom = "Custom" },
    KeyCode = { FromName = function(_, name) return if name ~= "Nope" then name else nil end },
}
Vector3 = { new = function(x, y, z) return setmetatable({ X = x, Y = y, Z = z }, V) end }
CFrame = { new = function(position) return { Position = position } end, lookAt = function(from) return { Position = from } end }
local Character = { Spot = Vector3.new(0, 0, 0) }
function Character:PivotTo(frame) self.Spot = self.Pull or frame.Position end
function Character:GetPivot() return { Position = self.Spot } end
function Character:FindFirstChildOfClass() return { Health = 100, MoveTo = function(_, spot) Character.Spot = spot end } end
for index, part in Parts do part.Position = Vector3.new(index, 0, 0) end
workspace = { CurrentCamera = { CameraType = "Follow", WorldToViewportPoint = function(_, spot) return Vector3.new(300, 200, 5), spot.X == 1 end } }
Instance = { new = function() return { Visible = true, Text = "Button", Destroy = function() end } end }
Button.Visible, Button.GetAttributes, Button.GetTags = true, function() return { Price = 5 } end, function() return { "Sale" } end

local sent = {}
local Activity = require("../connector-src/utils/activity")
local inputTime, focused, Began = 1000, true, nil
function isrbxactive() return focused end
local activity = Activity({
    InputBegan = { Connect = function(_, callback) Began = callback return { Disconnect = function() end } end },
    InputChanged = { Connect = function() return { Disconnect = function() end } end },
}, function() return inputTime end)
local bridge = { Callbacks = {} }
function bridge:BindToType(name, callback) self.Callbacks[name] = callback end
local context = {
    Encode = Encode,
    Console = console,
    Activity = activity,
    Resolve = Resolve,
    LogService = { GetLogHistory = function() return { { message = "game line", messageType = { Name = "MessageError" }, timestamp = os.clock() } } end },
    MarketplaceService = { GetProductInfo = function() error("HTTP 429") end },
    VirtualInputManager = {
        SendTextInputCharacterEvent = function(_, character)
            assert(Box.Focused and utf8.len(character) == 1)
            Box.Text ..= character
        end,
        SendMouseMoveEvent = function(_, x, y) table.insert(sent, `move {x} {y}`) end,
        SendMouseButtonEvent = function(_, x, y, button, down) table.insert(sent, `{if down then "down" else "up"} {button} {x} {y}`) end,
        SendMouseWheelEvent = function(_, x, y, up) table.insert(sent, `wheel {if up then "up" else "down"} {x} {y}`) end,
        SendKeyEvent = function(_, down, key) table.insert(sent, `{if down then "down" else "up"} {key}`) end,
    },
    GuiService = { GetGuiInset = function() return { X = 0, Y = 58 } end },
    ReflectionService = { GetPropertiesOfClass = function() return { { Name = "Visible" }, { Name = "Text" }, { Name = "Locked" } } end },
    PathfindingService = { CreatePath = function()
        return { Status = "NoPath", ComputeAsync = function() end }
    end },
    Players = { LocalPlayer = { Character = Character, PlayerGui = { GetGuiObjectsAtPosition = function() return getfenv().Under end } } },
    RobloxReplicatedStorage = { GetServerType = { InvokeServer = function() return "StandardServer" end } },
}
local registrars = {
    require("../connector-src/bridge/handlers/core"),
    require("../connector-src/bridge/handlers/instances"),
    require("../connector-src/bridge/handlers/input"),
    require("../connector-src/bridge/handlers/control"),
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
-- Setup code follows a script that ended well, unless the script says that it is there already.
output, fields = call("execute", { source = "print('main')", setup = "print('setup')" })
same(output .. " " .. fields.printed, "finished main\nsetup")
output, fields = call("execute", { source = "return 'already loaded'", setup = "print('setup')" })
same(output .. " " .. fields.printed, "already loaded ")
output, fields = call("execute", { source = "error('broken')", setup = "print('setup')" })
assert(output == "failed" and not string.find(fields.printed, "setup", 1, true))
output, fields = call("execute", { source = "print('main')", setup = "error('no config')" })
assert(output == "failed" and string.find(fields.error, "setup:1: no config", 1, true), fields.error)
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
local ok, message
local fired = {}
function firesignal(signal) table.insert(fired, signal) end
function getconnections(signal) return if signal == Button.Activated then { 1, 2 } else {} end
same(call("click-button", { path = "Shop.Buy" }), "Clicked Shop.Buy. Listeners: MouseButton1Down 0, MouseButton1Up 0, MouseButton1Click 0, Activated 2.")
assert(#fired == 4 and not table.find(fired, Button.MouseButton2Click))
same(call("click-button", { path = "Shop.Buy", action = "MouseButton2Click" }), "Clicked Shop.Buy. Listeners: MouseButton2Click 0. No script listens, so nothing happened.")

-- The mouse goes through the input of the game: at the middle of an object, or at a point, and is always let go.
Button.AbsolutePosition, Button.AbsoluteSize = { X = 10, Y = 20 }, { X = 100, Y = 40 }
local function mouse(data)
    table.clear(sent)
    data.holdSeconds = 0
    local ok, text = pcall(call, "mouse", data)
    return text .. " | " .. table.concat(sent, ", ")
end
getfenv().Under = { Button }
same(mouse({ action = "click", at = "Shop.Buy" }), "click at Shop.Buy (60, 98). | move 60 98, down 0 60 98, up 0 60 98")
same(mouse({ action = "click", right = true, at = "5, 7.5" }), "click at 5, 7.5. | move 5 7.5, down 1 5 7.5, up 1 5 7.5")
same(mouse({ action = "scroll", at = "5, 7", amount = -2 }), "scroll at 5, 7. | move 5 7, wheel down 5 7, wheel down 5 7")
same(mouse({ action = "drag", at = "Shop.Buy", to = "160, 98" }):gsub("move 70 98.*move 150 98", "..."), "drag from Shop.Buy (60, 98) to 160, 98. | move 60 98, down 0 60 98, ..., move 160 98, up 0 160 98")
same(mouse({ action = "drag", at = "5, 7" }), "A drag needs to. | ")
same(mouse({ action = "down", at = "5, 7" }), "down at 5, 7. | move 5 7, down 0 5 7")
same(mouse({ action = "click", at = "Map.Part1" }), "click at Map.Part1 (300, 200). | move 300 200, down 0 300 200, up 0 300 200")
same(mouse({ action = "click", at = "Map.Part2" }), "Map.Part2 is not in view. Turn the camera to it first. | ")
getfenv().Under = { Object("TextLabel", "Note"), Object("TextLabel", "Cover", { Active = true }), Button }
same(mouse({ action = "move", at = "Shop.Buy" }), "move at Shop.Buy (60, 98). Cover [TextLabel] lies over it and may catch it. | move 60 98")
getfenv().Under = {}
same(mouse({ action = "click", at = "Shop.Buy" }), "Shop.Buy is not on the screen: it is hidden, or outside. | ")

table.clear(sent)
same(call("keyboard", { action = "press", keys = { "LeftShift", "W" }, holdSeconds = 0 }), "press: LeftShift + W.")
same(table.concat(sent, ", "), "down LeftShift, down W, up W, up LeftShift")
table.clear(sent)
call("keyboard", { action = "up", keys = { "W" } })
same(table.concat(sent, ", "), "up W")
ok, message = pcall(call, "keyboard", { action = "press", keys = { "W", "Nope" }, holdSeconds = 0 })
assert(not ok and #sent == 1, message)

-- A teleport says where the character is afterwards, so a game that pulls it back is seen.
same(call("move-character", { to = "1, 2, 3", how = "teleport" }), "Teleported. The character is at 1, 2, 3, 0 studs from there.")
Character.Pull = Vector3.new(1, 2, 13)
same(call("move-character", { to = "1, 2, 3", how = "teleport" }), "Teleported. The character is at 1, 2, 13, 10 studs from there.")
Character.Pull = nil
same(call("move-character", { to = "1, 2, 43", how = "walk", timeoutSeconds = 5 }), "Arrived. The character is at 1, 2, 43, 0 studs from there.")

-- A game with its own movement ignores MoveTo, so the keys are held that lead there as the camera looks.
local Humanoid = { Health = 100, MoveTo = function() end }
function Character:FindFirstChildOfClass() return Humanoid end
Character.Spot = Vector3.new(0, 0, 0)
workspace.CurrentCamera.CFrame = { LookVector = { X = 1, Y = 0, Z = 0 }, RightVector = { X = 0, Y = 0, Z = 1 } }
local down, held = {}, {}
local SendKeyEvent = context.VirtualInputManager.SendKeyEvent
context.VirtualInputManager.SendKeyEvent = function(_, isDown, key) down[key] = isDown or nil if isDown then held[key] = true end end
local realWait, realClock, moved = task.wait, os.clock, 0
os.clock = function() return moved end
task.wait = function(seconds)
    moved += seconds or 0
    local step = (if down.W then 1 else 0) - (if down.S then 1 else 0)
    local side = (if down.D then 1 else 0) - (if down.A then 1 else 0)
    Character.Spot += Vector3.new(step * 2, 0, side * 2)
    return seconds
end
same(call("move-character", { to = "40, 0, 0", how = "keys", timeoutSeconds = 30 }):match("^Arrived with the movement keys%."), "Arrived with the movement keys.")
assert(held.W and not held.S and not held.A and not held.D and next(down) == nil, "only W, and let go")
table.clear(held)
Character.Spot = Vector3.new(0, 0, 0)
same(call("move-character", { to = "-40, 0, 40", how = "walk", timeoutSeconds = 30 }):match("^Arrived with the movement keys%."), "Arrived with the movement keys.")
assert(held.S and held.D and next(down) == nil)
task.wait = function(seconds) moved += seconds or 0 return seconds end
Character.Spot = Vector3.new(0, 0, 0)
same(call("move-character", { to = "40, 0, 0", how = "keys", timeoutSeconds = 30 }):match("^Stuck: something is in the way%."), "Stuck: something is in the way.")
assert(next(down) == nil)
task.wait, os.clock, context.VirtualInputManager.SendKeyEvent = realWait, realClock, SendKeyEvent

-- Nothing takes the controls from someone who is playing, unless it is asked for.
same(call("activity", {}), "none")
Began()
same(call("activity", {}), "none")
inputTime += 60
focused = false
Began()
same(call("activity", {}), "none")
focused = true
Began()
inputTime += 4
same(call("activity", {}), "4")
for _, name in { "mouse", "keyboard", "move-character", "camera" } do
    ok, message = pcall(call, name, { action = "press", keys = { "W" }, holdSeconds = 0, at = "5, 7, 5", to = "1, 2, 3", how = "teleport", distance = 5 })
    assert(not ok and string.find(message, "4 s ago", 1, true), name .. ": " .. tostring(message))
end
same(call("keyboard", { action = "press", keys = { "W" }, holdSeconds = 0, force = true }), "press: W.")
inputTime += 20
same(call("keyboard", { action = "press", keys = { "W" }, holdSeconds = 0 }), "press: W.")
Began()
same(call("activity", {}), "24")

-- The camera goes back to the kind that the game had, also after two looks.
same(call("camera", { at = "0, 0, 0", from = "0, 5, 0" }):match("^The camera looks at"), "The camera looks at")
call("camera", { at = "Map.Part1", distance = 20 })
assert(workspace.CurrentCamera.CameraType == "Scriptable")
same(call("camera", {}), "The camera is back with the game.")
same(workspace.CurrentCamera.CameraType, "Follow")

local used
function fireproximityprompt(prompt) used = prompt end
local Gate = Object("Folder", "Gate", nil, { Object("ProximityPrompt", "Prompt") })
Gate.Parent = game
table.insert(game.Children, Gate)
same(call("interact", { path = "Gate" }), "Used Gate.Prompt [ProximityPrompt].")
assert(used.Name == "Prompt")
ok, message = pcall(call, "interact", { path = "Shop.Buy" })
same(message, "Shop.Buy holds no ProximityPrompt, ClickDetector or touch part.")
table.remove(game.Children)

-- Only what differs from a new instance is shown, unless all is asked for.
same(call("inspect-instance", { path = "Shop.Buy" }), 'Shop.Buy [TextButton]\nText = "Buy\\nnow"\nAttributes:\nPrice = 5\nTags: Sale')
same(call("inspect-instance", { path = "Shop.Buy", filter = "visible" }), "Shop.Buy [TextButton]\nVisible = true")
same(call("inspect-instance", { path = "Shop.Buy", filter = "zzz" }), "Shop.Buy [TextButton]\nNo property or attribute has 'zzz' in its name.")

-- Text is set, or typed letter by letter into the box and nowhere else.
getfenv().Box = Box
same(call("type-text-box", { path = "Box", text = "Ánh", enter = true }), 'Typed into Menu.Name. Its text is now "Ánh".')
assert(Box.Entered == true and not Box.Focused)
same(call("type-text-box", { path = "Box", text = " 5é", useKeyPress = true }), 'Typed into Menu.Name. Its text is now "Ánh 5é".')
assert(Box.Entered == false)
ok, message = pcall(call, "type-text-box", { path = "Shop.Buy", text = "x" })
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
