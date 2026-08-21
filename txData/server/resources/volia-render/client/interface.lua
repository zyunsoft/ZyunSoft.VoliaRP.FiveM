VoliaPreviewInterface = {}

local ready = false
local desiredOpen = false
local pendingScenarios = nil
local pendingStatus = nil

local function publishOpen()
    if not ready or not desiredOpen then return false end
    SetNuiFocus(true, true)
    SendNUIMessage({ action = 'open', status = pendingStatus, scenarios = pendingScenarios })
    return true
end

function VoliaPreviewInterface.close()
    desiredOpen = false
    pendingScenarios = nil
    pendingStatus = nil
    SetNuiFocus(false, false)
    SendNUIMessage({ action = 'close' })
end

function VoliaPreviewInterface.open(canOpen, scenarios)
    if not canOpen then return false end
    desiredOpen = true
    pendingStatus = nil
    pendingScenarios = scenarios
    return publishOpen()
end

function VoliaPreviewInterface.progress(current, total)
    desiredOpen = false
    SetNuiFocus(false, false)
    SendNUIMessage({ action = 'progress', current = current or 0, total = total or 0 })
end

function VoliaPreviewInterface.complete(message, scenarios)
    desiredOpen = true
    pendingStatus = message
    pendingScenarios = scenarios
    publishOpen()
end

function VoliaPreviewInterface.status(message)
    desiredOpen = true
    pendingStatus = message
    publishOpen()
end

function VoliaPreviewInterface.onResourceStop()
    ready = false
    desiredOpen = false
    pendingScenarios = nil
    pendingStatus = nil
end

RegisterNUICallback('ready', function(_, callback)
    ready = true
    callback({ ok = true })
    publishOpen()
end)
