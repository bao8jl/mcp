-- Source entrypoint for connector.luau. Build the standalone artifact with
-- `npm run build:connector`; edit connector-src modules, not the generated file.
--// Variables \\--
if getgenv().MCP_Loaded == true then
    return
end

getgenv().MCP_Loaded = true

local BridgeURL = getgenv().BridgeURL or getgenv().bridgeurl or ... or "localhost:16384"
getgenv().BridgeURL = BridgeURL
getgenv().bridgeurl = BridgeURL

--// Wait for game to load. A connection lost before that leaves only a message on the screen, and wait-for-client rejoins from it \\--
while not game:IsLoaded() and game:GetService("GuiService"):GetErrorCode().Value == 0 do task.wait(0.1) end

--// Services \\--
local cloneref = cloneref or function(x) return x end

local RobloxReplicatedStorage: RobloxReplicatedStorage = cloneref(game:GetService("RobloxReplicatedStorage"))
local VirtualInputManager: VirtualInputManager = cloneref(Instance.new("VirtualInputManager"))
local MarketplaceService: MarketplaceService = cloneref(game:GetService("MarketplaceService"))
local CoreGui: CoreGui = cloneref(game:GetService("CoreGui"))
local CorePackages: CorePackages = cloneref(game:GetService("CorePackages"))
local ScriptContext: ScriptContext = cloneref(game:GetService("ScriptContext"))
local HttpService: HttpService = cloneref(game:GetService("HttpService"))
local LogService: LogService = cloneref(game:GetService("LogService"))
local GuiService: GuiService = cloneref(game:GetService("GuiService"))
local Players: Players = cloneref(game:GetService("Players"))
local TeleportService: TeleportService = cloneref(game:GetService("TeleportService"))
local PathfindingService: PathfindingService = cloneref(game:GetService("PathfindingService"))
local ReflectionService = cloneref(game:GetService("ReflectionService"))
local UserInputService: UserInputService = cloneref(game:GetService("UserInputService"))

--// Libraries \\--

local base64_encode
do
    -- Lua 5.1+ base64 v3.0 (c) 2009 by Alex Kloss <alexthkloss@web.de>
    -- licensed under the terms of the LGPL2
    
    -- character table string
    local b='ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/'
    
    -- encoding
    base64_encode = base64encode or function(data)
        return ((data:gsub('.', function(x) 
            local r,b='',x:byte()
            for i=8,1,-1 do r=r..(b%2^i-b%2^(i-1)>0 and '1' or '0') end
            return r;
        end)..'0000'):gsub('%d%d%d?%d?%d?%d?', function(x)
            if (#x < 6) then return '' end
            local c=0
            for i=1,6 do c=c+(x:sub(i,i)=='1' and 2^(6-i) or 0) end
            return b:sub(c+1,c+1)
        end)..({ '', '==', '=' })[#data%3+1])
    end
end

--// Functions \\--
local Encode = require("./utils/encode")
local Resolve = require("./utils/resolve")
local getscriptbytecode = getscriptbytecode or function(_) error("Unable to get script bytecode.") end
local GetScriptHash = type(getscripthash) == "function" and getscripthash or nil
local BuiltInDecompile = type(decompile) == "function" and decompile or nil

--// All code the connector loads shares its globals, so what that code prints is kept here \\--
local Console = require("./utils/console")(function() return DateTime.now().UnixTimestampMillis / 1000 end)
print = Console:Recorder("Output", getgenv().print or print)
warn = Console:Recorder("Warning", getgenv().warn or warn)

--// Strip the decompiler banner line (e.g. "-- Decompiled with lua.expert")
--// so it doesn't repeat as noise across every script read/grep/search. \\--
local function StripDecompilerBanner(source)
    if typeof(source) ~= "string" then return source end
    return (string.gsub(source, "^%s*%-%-[^\n]*[Dd]ecompiled[^\n]*\n", "", 1))
end

local getnilinstances = getnilinstances or function() return {} end

--// Compatibility Check \\--
local WebSocketAvailable = (
    typeof(WebSocket) ~= "nil" and
    typeof(WebSocket.connect) == "function"
) and (getgenv().DisableWebSocket ~= true)

--// Registration Info \\--
local function GenerateSessionGuid()
    local success, guid = pcall(function()
        return HttpService:GenerateGUID(false)
    end)
    if success and type(guid) == "string" and guid ~= "" then
        return guid
    end
    return tostring(os.clock()) .. "-" .. tostring(math.random(1, 1000000000))
end

local function GetClientIdentityKey()
    local player = Players.LocalPlayer
    return table.concat({
        tostring(game.PlaceId or 0),
        tostring(game.JobId or ""),
        tostring(player and player.UserId or 0),
    }, ":")
end

local function GetStableClientSessionId()
    local identityKey = GetClientIdentityKey()
    if type(getgenv().MCP_ClientSessionId) ~= "string" or getgenv().MCP_ClientIdentityKey ~= identityKey then
        getgenv().MCP_ClientSessionId = GenerateSessionGuid()
        getgenv().MCP_ClientIdentityKey = identityKey
    end
    return getgenv().MCP_ClientSessionId
end

--// The name comes from the web: it is asked for until it is known, and never holds the connection up for long \\--
local PlaceName
local function WaitForPlaceName()
    if PlaceName then return end
    local thread = task.spawn(function()
        local ok, info = pcall(MarketplaceService.GetProductInfo, MarketplaceService, game.PlaceId)
        if ok then PlaceName = info.Name end
    end)
    local deadline = os.clock() + 2
    while coroutine.status(thread) ~= "dead" and os.clock() < deadline do task.wait(0.05) end
end

local function GetRegistrationInfo()
    local player = Players.LocalPlayer
    WaitForPlaceName()
    return {
        type = "register",
        username = player and player.Name or "Unknown",
        userId = player and player.UserId or 0,
        placeId = game.PlaceId,
        gameId = game.GameId,
        jobId = game.JobId,
        placeName = PlaceName or "Unknown",
        sessionId = GetStableClientSessionId(),
    }
end

--// An earlier connector stops watching the input \\--
if getgenv().MCP_Activity then getgenv().MCP_Activity:Stop() end
local Activity = require("./utils/activity")(UserInputService, os.clock)
getgenv().MCP_Activity = Activity

--// Bridge client \\--
local BridgeClient = require("./bridge/client")({
    HttpService = HttpService,
    BridgeURL = BridgeURL,
    WebSocketAvailable = WebSocketAvailable,
    GetRegistrationInfo = GetRegistrationInfo,
    GuiService = GuiService,
    Encode = Encode,
})
local CreateBridge = BridgeClient.CreateBridge

--// Script source mapping modules \\--
local WorkerPool = require("./utils/worker")
local ScriptMappingState = require("./mapping/state")
local UploadSession = require("./mapping/upload-session")
local DecompilerAttemptState = require("./decompiler/attempt-state")
local PreparedScript = require("./decompiler/prepared-script")
local ScriptMappingPipeline = ScriptMappingState.new()
local ScriptMappingWorkerCount = math.max(
    1,
    math.min(math.floor(tonumber(getgenv().MCP_ScriptMappingWorkers) or 24), 64)
)
local MappingConcurrency = require("./mapping/concurrency").new(
    ScriptMappingPipeline,
    ScriptMappingWorkerCount
)
local FailedScriptResyncInterval = math.max(
    5,
    math.min(tonumber(getgenv().MCP_FailedScriptResyncInterval) or 30, 600)
)
local FailedScriptResync = require("./mapping/failed-resync").new(ScriptMappingPipeline, {
    IntervalSeconds = FailedScriptResyncInterval,
    MaxDelaySeconds = math.max(FailedScriptResyncInterval, 300),
    BatchSize = math.max(
        1,
        math.min(math.floor(tonumber(getgenv().MCP_FailedScriptResyncBatchSize) or 8), 32)
    ),
})
local MappingJobStatus = require("./mapping/job-status").new(
    ScriptMappingPipeline,
    FailedScriptResync
)
local UploadClient = require("./mapping/upload-client")({
    ScriptMappingPipeline = ScriptMappingPipeline,
    HttpService = HttpService,
    BridgeURL = BridgeURL,
    JobStatus = MappingJobStatus,
})
local DecompilerClient = require("./decompiler/client")({
    ScriptMappingPipeline = ScriptMappingPipeline,
    HttpService = HttpService,
    BridgeURL = BridgeURL,
    StripDecompilerBanner = StripDecompilerBanner,
    base64_encode = base64_encode,
    BuiltInDecompile = BuiltInDecompile,
    GetScriptHash = GetScriptHash,
    DecompilerAttemptState = DecompilerAttemptState,
    PreparedScript = PreparedScript,
    Concurrency = MappingConcurrency,
})
local MappingLifecycle = require("./mapping/lifecycle")({
    ScriptMappingPipeline = ScriptMappingPipeline,
    WorkerPool = WorkerPool,
    UploadSession = UploadSession,
    GenerateSessionGuid = GenerateSessionGuid,
    CoreGui = CoreGui,
    CorePackages = CorePackages,
    ScriptContext = ScriptContext,
    getnilinstances = getnilinstances,
    WorkerCount = ScriptMappingWorkerCount,
    Concurrency = MappingConcurrency,
    JobStatus = MappingJobStatus,
    FailedResync = FailedScriptResync,
    UploadClient = UploadClient,
    DecompilerClient = DecompilerClient,
})
local StartUploadQueue = UploadClient.StartUploadQueue
local function PublishScriptMappingStatus()
    MappingJobStatus:Publish()
end
local StartScriptMapping = MappingLifecycle.StartScriptMapping
local StartFailedScriptResync = MappingLifecycle.StartFailedScriptResync
local ResetScriptMappingState = MappingLifecycle.ResetScriptMappingState
local ResumeDeferredScriptMappings = MappingLifecycle.ResumeDeferredScriptMappings
local GetScriptByDebugId = MappingLifecycle.GetScriptByDebugId
local QueueMappedScriptSource = MappingLifecycle.QueueMappedScriptSource
local DecompileScriptSource = MappingLifecycle.DecompileScriptSource

require("./bridge/runtime")({
    CreateBridge = CreateBridge,
    RecordBridgeEnded = BridgeClient.RecordBridgeEnded,
    ScriptMappingPipeline = ScriptMappingPipeline,
    StartUploadQueue = StartUploadQueue,
    PublishScriptMappingStatus = PublishScriptMappingStatus,
    ResetScriptMappingState = ResetScriptMappingState,
    StartScriptMapping = StartScriptMapping,
    StartFailedScriptResync = StartFailedScriptResync,
    ResumeDeferredScriptMappings = ResumeDeferredScriptMappings,
    GetScriptByDebugId = GetScriptByDebugId,
    DecompileScriptSource = DecompileScriptSource,
    QueueMappedScriptSource = QueueMappedScriptSource,
    LogService = LogService,
    GuiService = GuiService,
    Players = Players,
    TeleportService = TeleportService,
    PathfindingService = PathfindingService,
    ReflectionService = ReflectionService,
    MarketplaceService = MarketplaceService,
    RobloxReplicatedStorage = RobloxReplicatedStorage,
    VirtualInputManager = VirtualInputManager,
    Console = Console,
    Activity = Activity,
    Encode = Encode,
    Resolve = Resolve,
})
