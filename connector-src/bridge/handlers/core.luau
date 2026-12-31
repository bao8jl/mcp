return function(context, Bridge)
local Console = context.Console
local Encode = context.Encode
local LogService = context.LogService
-- Codes of Enum.ConnectionError for a lost connection, 20 idle minutes and a server that closed.
-- Everything else, above all a kick or a ban, is for the user to decide.
local Rejoinable = { 260, 261, 262, 266, 274, 277, 278, 279, 288, 289, 290, 296, 297, 298, 302, 1024, 1025, 1026, 1027, 1028, 1029, 1030 }

    --// What an auto-load script returns when its place has it already \\--
    local AlreadyLoaded = "already loaded"

    local function Compile(source, name)
        local chunk, message = loadstring(source, "=" .. name)
        if not chunk then error(message, 0) end
        return chunk
    end

    Bridge:BindToType("execute", function(data)
        local name = string.match(tostring(data.label or "mcp"), "([^/\\]+)$") or "mcp"
        local chunk = Compile(data.source, name)
        local setup = if data.setup then Compile(data.setup, "setup") else nil
        local printedBefore = Console.count
        local status, failure = "running", nil
        task.defer(function()
            setthreadidentity(data.threadContext or 8)
            local ok, message = xpcall(function()
                local result = chunk()
                if result == AlreadyLoaded then return result end
                if setup then setup() end
                return nil
            end, function(message)
                -- The last two lines of the trace are this connector.
                return (string.gsub(debug.traceback(tostring(message), 2), "\n[^\n]*\n[^\n]*\n*$", ""))
            end)
            status = if not ok then "failed" elseif message then message else "finished"
            if not ok then
                failure = message
                -- Keep the error in the console, as if the script had not been watched.
                task.spawn(error, message, 0)
            end
        end)

        local deadline = os.clock() + math.clamp(tonumber(data.waitSeconds) or 2, 0, 60)
        while status == "running" and os.clock() < deadline do
            task.wait()
        end
        return status, { error = failure, printed = Console:Since(printedBefore) }
    end)

    Bridge:BindToType("rejoin", function()
        local code = context.GuiService:GetErrorCode()
        if code.Value == 0 then error("The game is still connected.", 0) end
        local shown = '"' .. context.GuiService:GetErrorMessage() .. '" (' .. code.Name .. ")"
        if not table.find(Rejoinable, code.Value) then
            error("Roblox shows " .. shown .. ". That is no lost connection, so tell the user instead of joining again.", 0)
        end
        context.TeleportService:Teleport(game.PlaceId, context.Players.LocalPlayer)
        return shown
    end)

    Bridge:BindToType("start-script-mapping", function()
        return context.RequestScriptMapping()
    end)

    Bridge:BindToType("get-console-output", function(data)
        return Console:Report(LogService:GetLogHistory(), {
            limit = math.clamp(tonumber(data.limit) or 20, 1, 200),
            level = data.level,
            filter = data.filter,
            sinceSeconds = data.sinceSeconds,
            oldestFirst = data.logsOrder == "OldestFirst",
            summaryOnly = data.summaryOnly == true,
        })
    end)

    Bridge:BindToType("get-data-by-code", function(data)
        local chunk = Compile(data.source, "mcp")
        local printedBefore = Console.count
        setthreadidentity(data.threadContext or 8)
        local values = table.pack(chunk())
        setthreadidentity(8)
        return Encode.values(values, data.maxStringChars), { printed = Console:Since(printedBefore) }
    end)
end
