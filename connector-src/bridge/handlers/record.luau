local Encode = require("../../utils/encode")
local LoadCobalt = require("../../utils/cobalt")
local Timeline = require("../../utils/timeline")
local assert = require("../../utils/assert")
local MaxSeconds = 3600
local MaxTextTries = 5

return function(context, Bridge)
    --// Runs the code once, so that a mistake in it shows at once. It may return a function that is called from then on \\--
    local function Sampler(source, identity)
        local chunk, message = loadstring(source, "=mcp")
        if not chunk then error(message, 0) end
        local function Run()
            setthreadidentity(identity)
            local values = table.pack(pcall(chunk))
            setthreadidentity(8)
            if not values[1] then error(values[2], 0) end
            return values[2]
        end
        local values = Run()
        if type(values) == "function" then
            chunk = values
            values = Run()
        end
        assert(type(values) == "table", "The code has to return a table of named values, or a function that returns one.")
        return Run, values
    end

    --// Every new call in the lists of the remote spy \\--
    local function RemoteReader(filter)
        local logs = LoadCobalt().shared.Logs
        local seen = {}
        local function Each(report)
            for side, arrow in { Outgoing = "-> ", Incoming = "<- " } do
                for _, log in logs[side] do
                    local from, total = seen[log] or 0, #log.Calls
                    seen[log] = total
                    if not report or from == total or typeof(log.Instance) ~= "Instance" then continue end
                    local path = log.Instance:GetFullName()
                    if not string.find(string.lower(path), string.lower(filter), 1, true) then continue end
                    for index = if from > total then 1 else from + 1, total do
                        local call = log.Calls[index]
                        report(arrow .. path, (if call.Arguments.n == 0 then "no arguments" else Encode.values(call.Arguments))
                            .. (if call.IsExecutor then " (by the executor)" else ""))
                    end
                end
            end
        end
        Each()
        return Each
    end

    local function Start(data)
        local run, values
        if data.source then run, values = Sampler(data.source, data.threadContext or 8) end
        local readRemotes = if data.remotes then RemoteReader(data.remotes) else nil
        if getgenv().MCP_Recording then getgenv().MCP_Recording.Stop() end

        local timeline = Timeline(os.clock)
        local connections, labels = {}, {}
        local printed, shown, running = context.Console.count, "", true
        if values then timeline:Sample(values) end

        table.insert(connections, context.LogService.MessageOut:Connect(function(text, kind)
            if kind.Name == "MessageError" then timeline:Add("error", (string.gsub(text, "%s*Stack Begin%s*Stack End%s*$", ""))) end
        end))
        local gui = context.Players.LocalPlayer:FindFirstChildOfClass("PlayerGui")
        for _, root in { gui, if gethui then gethui() else nil } do
            table.insert(connections, root.DescendantAdded:Connect(function(object)
                if object:IsA("TextLabel") then labels[object] = 0 end
            end))
        end

        local function Tick()
            local lines = context.Console.lines
            for index = printed + 1, context.Console.count do
                local line = lines[index]
                if line then timeline:Add(if line.level == "Warning" then "warn" else "print", line.text) end
            end
            printed = context.Console.count
            if readRemotes then readRemotes(function(subject, text) timeline:Add(subject, text) end) end
            -- Games often fill a label in after it appears.
            for label, tries in labels do
                labels[label] = nil
                if label.Text ~= "" then
                    local screen = label:FindFirstAncestorWhichIsA("LayerCollector")
                    local name = if screen then screen.Name else ""
                    -- The window of the remote spy lists the calls that are recorded already.
                    if name ~= "Cobalt" then timeline:Add(if screen then "text " .. name else "text", label.Text) end
                end
                if label.Text == "" and tries < MaxTextTries then labels[label] = tries + 1 end
            end
            local ok, message = pcall(context.GuiService.GetErrorMessage, context.GuiService)
            if ok and message ~= shown then
                shown = message
                if message ~= "" then timeline:Add("Roblox shows", message) end
            end
            if run then
                local sampled, result = pcall(run)
                if not sampled then
                    timeline:Add("code", tostring(result))
                elseif type(result) == "table" then
                    timeline:Sample(result)
                end
            end
        end

        local function Stop()
            if not running then return end
            running = false
            timeline.stopped = os.clock()
            for _, connection in connections do connection:Disconnect() end
        end

        getgenv().MCP_Recording = { Stop = Stop, Read = function(options) return timeline:Read(options) end }
        task.spawn(function()
            while true do
                task.wait(data.intervalSeconds or 0.2)
                if not running then return end
                if os.clock() - timeline.started > MaxSeconds then return Stop() end
                local ok, message = pcall(Tick)
                if not ok then timeline:Add("recorder", tostring(message)) end
            end
        end)
    end

    Bridge:BindToType("record", function(data)
        if data.operation == "start" then Start(data) end
        local recording = assert(getgenv().MCP_Recording, "Nothing is recorded in this place. A place change ends a recording, so start it again.")
        if data.operation == "stop" then recording.Stop() end
        return recording.Read(data)
    end)
end
