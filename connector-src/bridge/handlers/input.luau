return function(context, Bridge)
local assert = require("../../utils/assert")
local VirtualInputManager = context.VirtualInputManager
local Encode = context.Encode
local Resolve = context.Resolve
local LeftClick = { "MouseButton1Down", "MouseButton1Up", "MouseButton1Click", "Activated" }
local ClickSignals = { "MouseButton2Down", "MouseButton2Up", "MouseButton2Click", table.unpack(LeftClick) }

    Bridge:BindToType("type-text-box", function(data)
        local textBox = Resolve(data.path)
        assert(textBox:IsA("TextBox"), textBox:GetFullName() .. " is a " .. textBox.ClassName .. ", not a TextBox.")

        textBox:CaptureFocus()
        task.wait(0.05)
        if data.useKeyPress then
            for _, code in utf8.codes(data.text) do
                VirtualInputManager:SendTextInputCharacterEvent(utf8.char(code), nil)
                task.wait()
            end
            task.wait(0.05)
        else
            textBox.Text = data.text
        end
        textBox:ReleaseFocus(data.enter == true)
        return "Typed into " .. textBox:GetFullName() .. ". Its text is now " .. Encode.value(textBox.Text) .. "."
    end)

    Bridge:BindToType("click-button", function(data)
        local button = Resolve(data.path)
        assert(button:IsA("GuiButton"), button:GetFullName() .. " is a " .. button.ClassName .. ", not a GuiButton.")
        assert(typeof(firesignal) == "function", "Your executor does not support 'firesignal', which is required for this command.")

        local signals = LeftClick
        if data.action then
            assert(table.find(ClickSignals, data.action), "Invalid action. Valid actions are: " .. table.concat(ClickSignals, ", "))
            signals = { data.action }
        end

        local listeners, total = {}, 0
        for index, name in signals do
            local count = if type(getconnections) == "function" then #getconnections(button[name]) else "?"
            total += if count == "?" then 1 else count
            listeners[index] = name .. " " .. count
        end
        for _, name in signals do firesignal(button[name]) end
        return "Clicked " .. button:GetFullName() .. ". Listeners: " .. table.concat(listeners, ", ") .. "."
            .. (if total == 0 then " No script listens, so nothing happened." else "")
    end)
end
