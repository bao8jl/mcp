-- Finds the Instance named by a Luau expression, or by a path as GetFullName writes it.
local ShownChildren = 10

local function walk(parent, rest, best)
    for _, child in parent:GetChildren() do
        local name = child.Name
        if name == rest then return child end
        if name == "" or string.sub(rest, 1, #name + 1) ~= name .. "." then continue end

        -- Names may hold dots and repeat, so every child that fits is tried.
        local remaining = string.sub(rest, #name + 2)
        if #remaining < #best.rest then
            best.instance, best.rest = child, remaining
        end
        local found = walk(child, remaining, best)
        if found then return found end
    end
    return nil
end

return function(path)
    local chunk, message = loadstring("return " .. path, "=path")
    if chunk then
        local ok, value = pcall(chunk)
        if ok and typeof(value) == "Instance" then return value end
        message = if ok then "it is a " .. typeof(value) .. ", not an Instance" else value
    end

    local rest = string.gsub(path, "^game%.", "")
    local best = { instance = game, rest = rest }
    local found = walk(game, rest, best)
    if found then return found end
    if string.find(path, "[%(%[:]") then
        error("Cannot evaluate '" .. path .. "': " .. tostring(message), 0)
    end

    local names = {}
    for _, child in best.instance:GetChildren() do
        if #names >= ShownChildren then break end
        if not table.find(names, child.Name) then table.insert(names, child.Name) end
    end
    local parent = if best.instance == game then "game" else best.instance:GetFullName()
    error("No '" .. best.rest .. "' in " .. parent .. ". Its children: " .. table.concat(names, ", "), 0)
end
