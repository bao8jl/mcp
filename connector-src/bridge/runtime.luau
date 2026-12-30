return function(context)
local CreateBridge = context.CreateBridge
local ScriptMappingPipeline = context.ScriptMappingPipeline
local StartUploadQueue = context.StartUploadQueue
local PublishScriptMappingStatus = context.PublishScriptMappingStatus
local ResetScriptMappingState = context.ResetScriptMappingState
local StartScriptMapping = context.StartScriptMapping
local StartFailedScriptResync = context.StartFailedScriptResync
local ResumeDeferredScriptMappings = context.ResumeDeferredScriptMappings
local RecordBridgeEnded = context.RecordBridgeEnded
local registrars = {
    require("./handlers/core"),
    require("./handlers/scripts"),
    require("./handlers/instances"),
    require("./handlers/remote-spy"),
    require("./handlers/input"),
    require("./handlers/control"),
    require("./handlers/record"),
}
local reconnectDelay = 1
-- Mapping decompiles every script of the game, so it waits for the first search unless it is asked for at once.
local mappingRequested = getgenv().DisableInitialScriptDecompMapping == false

local function StartMapping(clientId)
    StartScriptMapping(clientId)
    StartFailedScriptResync()
    ResumeDeferredScriptMappings()
    PublishScriptMappingStatus()
end

context.RequestScriptMapping = function()
    if mappingRequested then return "running" end
    mappingRequested = true
    ScriptMappingPipeline.disabled = false
    ScriptMappingPipeline.stateVersion += 1
    StartMapping(ScriptMappingPipeline.clientId)
    return "started"
end

--// A connector that is loaded later takes over, and this one ends \\--
local Token = {}
getgenv().MCP_Connector = Token
local function IsCurrent()
    return getgenv().MCP_Connector == Token
end

local function BindHandlers(Bridge)
    for _, registerHandlers in registrars do
        registerHandlers(context, Bridge)
    end
end

--// Main Loop \\--
while IsCurrent() do
    local success, Bridge = pcall(CreateBridge, BindHandlers)

    if not success then
        task.wait(reconnectDelay)
        reconnectDelay = math.min(reconnectDelay * 2, 4)
        continue
    end
    reconnectDelay = 1

    local clientId = Bridge.ClientId
    ScriptMappingPipeline.bridge = Bridge
    StartUploadQueue()

    if ScriptMappingPipeline.clientId ~= clientId then
        ResetScriptMappingState(clientId)
    end

    if mappingRequested then
        StartMapping(clientId)
    else
        ScriptMappingPipeline.clientId = clientId
        ScriptMappingPipeline.disabled = true
        ScriptMappingPipeline.stateVersion += 1
        PublishScriptMappingStatus()
    end

    while Bridge.Connected and IsCurrent() do
        task.wait(0.1)
    end
    RecordBridgeEnded(Bridge)
    Bridge:Close()
    ScriptMappingPipeline.bridge = nil
    task.wait(1)
end

ScriptMappingPipeline.stopped = true
ResetScriptMappingState(nil)
end
