-- A copy, because the original is read-only and tests move the clock.
local os = table.clone(os)
local task = {}
function task.spawn(callback, ...)
    local thread = if type(callback) == "thread" then callback else coroutine.create(callback)
    local ok, message = coroutine.resume(thread, ...)
    if not ok then print("thread error: " .. tostring(message)) end
    return thread
end
task.defer = task.spawn
function task.wait(seconds) return seconds or 0 end
function task.delay() end
function task.cancel(thread) coroutine.close(thread) end
local game
local native = typeof
local function typeof(value)
    return if type(value) == "table" and rawget(value, "IsFakeInstance") then "Instance" else native(value)
end
