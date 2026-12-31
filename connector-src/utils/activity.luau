-- Knows when someone at the computer last used the mouse or keyboard in the game, so that tools do not play against them.
local QuietSeconds = 10
-- Input that a tool sends reaches the game a few frames later.
local EchoSeconds = 0.3

--// now gives the time in seconds \\--
return function(UserInputService, now)
    local Activity = { connections = {}, last = nil, ownUntil = 0 }

    local function note()
        if now() < Activity.ownUntil then return end
        -- The mouse also moves over a window that is not in use.
        if isrbxactive and not isrbxactive() then return end
        Activity.last = now()
    end
    for _, signal in { UserInputService.InputBegan, UserInputService.InputChanged } do
        table.insert(Activity.connections, signal:Connect(note))
    end

    --// Input of the next seconds comes from a tool \\--
    function Activity:Own(seconds)
        self.ownUntil = now() + seconds + EchoSeconds
    end

    function Activity:Seconds()
        return if self.last then math.floor(now() - self.last) else nil
    end

    --// Fails while someone plays, unless force is set \\--
    function Activity:Claim(force)
        local seconds = self:Seconds()
        if force or not seconds or seconds >= QuietSeconds then return end
        error("The player used the mouse or keyboard " .. seconds .. " s ago, so this would play against them. Wait, or pass force=true when they asked for it.", 0)
    end

    function Activity:Stop()
        for _, connection in self.connections do connection:Disconnect() end
    end

    return Activity
end
