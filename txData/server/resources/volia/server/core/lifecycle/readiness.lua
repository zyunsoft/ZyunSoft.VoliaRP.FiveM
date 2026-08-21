VoliaResourceReadiness = {}

local waitTimeoutMilliseconds = 30000
local disconnectGracePeriodMilliseconds = 30000
local disconnectPlayersWhenUnavailable = GetConvarInt("Service__DisconnectPlayersWhenUnavailable", 0) == 1
local failureGeneration = 0
local disconnectScheduled = false

local function isReady()
    return VoliaServerState.getValue("resourceLifecycle") == "ready"
end

function VoliaResourceReadiness.waitForReady(deferrals)
    deferrals.defer()
    Citizen.Wait(0)

    local deadline = GetGameTimer() + waitTimeoutMilliseconds
    while not isReady() and GetGameTimer() < deadline do
        deferrals.update("Очікуємо готовність сервера...")
        Citizen.Wait(1000)
    end

    if isReady() then
        deferrals.done()
        return true
    end

    deferrals.done("Сервер наразі не готовий. Спробуйте підключитися пізніше.")
    return false
end

function VoliaResourceReadiness.markReady()
    failureGeneration = failureGeneration + 1
    disconnectScheduled = false
end

function VoliaResourceReadiness.markUnavailable(reason)
    if not disconnectPlayersWhenUnavailable then return false end
    if disconnectScheduled then
        return false
    end

    failureGeneration = failureGeneration + 1
    local currentFailureGeneration = failureGeneration
    disconnectScheduled = true

    Citizen.SetTimeout(disconnectGracePeriodMilliseconds, function()
        disconnectScheduled = false

        if currentFailureGeneration ~= failureGeneration or isReady() then
            return
        end

        local message = reason or "Сервер втратив зв'язок із Service."
        for _, playerSource in ipairs(GetPlayers()) do
            DropPlayer(playerSource, message)
        end
    end)
    return true
end
