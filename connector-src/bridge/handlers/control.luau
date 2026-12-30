-- Plays like a person, through the input of the game itself, so the mouse and keyboard of the computer stay free.
return function(context, Bridge)
local assert = require("../../utils/assert")
local VirtualInputManager = context.VirtualInputManager
local Encode = context.Encode
local Resolve = context.Resolve
local Player = context.Players.LocalPlayer
local DragSteps = 10
-- A character within this distance on the ground has reached a point of its path.
local ArriveDistance = 4
local savedCameraType

    local function Numbers(text, count)
        local numbers = {}
        for part in string.gmatch(text, "[^,]+") do
            local value = tonumber(part)
            if not value then return nil end
            table.insert(numbers, value)
        end
        return if #numbers == count then numbers else nil
    end

    local function Describe(instance)
        return instance:GetFullName() .. " [" .. instance.ClassName .. "]"
    end

    -- The point in the world of "x, y, z" or of an instance, and that instance.
    local function Locate(text)
        local numbers = Numbers(text, 3)
        if numbers then return Vector3.new(numbers[1], numbers[2], numbers[3]) end
        local object = Resolve(text)
        if object:IsA("BasePart") then return object.Position, object end
        if object:IsA("Attachment") then return object.WorldPosition, object end
        assert(object:IsA("PVInstance"), Describe(object) .. " has no place in the world.")
        return object:GetPivot().Position, object
    end

    -- The point on the screen of "x, y" or of an instance, its name, and a warning.
    local function Aim(text)
        local numbers = Numbers(text, 2)
        if numbers then return numbers[1], numbers[2], text, "" end

        local object = Resolve(text)
        local isGui = object:IsA("GuiObject")
        local inset = context.GuiService:GetGuiInset().Y
        local x, y
        if isGui then
            local corner, size = object.AbsolutePosition, object.AbsoluteSize
            x, y = corner.X + size.X / 2, corner.Y + size.Y / 2 + inset
        else
            local spot, seen = workspace.CurrentCamera:WorldToViewportPoint((Locate(text)))
            assert(seen, object:GetFullName() .. " is not in view. Turn the camera to it first.")
            x, y = spot.X, spot.Y
        end

        -- GUI positions do not count the top bar, mouse positions do. The topmost object comes first.
        local cover, visible
        for _, item in Player.PlayerGui:GetGuiObjectsAtPosition(x, y - inset) do
            visible = item == object
            if visible then break end
            if item.Active and not cover and not item:IsDescendantOf(object) then cover = item end
        end
        assert(visible or not isGui, object:GetFullName() .. " is not on the screen: it is hidden, or outside.")
        local warning = if cover then " " .. Describe(cover) .. " lies over it and may catch it." else ""
        return x, y, object:GetFullName() .. " (" .. math.round(x) .. ", " .. math.round(y) .. ")", warning
    end

    Bridge:BindToType("mouse", function(data)
        local action = data.action
        assert(action ~= "drag" or data.to, "A drag needs to.")
        local x, y, name, warning = Aim(data.at)
        local toX, toY, toName
        if action == "drag" then toX, toY, toName = Aim(data.to) end
        local button = if data.right then 1 else 0
        local function set(down, atX, atY)
            VirtualInputManager:SendMouseButtonEvent(atX, atY, button, down, nil, 0)
        end

        VirtualInputManager:SendMouseMoveEvent(x, y, nil)
        -- The game notices what is under the mouse on its next frame.
        if action ~= "move" then task.wait(0.05) end
        if action == "click" then
            set(true, x, y)
            task.wait(data.holdSeconds)
            set(false, x, y)
        elseif action == "down" or action == "up" then
            set(action == "down", x, y)
        elseif action == "scroll" then
            for _ = 1, math.abs(data.amount) do
                VirtualInputManager:SendMouseWheelEvent(x, y, data.amount > 0, nil)
                task.wait()
            end
        elseif action == "drag" then
            set(true, x, y)
            local ok, message = pcall(function()
                for step = 1, DragSteps do
                    task.wait(math.max(data.holdSeconds, 0.3) / DragSteps)
                    local part = step / DragSteps
                    VirtualInputManager:SendMouseMoveEvent(x + (toX - x) * part, y + (toY - y) * part, nil)
                end
                task.wait(0.05)
            end)
            set(false, toX, toY)
            if not ok then error(message, 0) end
            return "drag from " .. name .. " to " .. toName .. "." .. warning
        end
        return action .. " at " .. name .. "." .. warning
    end)

    Bridge:BindToType("keyboard", function(data)
        local keys = {}
        -- All names are checked before the first key goes down, so none stays held after an error.
        for index, name in data.keys do
            keys[index] = Enum.KeyCode:FromName(name)
            assert(keys[index], "There is no key " .. name .. ". Use names of Enum.KeyCode, such as E, Space or LeftShift.")
        end
        if data.action ~= "up" then
            for _, key in keys do VirtualInputManager:SendKeyEvent(true, key, false, nil) end
        end
        if data.action == "press" then task.wait(data.holdSeconds) end
        if data.action ~= "down" then
            for index = #keys, 1, -1 do VirtualInputManager:SendKeyEvent(false, keys[index], false, nil) end
        end
        return data.action .. ": " .. table.concat(data.keys, " + ") .. "."
    end)

    local function FlatDistance(from, to)
        return math.sqrt((from.X - to.X) ^ 2 + (from.Z - to.Z) ^ 2)
    end

    local function Walk(character, humanoid, target, deadline)
        local path = context.PathfindingService:CreatePath()
        pcall(function() path:ComputeAsync(character:GetPivot().Position, target) end)
        local points = { { Position = target } }
        if path.Status == Enum.PathStatus.Success then points = path:GetWaypoints() end
        for _, point in points do
            if point.Action == Enum.PathWaypointAction.Jump then humanoid.Jump = true end
            humanoid:MoveTo(point.Position)
            local last, still = character:GetPivot().Position, os.clock()
            while FlatDistance(character:GetPivot().Position, point.Position) > ArriveDistance do
                if humanoid.Health <= 0 or Player.Character ~= character then return "The character died or was replaced." end
                if os.clock() > deadline then return "Out of time." end
                task.wait(0.1)
                local now = character:GetPivot().Position
                if (now - last).Magnitude > 1 then last, still = now, os.clock() end
                if os.clock() - still > 2 then return "Stuck: something is in the way." end
                -- The engine ends a MoveTo after 8 seconds.
                humanoid:MoveTo(point.Position)
            end
        end
        return "Arrived."
    end

    Bridge:BindToType("move-character", function(data)
        local character = Player.Character
        local humanoid = character and character:FindFirstChildOfClass("Humanoid")
        assert(humanoid, "There is no character now.")
        local target, object = Locate(data.to)
        local result
        if data.how == "walk" then
            result = Walk(character, humanoid, target, os.clock() + data.timeoutSeconds)
            if result ~= "Arrived." then humanoid:MoveTo(character:GetPivot().Position) end
        else
            if object then
                local size = if object:IsA("BasePart") then object.Size elseif object:IsA("Model") then object:GetExtentsSize() else nil
                target += Vector3.new(0, (if size then size.Y / 2 else 0) + 3, 0)
            end
            if humanoid.Sit then
                -- A character that still sits would stay with its seat.
                humanoid.Sit = false
                task.wait(0.2)
            end
            character:PivotTo(CFrame.new(target))
            -- Long enough for a server that does not accept it to pull the character back.
            task.wait(1)
            result = "Teleported."
        end
        local spot = character:GetPivot().Position
        local shown = { math.round(spot.X), math.round(spot.Y), math.round(spot.Z) }
        return result .. " The character is at " .. table.concat(shown, ", ") .. ", " .. math.round((spot - target).Magnitude) .. " studs from there."
    end)

    Bridge:BindToType("interact", function(data)
        local object = Resolve(data.path)
        local found
        for _, class in { "ProximityPrompt", "ClickDetector", "TouchTransmitter" } do
            found = if object:IsA(class) then object else object:FindFirstChildWhichIsA(class, true)
            if found then break end
        end
        assert(found, object:GetFullName() .. " holds no ProximityPrompt, ClickDetector or touch part.")
        if found:IsA("ProximityPrompt") then
            fireproximityprompt(found)
        elseif found:IsA("ClickDetector") then
            fireclickdetector(found)
        else
            local character = Player.Character
            local root = character and character:FindFirstChild("HumanoidRootPart")
            assert(root, "There is no character now.")
            firetouchinterest(root, found.Parent, 0)
            task.wait()
            firetouchinterest(root, found.Parent, 1)
        end
        return "Used " .. Describe(found) .. "."
    end)

    Bridge:BindToType("camera", function(data)
        local camera = workspace.CurrentCamera
        if not data.at then
            camera.CameraType, savedCameraType = savedCameraType or Enum.CameraType.Custom, nil
            return "The camera is back with the game."
        end
        local target = Locate(data.at)
        local from = if data.from then Locate(data.from) else target + Vector3.new(0.6, 0.5, 0.6) * data.distance
        savedCameraType = savedCameraType or camera.CameraType
        camera.CameraType = Enum.CameraType.Scriptable
        camera.CFrame = CFrame.lookAt(from, target)
        -- Two frames, so that a game that moves the camera itself is seen.
        task.wait()
        task.wait()
        local held = (camera.CFrame.Position - from).Magnitude < 1
        return "The camera looks at " .. Encode.value(target) .. " from " .. Encode.value(from) .. "."
            .. (if held then "" else " The game moves the camera itself and took it back.")
    end)

    Bridge:BindToType("inspect-instance", function(data)
        local object = Resolve(data.path)
        local filter = data.filter and string.lower(data.filter)
        local function wanted(name)
            return not filter or string.find(string.lower(name), filter, 1, true) ~= nil
        end
        local made, fresh = pcall(Instance.new, object.ClassName)
        local lines = {}
        for _, property in context.ReflectionService:GetPropertiesOfClass(object.ClassName) do
            local name = property.Name
            if name == "Name" or name == "Parent" or name == "ClassName" or not wanted(name) then continue end
            local ok, value = pcall(function() return object[name] end)
            if not ok or value == nil then continue end
            if made and not data.all and not filter then
                local known, default = pcall(function() return fresh[name] end)
                if known and default == value then continue end
            end
            table.insert(lines, name .. " = " .. Encode.value(value, 200))
        end
        if made then fresh:Destroy() end
        table.sort(lines)
        table.insert(lines, 1, Describe(object))

        local attributes = {}
        for name, value in object:GetAttributes() do
            if wanted(name) then table.insert(attributes, name .. " = " .. Encode.value(value, 200)) end
        end
        table.sort(attributes)
        if #attributes > 0 then
            table.insert(lines, "Attributes:")
            table.move(attributes, 1, #attributes, #lines + 1, lines)
        end
        if filter and #lines == 1 then table.insert(lines, "No property or attribute has '" .. data.filter .. "' in its name.") end
        local tags = object:GetTags()
        if #tags > 0 and not filter then table.insert(lines, "Tags: " .. table.concat(tags, ", ")) end
        return table.concat(lines, "\n")
    end)
end
