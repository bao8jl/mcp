local ScriptMappingState = require("../connector-src/mapping/state")
local UploadSession = require("../connector-src/mapping/upload-session")
local WorkerPool = require("../connector-src/utils/worker")
local DecompilerAttemptState = require("../connector-src/decompiler/attempt-state")
local PreparedScript = require("../connector-src/decompiler/prepared-script")

-- As in Roblox, text that is not UTF-8 cannot become JSON.
local function checkText(value)
    if type(value) == "string" then assert(utf8.len(value), "Can't convert to JSON") end
    if type(value) == "table" then
        for _, item in value do checkText(item) end
    end
    return value
end
local documents = {}
local HttpService = {
    JSONEncode = function(_, value)
        table.insert(documents, checkText(value))
        return "json " .. #documents
    end,
    JSONDecode = function(_, text) return documents[tonumber(string.sub(text, 6))] end,
    UrlEncode = function(_, value) return value end,
}
function request(options)
    local answer = {}
    if string.find(options.Url, "/decompile-plan", 1, true) then answer = { providerId = "builtin" } end
    if string.find(options.Url, "/decompile$") then
        answer = { ok = true, source = HttpService:JSONDecode(options.Body).builtinSource }
    end
    return { StatusCode = 200, Body = HttpService:JSONEncode(answer) }
end

local pipeline = ScriptMappingState.new()
pipeline.configuredWorkers = 2
pipeline.workers = nil
pipeline:Reset("client", UploadSession.new("first", 1, 1))
local connected, disconnected = 0, 0
local script = {
    GetDebugId = function() return "1_1" end,
    GetFullName = function() return "ReplicatedStorage.\200\201" end,
    Destroying = {
        Once = function()
            connected += 1
            return { Disconnect = function() disconnected += 1 end }
        end,
    },
}

-- Source and path of a script may hold any bytes and still reach the server.
local decompiler = require("../connector-src/decompiler/client")({
    ScriptMappingPipeline = pipeline,
    HttpService = HttpService,
    BridgeURL = "core",
    StripDecompilerBanner = function(source) return source end,
    base64_encode = function(text) return text end,
    BuiltInDecompile = function() return "return '\200'" end,
    DecompilerAttemptState = DecompilerAttemptState,
    PreparedScript = PreparedScript,
    Concurrency = { Reduce = function() end },
})
local getscriptbytecode = function() return "bytecode" end
getfenv().getscriptbytecode = getscriptbytecode
local source, message = decompiler.DecompileScriptSource(script, nil, pipeline.generation, "client")
assert(source == "return '\\xC8'", tostring(source) .. " " .. tostring(message))

local queued = {}
local lifecycle = require("../connector-src/mapping/lifecycle")({
    ScriptMappingPipeline = pipeline,
    WorkerPool = WorkerPool,
    UploadSession = UploadSession,
    GenerateSessionGuid = function() return "second" end,
    WorkerCount = 2,
    JobStatus = { Publish = function() end },
    Concurrency = {},
    UploadClient = {
        EnqueueScriptSourceUpload = function(item) table.insert(queued, item) end,
        ResetScriptSourceUploadQueue = function() end,
    },
    DecompilerClient = decompiler,
})
assert(lifecycle.QueueMappedScriptSource(script, source, "hash", pipeline.generation, "1_1"))
assert(queued[1].path == "ReplicatedStorage.\\xC8\\xC9", queued[1].path)

-- A reset lets go of the scripts it watched.
DateTime = { now = function() return { UnixTimestampMillis = 2 } end }
lifecycle.ResetScriptMappingState("client")
assert(connected == 1 and disconnected == 1)
print("connector mapping tests passed")
