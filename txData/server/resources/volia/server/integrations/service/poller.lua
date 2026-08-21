VoliaServicePoller = {}

local resourceRuntime = VoliaResourceRuntime
local logger = VoliaLogger
local pollIntervalMilliseconds = 1000
local errorRetryIntervalMilliseconds = 5000
local take = 50
local leaseSeconds = 45
local isRunning = false
local isRequestInFlight = false

local function isServiceReady()
    return resourceRuntime.isActive()
        and VoliaServerState.getValue("service") == "connected"
        and VoliaServerState.getValue("authorization") == "authorized"
end

local function acknowledge(event, callback)
    ServiceClient.post(
        "/api/server/service-events/ack",
        { eventId = event.id },
        function(_, error)
            if error ~= nil then
                callback(false, error.message or "Не вдалося підтвердити service event")
                return
            end

            callback(true)
        end)
end

local function processEvents(events, index, callback)
    if index > #events then
        callback(true)
        return
    end

    local event = events[index]

    logger.debug(("Отримано service event '%s' (%s), спроба %s")
        :format(tostring(event.type), tostring(event.id), tostring(event.attemptCount)))
    VoliaServiceEventDispatcher.dispatch(event, function(success, errorMessage)
        if not success then
            callback(false, errorMessage)
            return
        end

        acknowledge(event, function(acknowledged, error)
            if not acknowledged then
                callback(false, error)
                return
            end

            logger.debug(("Підтверджено service event '%s' (%s)")
                :format(tostring(event.type), tostring(event.id)))

            processEvents(events, index + 1, callback)
        end)
    end)
end

local function poll(callback)
    if not isServiceReady() then
        callback(true)
        return
    end

    ServiceClient.post(
        "/api/server/service-events/poll",
        {
            take = take,
            leaseSeconds = leaseSeconds
        },
        function(response, error, statusCode)
            if not resourceRuntime.isActive() then return end
            if error ~= nil then
                VoliaServiceMonitor.reportError(error)
                callback(false, error.message or "Не вдалося отримати service events")
                return
            end

            if statusCode == 204 and type(response) == "table" then
                callback(true)
                return
            end

            if type(response) ~= "table" or type(response.events) ~= "table" or #response.events > take then
                local responseType = type(response)
                local responseKeys = ""

                if responseType == "table" then
                    local keys = {}
                    for key in pairs(response) do
                        keys[#keys + 1] = tostring(key)
                    end
                    responseKeys = #keys > 0 and ("; поля: " .. table.concat(keys, ", ")) or "; полів немає"
                end

                callback(false, ("Service повернув некоректну відповідь poll (HTTP %s, тип: %s%s)")
                    :format(tostring(statusCode or "невідомо"), responseType, responseKeys))
                return
            end

            processEvents(response.events, 1, callback)
        end)
end

function VoliaServicePoller.start()
    if isRunning then
        return
    end

    isRunning = true

    Citizen.CreateThread(function()
        while isRunning and resourceRuntime.isActive() do
            if isRequestInFlight then
                Citizen.Wait(errorRetryIntervalMilliseconds)
            else
                isRequestInFlight = true
                local pollFailed = false

                poll(function(success, errorMessage)
                    if not resourceRuntime.isActive() then return end
                    isRequestInFlight = false
                    pollFailed = not success

                    if not success and errorMessage ~= nil then
                        logger.warn(("Poll service events не виконано: %s")
                            :format(errorMessage))
                    end
                end)

                while isRequestInFlight and isRunning do
                    Citizen.Wait(50)
                end

                Citizen.Wait(pollFailed and errorRetryIntervalMilliseconds or pollIntervalMilliseconds)
            end
        end
    end)
end

function VoliaServicePoller.stop()
    isRunning = false
    isRequestInFlight = false
end
