-- Keeps what code run through the connector prints, because an executor shows it only in its own console.
local Encode = require("./encode")

local MaxLines = 500
local MaxCharacters = 20000
local ShownCharacters = 500

local function age(seconds)
    if seconds < 120 then return math.round(seconds) .. "s ago" end
    if seconds < 7200 then return math.round(seconds / 60) .. "m ago" end
    return math.round(seconds / 3600) .. "h ago"
end

--// now gives the time in seconds, on the clock that LogService uses \\--
return function(now)
    local Console = { lines = {}, count = 0 }

    --// A print or warn that keeps its line as well \\--
    function Console:Recorder(level, original)
        return function(...)
            local texts = table.pack(...)
            for index = 1, texts.n do texts[index] = tostring(texts[index]) end
            self.count += 1
            self.lines[self.count] = {
                level = level,
                text = string.sub(table.concat(texts, " "), 1, MaxCharacters),
                timestamp = now(),
            }
            self.lines[self.count - MaxLines] = nil
            return original(...)
        end
    end

    --// The lines recorded after the count was at this number \\--
    function Console:Since(count)
        local texts = {}
        for index = math.max(count, self.count - MaxLines) + 1, self.count do
            table.insert(texts, self.lines[index].text)
        end
        return table.concat(texts, "\n")
    end

    --// These lines together with the log history of the game; equal lines become one with a count \\--
    function Console:Report(history, options)
        local filter = if options.filter then string.lower(options.filter) else ""
        local total, levels, byKey, lines = 0, {}, {}, {}
        local function add(level, text, timestamp)
            if options.level and level ~= options.level then return end
            if options.sinceSeconds and now() - timestamp > options.sinceSeconds then return end
            if filter ~= "" and not string.find(string.lower(text), filter, 1, true) then return end

            total += 1
            levels[level] = (levels[level] or 0) + 1
            local line = byKey[level .. text]
            if not line then
                line = { level = level, text = text, count = 0, timestamp = timestamp }
                byKey[level .. text] = line
                table.insert(lines, line)
            end
            line.count += 1
            line.order = total
            line.timestamp = math.max(line.timestamp, timestamp)
        end
        for _, entry in history do
            local text = string.gsub(entry.message, "%s*Stack Begin%s*Stack End%s*$", "")
            add(string.sub(entry.messageType.Name, 8), text, entry.timestamp)
        end
        for index = math.max(0, self.count - MaxLines) + 1, self.count do
            local line = self.lines[index]
            add(line.level, line.text, line.timestamp)
        end

        if total == 0 then return "0 lines." end
        if options.summaryOnly then
            local counts = {}
            for level, count in levels do table.insert(counts, count .. " " .. level) end
            table.sort(counts, function(left, right) return string.match(left, "%a+") < string.match(right, "%a+") end)
            return total .. " lines: " .. table.concat(counts, ", ") .. "."
        end

        table.sort(lines, function(left, right)
            if options.oldestFirst then left, right = right, left end
            if left.timestamp ~= right.timestamp then return left.timestamp > right.timestamp end
            return left.order > right.order
        end)
        local shown = {}
        for index = 1, math.min(options.limit, #lines) do
            local line = lines[index]
            local text, rest = Encode.cut(line.text, ShownCharacters)
            local count = if line.count > 1 then " x" .. line.count else ""
            table.insert(shown, "[" .. line.level .. count .. ", " .. age(now() - line.timestamp) .. "] " .. text .. rest)
        end
        local order = if #shown < 2 then "" elseif options.oldestFirst then ", oldest first" else ", newest first"
        local repeats = if total > #lines then " (" .. total .. " with repeats)" else ""
        return #shown .. " of " .. #lines .. " lines" .. order .. repeats .. ":\n" .. table.concat(shown, "\n")
    end

    return Console
end
