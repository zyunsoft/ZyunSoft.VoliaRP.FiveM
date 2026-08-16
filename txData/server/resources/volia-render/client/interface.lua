VoliaPreviewInterface = {}

local ready = false
local openPending = false
local pendingScenarios = nil

function VoliaPreviewInterface.close()
    SetNuiFocus(false, false)
    SendNUIMessage({ action = 'close' })
end

function VoliaPreviewInterface.open(canOpen, scenarios)
    if not canOpen then return end
    SetNuiFocus(true, true)
    if not ready then
        openPending = true
        pendingScenarios = scenarios
        return
    end
    SendNUIMessage({ action = 'open', scenarios = scenarios })
end

function VoliaPreviewInterface.progress(current, total)
    SendNUIMessage({ action = 'progress', current = current or 0, total = total or 0 })
end

function VoliaPreviewInterface.complete(message, scenarios)
    SetNuiFocus(true, true)
    SendNUIMessage({ action = 'open', status = message, scenarios = scenarios })
end

function VoliaPreviewInterface.status(message)
    SetNuiFocus(true, true)
    SendNUIMessage({ action = 'open', status = message })
end

RegisterNUICallback('ready', function(_, callback)
    ready = true
    callback({ ok = true })
    if openPending then
        openPending = false
        local scenarios = pendingScenarios
        pendingScenarios = nil
        VoliaPreviewInterface.open(true, scenarios)
    end
end)
