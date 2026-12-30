return function(context, Bridge)
local assert = require("../../utils/assert")
local Encode = context.Encode
local CobaltURL = "https://gitlab.com/upio/cobalt/-/releases/permalink/latest/downloads/Cobalt.luau"

    --// Cobalt is loaded at the first use and then stays until the game closes \\--
    local function LoadCobalt()
        if getgenv().Cobalt then return getgenv().Cobalt end

        local ok, message = pcall(function() loadstring(game:HttpGet(CobaltURL))() end)
        assert(ok, "Failed to load Cobalt: " .. tostring(message))
        local deadline = os.clock() + 10
        while not getgenv().Cobalt and os.clock() < deadline do task.wait(0.1) end
        return assert(getgenv().Cobalt, "Cobalt loaded but failed to initialize within 10 seconds.")
    end

    --// One call: its number, the script that made it, its values and the answer \\--
    local function DescribeCall(index, call)
        local text = "  " .. index .. "."
        if typeof(call.Origin) == "Instance" then
            text ..= " from " .. call.Origin:GetFullName() .. (if call.Line then ":" .. call.Line else "")
        elseif call.IsExecutor then
            text ..= " from the executor"
        end
        text ..= ": " .. (if call.Arguments.n == 0 then "no arguments" else Encode.values(call.Arguments))
        if call.InvokeResult then text ..= " returned " .. Encode.values(call.InvokeResult) end
        return (string.gsub(text, "\n", "\n    "))
    end

    local function List(shared, data)
        local nameFilter = string.lower(data.nameFilter or "")
        local limit = math.clamp(tonumber(data.limit) or 10, 1, 100)
        local callsShown = if data.summaryOnly == true then 0 else math.clamp(tonumber(data.maxCallsPerRemote) or 2, 0, 20)

        local found = {}
        for _, side in if data.direction == "Outgoing" or data.direction == "Incoming" then { data.direction } else { "Outgoing", "Incoming" } do
            for _, log in shared.Logs[side] do
                if typeof(log.Instance) ~= "Instance" then continue end
                if not string.find(string.lower(log.Instance.Name), nameFilter, 1, true) then continue end
                table.insert(found, { side = side, log = log, calls = #log.Calls })
            end
        end
        if #found == 0 then return "0 remotes." end
        table.sort(found, function(left, right) return left.calls > right.calls end)

        local lines = { #found .. " remotes" .. (if #found > limit then ", the " .. limit .. " with most calls:" else ":") }
        for index = 1, math.min(limit, #found) do
            local side, log, calls = found[index].side, found[index].log, found[index].calls
            local class = log.Instance.ClassName
            local method = log.Method or ((shared.FunctionForClasses or {})[side] or {})[class] or ""
            table.insert(lines, side .. " " .. log.Instance:GetFullName() .. " [" .. class .. "] " .. method .. ", " .. calls .. " calls"
                .. (if log.Blocked then ", blocked" else "") .. (if log.Ignored then ", ignored" else ""))
            for number = math.max(1, calls - callsShown + 1), calls do
                table.insert(lines, DescribeCall(number, log.Calls[number]))
            end
        end
        return table.concat(lines, "\n")
    end

    --// method turns the field on or off, so it is called only when the field has to change \\--
    local function Switch(shared, data, field, method, wanted)
        local paths = {}
        for _, log in shared.Logs[data.direction] do
            if typeof(log.Instance) ~= "Instance" then continue end
            local path = log.Instance:GetFullName()
            if log.Instance.Name ~= data.remoteName and path ~= data.remoteName then continue end
            if (log[field] == true) ~= wanted then log[method](log) end
            table.insert(paths, path)
        end
        assert(#paths > 0, "No remote '" .. data.remoteName .. "' in the " .. data.direction .. " logs. It has to be logged at least once.")
        return field .. " = " .. tostring(wanted) .. " for " .. table.concat(paths, ", ")
    end

    Bridge:BindToType("remote-spy", function(data)
        local shared = LoadCobalt().shared
        local operation = data.operation
        if operation == "list" then return List(shared, data) end
        if operation == "block" or operation == "unblock" then return Switch(shared, data, "Blocked", "Block", operation == "block") end
        if operation == "ignore" or operation == "unignore" then return Switch(shared, data, "Ignored", "Ignore", operation == "ignore") end
        if operation == "clear" then
            shared.ClearLogs()
            return "All remote spy logs are cleared."
        end

        local counts = { Outgoing = 0, Incoming = 0 }
        for side in counts do
            for _ in shared.Logs[side] do counts[side] += 1 end
        end
        return "Cobalt is loaded. Outgoing remotes: " .. counts.Outgoing .. ", incoming remotes: " .. counts.Incoming .. "."
    end)
end
