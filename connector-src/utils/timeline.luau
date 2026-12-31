-- Keeps what happens in the game on one line of time: changed values and events, with repeats merged.
local Encode = require("./encode")

local MaxEntries = 2000
local MergeSeconds = 5
local MaxBurst = 5
local ShownCharacters = 300

local function shorten(text)
    local shown, rest = Encode.cut((string.gsub(text, "%s*\n%s*", " ")), ShownCharacters)
    return shown .. rest
end

local function sign(value) return if value > 0 then 1 elseif value < 0 then -1 else 0 end

--// now gives the time in seconds \\--
return function(now)
    local Timeline = { started = now(), entries = {}, count = 0, total = 0, events = 0, recent = {}, values = {}, changes = {} }

    local function push(subject, text)
        local time = now() - Timeline.started
        local entry = { subject = subject, text = text, first = time, last = time, count = 1 }
        Timeline.count += 1
        Timeline.entries[Timeline.count] = entry
        Timeline.entries[Timeline.count - MaxEntries] = nil
        return entry
    end

    --// Grows with everything that is added, repeats included \\--
    function Timeline:Total() return self.total end

    --// The same event again soon after, or too many of one subject, becomes a count on a line that is there \\--
    function Timeline:Add(subject, text)
        text = shorten(text)
        self.total += 1
        local time = now() - self.started
        local recent = {}
        for _, entry in self.recent[subject] or {} do
            if time - entry.last <= MergeSeconds then table.insert(recent, entry) end
        end
        self.recent[subject] = recent

        local same
        for _, entry in recent do
            if entry.text == text then same = entry end
        end
        if not same and #recent >= MaxBurst then
            same = recent[#recent]
            same.varied = true
        end
        if same then
            same.count += 1
            same.last = time
            return
        end
        self.events += 1
        table.insert(recent, push(subject, text))
    end

    local function change(name, value, old, text)
        Timeline.total += 1
        local kind = typeof(value)
        local direction = if kind == "number" and old and typeof(old.value) == "number" then sign(value - old.value)
            elseif kind == "Vector3" then "moves"
            else nil
        local entry = Timeline.changes[name]
        local time = now() - Timeline.started
        -- Only while nothing else happened in between, so that cause and effect keep their order.
        if direction and entry and entry.direction == direction and entry.events == Timeline.events and time - entry.last <= MergeSeconds then
            entry.to = text
            entry.count += 1
            entry.last = time
            return
        end
        entry = push(name, nil)
        entry.from, entry.to = if old then old.text else "nil", text
        entry.direction, entry.events = direction, Timeline.events
        Timeline.changes[name] = entry
    end

    --// Takes the values as they are now; the first ones are the start and no change \\--
    function Timeline:Sample(values)
        local names = {}
        for name in values do table.insert(names, name) end
        for name in self.values do
            if values[name] == nil then table.insert(names, name) end
        end
        table.sort(names, function(left, right) return tostring(left) < tostring(right) end)
        for _, name in names do
            local value, old = values[name], self.values[name]
            if typeof(value) == "Vector3" then value = Vector3.new(math.round(value.X), math.round(value.Y), math.round(value.Z)) end
            local text = Encode.value(value)
            if self.sampled and text ~= (if old then old.text else "nil") then change(tostring(name), value, old, text) end
            self.values[name] = if value ~= nil then { value = value, text = text } else nil
        end
        self.sampled = true
    end

    local function describe(entry)
        local time = string.format("%.1f", entry.first)
        local last = string.format("%.1f", entry.last)
        if last ~= time then time ..= "-" .. last end
        local line = time .. "s " .. entry.subject .. ": "
        if entry.to then
            return line .. shorten(entry.from) .. " -> " .. shorten(entry.to) .. (if entry.count > 1 then " (" .. entry.count .. " changes)" else "")
        end
        if entry.count == 1 then return line .. entry.text end
        return line .. entry.text .. " (x" .. entry.count .. (if entry.varied then ", with other values)" else ")")
    end

    --// options: fromSeconds, toSeconds, filter and limit \\--
    function Timeline:Read(options)
        local filter = string.lower(options.filter or "")
        local found = {}
        for index = math.max(0, self.count - MaxEntries) + 1, self.count do
            local entry = self.entries[index]
            if entry.last < (options.fromSeconds or 0) or entry.first > (options.toSeconds or math.huge) then continue end
            local line = describe(entry)
            if string.find(string.lower(line), filter, 1, true) then
                table.insert(found, { index = index, last = entry.last, line = line })
            end
        end

        local limit = options.limit or 100
        local total = #found
        if total > limit then
            table.sort(found, function(left, right)
                if left.last ~= right.last then return left.last > right.last end
                return left.index > right.index
            end)
            for index = total, limit + 1, -1 do found[index] = nil end
            table.sort(found, function(left, right) return left.index < right.index end)
        end

        local current = {}
        for name, value in self.values do table.insert(current, tostring(name) .. " = " .. shorten(value.text)) end
        table.sort(current)
        local seconds = math.floor((self.stopped or now()) - self.started)
        local note = self.count .. " events"
        if self.count > MaxEntries then note ..= ", " .. self.count - MaxEntries .. " oldest dropped" end
        if total < math.min(self.count, MaxEntries) then note ..= ", " .. total .. " match" end
        if total > limit then note ..= ", the newest " .. limit .. " of them" end
        local lines = {
            (if self.stopped then "Stopped after " else "Recording for ") .. seconds .. " s: " .. note .. ".",
            "Now: " .. (if #current > 0 then table.concat(current, ", ") else "nothing is sampled"),
        }
        for _, entry in found do table.insert(lines, entry.line) end
        return table.concat(lines, "\n")
    end

    return Timeline
end
