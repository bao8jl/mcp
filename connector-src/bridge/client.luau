return function(context)
local HttpService = context.HttpService
local BridgeURL = context.BridgeURL
local WebSocketAvailable = context.WebSocketAvailable
local GetRegistrationInfo = context.GetRegistrationInfo
local GuiService = context.GuiService
local Encode = context.Encode
local WebSocketConnectTimeout = 5
local WebSocketRegisterTimeout = 5
local WebSocketPingInterval = 5
local WebSocketStaleTimeout = 20
local WebSocketShortSessionSeconds = 30
local WebSocketMaxFailures = 3
local WebSocketRetryAfterSeconds = 300
local HttpMaxPollFailures = 5
local TransportState = { webSocketFailures = 0, httpOnlyUntil = 0 }

--// Base Bridge Class \\--
local BaseBridge = {}; do
    BaseBridge.__index = BaseBridge
    
    function BaseBridge:BindToType(type, callback)
        self.Callbacks[type] = callback
    end

    --// Every command gets an answer, or the tool that sent it waits for its timeout.
    --// A callback returns text, or a value to write as text, and optional extra fields \\--
    function BaseBridge:HandleMessage(data)
        local callback = self.Callbacks[data.type]
        local response = {}
        if callback then
            local success, result, fields = pcall(callback, data)
            if not success then
                response.error = tostring(result)
            else
                response.output = if type(result) == "string" then result else Encode.values({ result, n = 1 })
                for name, value in fields or {} do response[name] = value end
            end
        else
            response.error = "This connector does not know '" .. tostring(data.type) .. "'. Load the current connector.luau."
        end

        --// A kick or a lost connection leaves the client running with only a message on the screen \\--
        local shown, message = pcall(GuiService.GetErrorMessage, GuiService)
        if shown and message ~= "" then response.gameError = message end
        for name, value in response do response[name] = Encode.clean(tostring(value)) end
        response.id = data.id
        return response
    end

    function BaseBridge:IsAlive()
        local alive
        task.spawn(function()
            local ok, response = pcall(request, { Url = "http://" .. BridgeURL .. "/api/server-info", Method = "GET" })
            alive = ok and response.StatusCode == 200
        end)

        local deadline = os.clock() + 5
        while alive == nil and os.clock() < deadline do task.wait(0.05) end
        return alive == true
    end
end

--// WebSocket Bridge \\--
local WebSocketBridge = setmetatable({}, {__index = BaseBridge}); do
    WebSocketBridge.__index = WebSocketBridge

    function WebSocketBridge.new(bindHandlers)
        local self = setmetatable({}, WebSocketBridge)

        --// Connect to the server with timeout \\--
        local wsConnection = nil
        local connectionThread = task.spawn(function()
            local success, result = pcall(function()
                return WebSocket.connect("ws://" .. BridgeURL)
            end)
            if success then
                wsConnection = result
            end
        end)

        local connectionStart = os.clock()
        repeat
            task.wait(0.05)
        until wsConnection ~= nil or os.clock() - connectionStart > WebSocketConnectTimeout

        if wsConnection == nil then
            pcall(task.cancel, connectionThread)
            error("WebSocket connection timed out after " .. WebSocketConnectTimeout .. " seconds")
        end

        self.WebSocket = wsConnection
        self.Connected = true
        self.Callbacks = {}
        self.ClientId = nil
        self.Transport = "ws"
        self.ConnectedAt = os.clock()
        self.LastReceivedAt = os.clock()
        self.HeartbeatSupported = false
        bindHandlers(self)

        --// On Message \\--
        self.MessageConnection = self.WebSocket.OnMessage:Connect(function(message)
            self.LastReceivedAt = os.clock()

            local decodedOk, data = pcall(HttpService.JSONDecode, HttpService, message)
            if not decodedOk or type(data) ~= "table" then
                return
            end

            if data.type == "registered" then
                self.ClientId = data.clientId
                return
            end

            if data.type == "pong" then
                self.HeartbeatSupported = true
                return
            end

            task.spawn(function()
                self:Send(self:HandleMessage(data))
            end)
        end)

        --// On Close \\--
        self.CloseConnection = self.WebSocket.OnClose:Connect(function()
            self.Connected = false
        end)

        --// Send registration \\--
        if not self:Send(GetRegistrationInfo()) then
            self:Close()
            error("Failed to send WebSocket registration.")
        end

        local registerStart = os.clock()
        repeat
            task.wait(0.05)
        until (
            self.ClientId ~= nil or
            not self.Connected or
            os.clock() - registerStart > WebSocketRegisterTimeout
        )

        if self.ClientId == nil then
            self:Close()
            error("WebSocket registration was not acknowledged.")
        end

        --// Heartbeat \\--
        self.HeartbeatThread = task.spawn(function()
            local consecutiveFailures = 0
            while self.Connected do
                task.wait(WebSocketPingInterval)
                if not self.Connected then
                    break
                end

                if not self:Send({ type = "ping" }) then
                    self.Connected = false
                    break
                end

                if self.HeartbeatSupported then
                    if os.clock() - self.LastReceivedAt > WebSocketStaleTimeout then
                        self.Connected = false
                        break
                    end
                elseif os.clock() - self.LastReceivedAt > WebSocketStaleTimeout then
                    if self:IsAlive() then
                        consecutiveFailures = 0
                    else
                        consecutiveFailures += 1
                        if consecutiveFailures >= 3 then
                            self.Connected = false
                            break
                        end
                    end
                end
            end
        end)

        return self
    end

    function WebSocketBridge:Send(payload)
        if not self.Connected then
            return false
        end

        local encodedOk, encoded = pcall(HttpService.JSONEncode, HttpService, payload)
        if not encodedOk then
            return false
        end

        local sentOk = pcall(function()
            self.WebSocket:Send(encoded)
        end)
        if not sentOk then
            self.Connected = false
        end

        return sentOk
    end

    function WebSocketBridge:Close()
        self.Connected = false

        if self.HeartbeatThread and coroutine.running() ~= self.HeartbeatThread then
            pcall(task.cancel, self.HeartbeatThread)
        end

        if self.MessageConnection then
            pcall(function()
                self.MessageConnection:Disconnect()
            end)
        end

        if self.CloseConnection then
            pcall(function()
                self.CloseConnection:Disconnect()
            end)
        end

        pcall(function()
            self.WebSocket:Close()
        end)
    end

end

--// HTTP Polling Bridge \\--
local HTTPBridge = setmetatable({}, {__index = BaseBridge}); do
    HTTPBridge.__index = HTTPBridge
    
    function HTTPBridge.new(bindHandlers)
        local self = setmetatable({}, HTTPBridge)

        self.Connected = true
        self.Callbacks = {}
        self.PollInterval = 0.1
        self.ClientId = nil
        self.Transport = "http"
        bindHandlers(self)

        if not self:Register() then
            self.Connected = false
            error("Failed to register with the bridge server over HTTP.")
        end

        --// Start polling thread \\--
        self.PollThread = task.spawn(function()
            local consecutiveFailures = 0

            while self.Connected do
                local gotCommands = false
                local success, statusCode = pcall(function()
                    local response = request({
                        Url = "http://" .. BridgeURL .. "/poll?clientId=" .. HttpService:UrlEncode(self.ClientId),
                        Method = "GET"
                    })

                    if response.StatusCode ~= 204 and response.StatusCode ~= 200 then
                        return response.StatusCode
                    end

                    if response.Body and response.Body ~= "" then
                        local data = HttpService:JSONDecode(response.Body)
                        local commands = {}
                        if typeof(data) == "table" and data.type == nil and #data > 0 then
                            commands = data
                        elseif typeof(data) == "table" and data.type ~= nil then
                            commands = { data }
                        end

                        for _, command in ipairs(commands) do
                            gotCommands = true
                            task.spawn(function()
                                self:Respond(self:HandleMessage(command))
                            end)
                        end
                    end

                    return response.StatusCode
                end)

                if success and (statusCode == 200 or statusCode == 204) then
                    consecutiveFailures = 0
                elseif success and statusCode == 404 then
                    self.Connected = false
                    break
                else
                    consecutiveFailures += 1
                    if consecutiveFailures >= HttpMaxPollFailures then
                        self.Connected = false
                        break
                    end

                    task.wait(math.min(0.25 * 2 ^ consecutiveFailures, 4))
                end

                if self.RetryWebSocketAt and os.clock() >= self.RetryWebSocketAt then
                    self.Connected = false
                    break
                end

                if not gotCommands then
                    task.wait(self.PollInterval)
                end
            end
        end)

        return self
    end

    function HTTPBridge:Register()
        local ok, clientId = pcall(function()
            local regResponse = request({
                Url = "http://" .. BridgeURL .. "/register",
                Method = "POST",
                Headers = { ["Content-Type"] = "application/json" },
                Body = HttpService:JSONEncode(GetRegistrationInfo()),
            })
            if regResponse.StatusCode ~= 200 or not regResponse.Body then
                return nil
            end

            local regData = HttpService:JSONDecode(regResponse.Body)
            if type(regData) ~= "table" or type(regData.clientId) ~= "string" then
                return nil
            end

            return regData.clientId
        end)

        if not ok or clientId == nil then
            return false
        end

        self.ClientId = clientId
        return true
    end

    function HTTPBridge:Respond(result)
        local body = HttpService:JSONEncode(result)

        for attempt = 1, 3 do
            local ok, response = pcall(request, {
                Url = "http://" .. BridgeURL .. "/respond",
                Method = "POST",
                Headers = { ["Content-Type"] = "application/json" },
                Body = body,
            })
            if ok and type(response) == "table" and response.StatusCode == 200 then
                return true
            end

            task.wait(0.25 * attempt)
        end

        return false
    end

    function HTTPBridge:Close()
        self.Connected = false
    end
end

--// Create Bridge \\--
local function CanUseWebSocket()
    return WebSocketAvailable and os.clock() >= TransportState.httpOnlyUntil
end

local function RecordWebSocketFailure()
    TransportState.webSocketFailures += 1

    if TransportState.webSocketFailures >= WebSocketMaxFailures then
        TransportState.webSocketFailures = 0
        TransportState.httpOnlyUntil = os.clock() + WebSocketRetryAfterSeconds
    end
end

local function RecordBridgeEnded(bridge)
    if bridge.Transport ~= "ws" then
        return
    end

    if os.clock() - bridge.ConnectedAt < WebSocketShortSessionSeconds then
        RecordWebSocketFailure()
    else
        TransportState.webSocketFailures = 0
    end
end

--// The handlers are bound before the client registers, because commands may follow at once \\--
local function CreateBridge(bindHandlers)
    -- A server that is off says nothing about the WebSocket, so it is not counted as a failure of it.
    assert(BaseBridge:IsAlive(), "The server is off.")

    if CanUseWebSocket() then
        local success, bridge = pcall(WebSocketBridge.new, bindHandlers)
        if success then
            return bridge
        end

        RecordWebSocketFailure()
    end

    local bridge = HTTPBridge.new(bindHandlers)
    if WebSocketAvailable then
        bridge.RetryWebSocketAt = math.max(TransportState.httpOnlyUntil, os.clock() + 60)
    end

    return bridge
end

return {
    CreateBridge = CreateBridge,
    RecordBridgeEnded = RecordBridgeEnded,
}
end
