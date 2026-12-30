local assert = require("./assert")
local CobaltURL = "https://gitlab.com/upio/cobalt/-/releases/permalink/latest/downloads/Cobalt.luau"

--// The remote spy is loaded at the first use and then stays until the game closes \\--
return function()
    if getgenv().Cobalt then return getgenv().Cobalt end

    local ok, message = pcall(function() loadstring(game:HttpGet(CobaltURL))() end)
    assert(ok, "Failed to load Cobalt: " .. tostring(message))
    local deadline = os.clock() + 10
    while not getgenv().Cobalt and os.clock() < deadline do task.wait(0.1) end
    return assert(getgenv().Cobalt, "Cobalt loaded but failed to initialize within 10 seconds.")
end
