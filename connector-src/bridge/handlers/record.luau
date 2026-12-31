local Encode = require("../../utils/encode")
local LoadCobalt = require("../../utils/cobalt")
local Timeline = require("../../utils/timeline")
local assert = require("../../utils/assert")
local MaxSeconds = 3600
local MaxTextTries = 5
-- A place change ends everything here at once, so what is recorded is written down this often.
local SaveSeconds = 2
local SavedLines = 300
local Folder = "roblox-mcp"
-- Texts of these screens are of a tool or of Roblox itself.
local SkippedScreens = { Cobalt = true, RobloxGui = true }

return function(context, Bridge)
    local SavePath = Folder .. "/recording-" .. context.Players.LocalPlayer.UserId .. ".txt"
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

    --// Reports every call of the functions that the code names, and who called; returns what takes the hooks away \\--
    local function Tracer(source, report)
        local chunk, message = loadstring(source, "=mcp")
        if not chunk then error(message, 0) end
        local functions = chunk()
        assert(type(functions) == "table", "trace has to return a table of named functions.")
        for name, target in functions do
            assert(type(target) == "function", "trace: " .. tostring(name) .. " is a " .. typeof(target) .. ", not a function.")
        end
        assert(hookfunction and restorefunction, "This executor cannot hook functions.")
        local function Restore()
            for _, target in functions do pcall(restorefunction, target) end
        end
        for name, target in functions do
            local original, busy
            local ok, failure = pcall(function()
                original = hookfunction(target, function(...)
                    -- What the report itself calls is not of interest.
                    if not busy then
                        busy = true
                        -- A call through pcall comes from C, so the script behind it is the caller.
                        local level = 2
                        while debug.info(level, "s") == "[C]" and debug.info(level + 1, "s") do level += 1 end
                        local from, line = debug.info(level, "sl")
                        pcall(report, "call " .. tostring(name), Encode.values(table.pack(...)) .. " from " .. tostring(from) .. ":" .. tostring(line))
                        busy = false
                    end
                    return original(...)
                end)
            end)
            if not ok then
                Restore()
                error("trace: " .. tostring(name) .. " cannot be hooked: " .. tostring(failure), 0)
            end
        end
        return Restore
    end

    --// Whether a text that appears tells something: not a countdown, a name over a head or a part of a tool \\--
    local function IsNews(label, screen, ignore)
        if not screen or not screen:IsA("ScreenGui") or SkippedScreens[screen.Name] then return false end
        if not string.find(label.Text, "[%a\128-\255]") and not string.find(label.Text, "^%s*[%+%-]") then return false end
        return not ignore or not string.find(string.lower(screen.Name .. ": " .. label.Text), string.lower(ignore), 1, true)
    end

    local function Start(data)
        local run, values
        if data.source then run, values = Sampler(data.source, data.threadContext or 8) end
        local readRemotes = if data.remotes then RemoteReader(data.remotes) else nil
        if getgenv().MCP_Recording then getgenv().MCP_Recording.Stop() end

        local timeline = Timeline(os.clock)
        local restore = if data.trace then Tracer(data.trace, function(subject, text) timeline:Add(subject, text) end) else nil
        local connections, labels = {}, {}
        local printed, shown, running = context.Console.count, "", true
        local savedAt, savedEvents = os.clock(), 0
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
                    if IsNews(label, screen, data.ignore) then timeline:Add("text " .. screen.Name, label.Text) end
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

        local function Save()
            local events = timeline:Total()
            if events == savedEvents then return end
            savedAt, savedEvents = os.clock(), events
            if not isfolder(Folder) then makefolder(Folder) end
            writefile(SavePath, os.time() .. "\n" .. timeline:Read({ limit = SavedLines }))
        end

        local function Stop()
            if not running then return end
            running = false
            if restore then restore() end
            timeline.stopped = os.clock()
            for _, connection in connections do connection:Disconnect() end
            Save()
        end

        getgenv().MCP_Recording = { Stop = Stop, Read = function(options) return timeline:Read(options) end }
        task.spawn(function()
            while true do
                task.wait(data.intervalSeconds or 0.2)
                if not running then return end
                if os.clock() - timeline.started > MaxSeconds then return Stop() end
                local ok, message = pcall(Tick)
                if not ok then timeline:Add("recorder", tostring(message)) end
                if os.clock() - savedAt >= SaveSeconds then Save() end
            end
        end)
    end

    --// What a recording left behind when its place ended \\--
    local function ReadSaved(data)
        assert(isfile(SavePath), "Nothing is recorded, in this place or before it.")
        local lines = string.split(readfile(SavePath), "\n")
        local filter = string.lower(data.filter or "")
        local found = {}
        for index = 4, #lines do
            local time = tonumber(string.match(lines[index], "^[%d%.]+"))
            if time < (data.fromSeconds or 0) or time > (data.toSeconds or math.huge) then continue end
            if string.find(string.lower(lines[index]), filter, 1, true) then table.insert(found, lines[index]) end
        end
        local first = math.max(1, #found - (data.limit or 100) + 1)
        return "Nothing is recorded in this place. This is the last recording, saved " .. os.time() - tonumber(lines[1]) .. " s ago:\n"
            .. lines[2] .. "\n" .. lines[3] .. "\n" .. table.concat(found, "\n", first)
    end

    --// Switches flags of a script with a Library, records what follows, and puts back every flag that changed \\--
    local function Test(data)
        context.Activity:Claim(data.force)
        local Library = getgenv().Library
        assert(type(Library) == "table" and type(Library.ConfigFlags) == "table" and type(Library.Flags) == "table", "No script with a Library is loaded.")
        local flags = {}
        for flag, value in data.flags do
            assert(Library.ConfigFlags[flag], "There is no flag " .. flag .. ".")
            table.insert(flags, { name = flag, value = value })
        end
        local function copy(value) return if type(value) == "table" then table.clone(value) else value end
        local before = {}
        -- Flags may be a table that cannot be listed, so the names come from ConfigFlags.
        for flag in Library.ConfigFlags do before[flag] = copy(Library.Flags[flag]) end

        -- Options go first, so that a toggle starts with them; the way back is the other way round.
        table.sort(flags, function(left, right)
            local isLeft, isRight = type(left.value) == "boolean", type(right.value) == "boolean"
            if isLeft ~= isRight then return isRight end
            return left.name < right.name
        end)
        Start(data)
        local function Set(flag, value)
            setthreadidentity(8)
            Library.ConfigFlags[flag](value)
        end
        local ok, message = pcall(function()
            for _, flag in flags do Set(flag.name, flag.value) end
        end)
        local changed = {}
        for flag in Library.ConfigFlags do
            if Encode.value(Library.Flags[flag]) ~= Encode.value(before[flag]) then table.insert(changed, flag) end
        end
        local deadline = os.clock() + data.seconds
        while ok and os.clock() < deadline do task.wait(0.5) end

        local note = "The flags stay on."
        if not data.keep or not ok then
            -- Switches first: what is off does nothing with an option that changes.
            table.sort(changed, function(left, right)
                local isLeft, isRight = type(Library.Flags[left]) == "boolean", type(Library.Flags[right]) == "boolean"
                if isLeft ~= isRight then return isLeft end
                return left < right
            end)
            local stuck = {}
            for _, flag in changed do
                local old = before[flag]
                if old == nil and type(Library.Flags[flag]) == "boolean" then old = false end
                if old == nil or not pcall(Set, flag, old) then table.insert(stuck, flag) end
            end
            note = if #stuck == 0 then "The flags are back as they were." else "These flags could not be put back: " .. table.concat(stuck, ", ") .. "."
        end
        getgenv().MCP_Recording.Stop()
        if not ok then error(tostring(message) .. " " .. note, 0) end
        return getgenv().MCP_Recording.Read(data) .. "\n" .. note
    end

    Bridge:BindToType("record", function(data)
        if data.operation == "test" then return Test(data) end
        if data.operation == "start" then Start(data) end
        local recording = getgenv().MCP_Recording
        if not recording then return ReadSaved(data) end
        if data.operation == "stop" then recording.Stop() end
        return recording.Read(data)
    end)
end
