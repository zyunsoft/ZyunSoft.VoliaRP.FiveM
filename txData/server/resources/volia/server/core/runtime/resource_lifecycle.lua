VoliaResourceRuntime = {}

local active = true
local generation = 0

function VoliaResourceRuntime.isActive()
    return active
end

function VoliaResourceRuntime.captureGeneration()
    return generation
end

function VoliaResourceRuntime.isCurrent(capturedGeneration)
    return active and generation == capturedGeneration
end

function VoliaResourceRuntime.stop()
    if not active then return false end
    active = false
    generation = generation + 1
    return true
end
