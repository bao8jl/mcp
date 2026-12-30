return function(context, Bridge)
local MarketplaceService = context.MarketplaceService
local RobloxReplicatedStorage = context.RobloxReplicatedStorage
local Encode = context.Encode
local Resolve = context.Resolve
local MaxTreeNodes = 300

    local function Detail(instance)
        local property
        if instance:IsA("ValueBase") then
            property = "Value"
        elseif instance:IsA("TextLabel") or instance:IsA("TextButton") or instance:IsA("TextBox") then
            property = "Text"
        else
            return ""
        end
        return " " .. property .. " = " .. Encode.value(instance[property], 80)
    end

    local function Title(instance)
        local children = #instance:GetChildren()
        return instance.Name .. " [" .. instance.ClassName .. "]" .. (if children > 0 then " " .. children else "")
    end

    Bridge:BindToType("search-instances", function(data)
        local found = Resolve(data.root):QueryDescendants(data.selector)
        if #found == 0 then return "0 found." end

        local limit = math.clamp(tonumber(data.limit) or 20, 1, 100)
        local lines = { #found .. " found" .. (if #found > limit then ", the first " .. limit .. ":" else ":") }
        for index = 1, math.min(limit, #found) do
            local instance = found[index]
            local ok, detail = pcall(Detail, instance)
            table.insert(lines, instance:GetFullName() .. " [" .. instance.ClassName .. "]" .. (if ok then detail else ""))
        end
        return table.concat(lines, "\n")
    end)

    Bridge:BindToType("get-game-info", function(data)
        local info = { PlaceId = game.PlaceId, GameId = game.GameId, PlaceVersion = game.PlaceVersion, JobId = game.JobId }
        local named, product = pcall(MarketplaceService.GetProductInfo, MarketplaceService, game.PlaceId)
        if named then
            info.PlaceName = product.Name
            info.Creator = product.Creator.Name
            info.CreatorType = product.Creator.CreatorType
            info.CreatorId = product.Creator.CreatorTargetId
            info.PlaceDescription = if data.includeDescription == true then product.Description else nil
        else
            info.PlaceName = "unknown: " .. tostring(product)
        end
        local typed, serverType = pcall(function() return RobloxReplicatedStorage.GetServerType:InvokeServer() end)
        info.ServerType = if typed then serverType else "unknown: " .. tostring(serverType)
        return Encode.value(info, 5000)
    end)

    Bridge:BindToType("get-descendants-tree", function(data)
        local root = Resolve(data.root)
        local maxDepth = math.clamp(tonumber(data.maxDepth) or 2, 0, 5)
        local maxChildren = math.clamp(tonumber(data.maxChildren) or 20, 1, 30)
        local classFilter = if data.classFilter ~= "" then data.classFilter else nil
        local lines = { Title(root) }

        if data.summaryOnly == true then
            local total, counts, classes = 0, {}, {}
            local function count(parent, depth)
                if depth > maxDepth then return end
                for _, child in parent:GetChildren() do
                    if not classFilter or child:IsA(classFilter) then
                        total += 1
                        if not counts[child.ClassName] then table.insert(classes, child.ClassName) end
                        counts[child.ClassName] = (counts[child.ClassName] or 0) + 1
                    end
                    count(child, depth + 1)
                end
            end
            count(root, 1)
            table.sort(classes, function(left, right)
                if counts[left] ~= counts[right] then return counts[left] > counts[right] end
                return left < right
            end)
            for index, class in classes do classes[index] = class .. " " .. counts[class] end
            local kind = if classFilter then " " .. classFilter else ""
            table.insert(lines, total .. kind .. " below it down to depth " .. maxDepth .. ": " .. table.concat(classes, ", "))
            return table.concat(lines, "\n")
        end

        local budget = MaxTreeNodes
        local function draw(parent, depth)
            local indent = string.rep("  ", depth)
            local children, shown = parent:GetChildren(), 0
            for index, child in children do
                if shown >= maxChildren or budget <= 0 then
                    table.insert(lines, indent .. "... " .. #children - index + 1 .. " more")
                    return
                end
                local wanted = not classFilter or child:IsA(classFilter)
                if not wanted and depth >= maxDepth then continue end

                table.insert(lines, indent .. Title(child))
                local before = #lines
                if depth < maxDepth then draw(child, depth + 1) end
                -- A child of another class is only shown as the way to one that fits.
                if not wanted and #lines == before then
                    table.remove(lines)
                    continue
                end
                shown += 1
                budget -= 1
            end
        end
        if maxDepth > 0 then draw(root, 1) end
        return table.concat(lines, "\n")
    end)
end
