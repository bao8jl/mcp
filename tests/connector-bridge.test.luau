local Encode = require("../connector-src/utils/encode")

-- JSON stays a table here; only what the bridge does with it is tested.
local HttpService = {
    JSONEncode = function(_, value) return value end,
    JSONDecode = function(_, value) return value end,
    UrlEncode = function(_, value) return value end,
}
local shownError = ""
local GuiService = { GetErrorMessage = function() return shownError end }
local serverIsOn, order, answers, commands = true, {}, {}, {}
function request(options)
    local path = string.match(options.Url, "^http://core(/[%w%-/]*)")
    if not serverIsOn then error("HttpError: ConnectFail") end
    if path == "/api/server-info" then return { StatusCode = 200, Body = "{}" } end
    table.insert(order, path)
    if path == "/register" then return { StatusCode = 200, Body = { clientId = "client-1" } } end
    if path == "/poll" then
        local batch = commands
        commands = {}
        return if #batch > 0 then { StatusCode = 200, Body = batch } else { StatusCode = 404 }
    end
    table.insert(answers, options.Body)
    return { StatusCode = 200 }
end

local client = require("../connector-src/bridge/client")({
    HttpService = HttpService,
    GuiService = GuiService,
    BridgeURL = "core",
    WebSocketAvailable = false,
    GetRegistrationInfo = function() return {} end,
    Encode = Encode,
})
local function bind(bridge)
    table.insert(order, "bind")
    bridge:BindToType("text", function() return "caf\195", { printed = "line" } end)
    bridge:BindToType("table", function() return { status = "loaded" } end)
    bridge:BindToType("nothing", function() end)
    bridge:BindToType("broken", function() error("it failed", 0) end)
end

-- Commands that wait for the client on its first poll are all answered.
for _, name in { "text", "table", "nothing", "broken", "from-the-future" } do table.insert(commands, { id = name, type = name }) end
local bridge = client.CreateBridge(bind)
assert(table.concat(order, " ", 1, 3) == "bind /register /poll", table.concat(order, " "))
assert(bridge.ClientId == "client-1" and #answers == 5)
local byId = {}
for _, answer in answers do byId[answer.id] = answer end
assert(byId.text.output == "caf\\xC3" and byId.text.printed == "line" and byId.text.gameError == nil)
assert(byId.table.output == '{status = "loaded"}')
assert(byId.nothing.output == "nil")
assert(byId.broken.error == "it failed" and byId.broken.output == nil)
assert(string.find(byId["from-the-future"].error, "does not know 'from-the-future'", 1, true))

-- A message on the screen of the game, such as a kick, comes with every answer.
shownError = "You were kicked"
assert(bridge:HandleMessage({ id = "1", type = "text" }).gameError == "You were kicked")

serverIsOn = false
local ok, message = pcall(client.CreateBridge, bind)
assert(not ok and string.find(message, "The server is off", 1, true), message)
print("connector bridge tests passed")
