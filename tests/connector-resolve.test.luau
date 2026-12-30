local Resolve = require("../connector-src/utils/resolve")

local function Object(name, children)
    local self = { IsFakeInstance = true, Name = name, Children = children or {} }
    for _, child in self.Children do child.Parent = self end
    function self:GetChildren() return self.Children end
    function self:GetFullName() return if self.Parent and self.Parent ~= game then self.Parent:GetFullName() .. "." .. self.Name else self.Name end
    return self
end

local Button = Object("Buy.Now")
local Second = Object("Deep")
game = Object("Game", {
    Object("Players", { Object("some_player", { Object("PlayerGui", { Object("Main Menu", { Button }) }) }) }),
    Object("Run Service"),
    Object("Workspace", { Object("Map"), Object("Map", { Second }), Object("Model (1)") }),
})

-- Paths as GetFullName writes them, with dots, spaces and equal names.
assert(Resolve("Players.some_player.PlayerGui.Main Menu.Buy.Now") == Button)
assert(Resolve("game.Workspace.Map.Deep") == Second)
assert(Resolve("Workspace.Model (1)").Name == "Model (1)")
assert(Resolve("Run Service").Name == "Run Service")

local function fails(path, pattern)
    local ok, message = pcall(Resolve, path)
    assert(not ok and string.find(message, pattern, 1, true), tostring(message))
end
fails("Players.some_player.PlayerGui.Shop", "No 'Shop' in Players.some_player.PlayerGui. Its children: Main Menu")
fails("Nowhere.At.All", "No 'Nowhere.At.All' in game. Its children: Players, Run Service, Workspace")
fails("game:GetService('Players').LocalPlayer.X", "Cannot evaluate")
fails("foo(", "Cannot evaluate")
print("connector path tests passed")
