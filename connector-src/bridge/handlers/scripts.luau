return function(context, Bridge)
local assert = require("../../utils/assert")
local ScriptMappingPipeline = context.ScriptMappingPipeline
local GetScriptByDebugId = context.GetScriptByDebugId
local DecompileScriptSource = context.DecompileScriptSource
local QueueMappedScriptSource = context.QueueMappedScriptSource
local Resolve = context.Resolve

    --// The whole source; the server cuts it to the wanted lines \\--
    Bridge:BindToType("get-script-content", function(data)
        local scriptInstance
        if data.debugId then
            --// A script that is no longer in the game has no path, only the id from the index \\--
            scriptInstance = GetScriptByDebugId(data.debugId)
            assert(scriptInstance, "No live script instance found for ScriptProxy with DebugId: " .. tostring(data.debugId))
        else
            setthreadidentity(8)
            scriptInstance = if data.path then Resolve(data.path) else assert(loadstring(data.source, "=mcp"))()
            assert(typeof(scriptInstance) == "Instance", "Script instance is not an instance.")
            assert(scriptInstance:IsA("LuaSourceContainer"), scriptInstance:GetFullName() .. " is a " .. scriptInstance.ClassName .. ", not a script.")
            assert(not (
                scriptInstance.ClassName == "Script" and
                scriptInstance.RunContext ~= Enum.RunContext.Client
            ), "Script instance is a server-only Script.")
        end

        local source, reason, scriptHash = DecompileScriptSource(
            scriptInstance,
            nil,
            ScriptMappingPipeline.generation,
            ScriptMappingPipeline.clientId
        )
        assert(source, "Failed to decompile script: " .. tostring(reason))

        local debugId = scriptInstance:GetDebugId()
        local mappingJob = ScriptMappingPipeline.jobs[debugId]
        if ScriptMappingPipeline.clientId and (not mappingJob or mappingJob.state ~= "mapped") then
            QueueMappedScriptSource(
                scriptInstance,
                source,
                scriptHash,
                ScriptMappingPipeline.generation,
                debugId
            )
        end
        return source
    end)
end
