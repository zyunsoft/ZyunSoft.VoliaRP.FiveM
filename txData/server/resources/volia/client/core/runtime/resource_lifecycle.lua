VoliaClientRuntime = {}

local active = true
local generation = 0

function VoliaClientRuntime.isActive()
    return active
end

function VoliaClientRuntime.captureGeneration()
    return generation
end

function VoliaClientRuntime.isCurrent(capturedGeneration)
    return active and generation == capturedGeneration
end

function VoliaClientRuntime.stop()
    if not active then return false end
    active = false
    generation = generation + 1
    return true
end
