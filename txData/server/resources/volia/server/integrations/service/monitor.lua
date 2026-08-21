VoliaServiceMonitor = {}

local resourceRuntime = VoliaResourceRuntime
local logger = VoliaLogger
local pingIntervalMilliseconds = 10000
local repeatedErrorLogIntervalSeconds = 60
local isRunning = false
local isRequestInFlight = false
local lastUnavailableSignature = nil
local lastUnavailableLogAt = 0

local function transition(stateKey, value, reason)
    if not resourceRuntime.isActive() then return false end
    if VoliaServerState.getValue(stateKey) ~= value then
        return VoliaStateDispatcher.transition(stateKey, value, reason)
    end
    return false
end

local function markConnecting()
    if VoliaServerState.getValue("service") == "disconnected" then
        transition("service", "connecting", "перевірка доступності Service")
    end

    if VoliaServerState.getValue("authorization") == "unknown"
        and VoliaServerState.getValue("service") == "connecting" then
        transition("authorization", "pending", "перевірка токена Service")
    end
end

local function markReady()
    lastUnavailableSignature = nil
    lastUnavailableLogAt = 0
    transition("service", "connected", "ping Service успішний")
    transition("authorization", "authorized", "токен Service підтверджено")
    VoliaStateDispatcher.clearError("service")
    VoliaStateDispatcher.clearError("authorization")
    transition("resourceLifecycle", "ready", "залежність Service доступна")
    VoliaResourceReadiness.markReady()
end

local function markUnavailable(error)
    error = type(error) == "table" and error or { message = tostring(error or "Service недоступний") }
    local signature = table.concat({
        tostring(error.status or ""),
        tostring(error.code or ""),
        tostring(error.message or "Service недоступний")
    }, ":")
    local repeated = signature == lastUnavailableSignature
    lastUnavailableSignature = signature

    if error.status == 401 or error.status == 403 then
        transition("service", "connected", "Service доступний, але авторизація відхилена")
        transition("authorization", "denied", "Service відхилив токен")
        VoliaStateDispatcher.clearError("service")
        if not repeated then
            VoliaStateDispatcher.setError("authorization", {
                code = "authorization_denied",
                message = "Service відхилив токен доступу",
                status = error.status,
                occurredAt = os.time()
            })
        end
    else
        transition("service", "degraded", error.message or "Service недоступний")
        transition("authorization", "unknown", "неможливо перевірити токен Service")
        if not repeated then
            VoliaStateDispatcher.setError("service", {
                code = error.status and "service_http_error" or "service_unavailable",
                message = error.message or "Service недоступний",
                status = error.status,
                occurredAt = os.time()
            })
            VoliaStateDispatcher.setError("authorization", {
                code = "authorization_unknown",
                message = "Не вдалося перевірити авторизацію Service",
                occurredAt = os.time()
            })
        end
    end

    transition("resourceLifecycle", "degraded", error.message or "залежність Service недоступна")
    VoliaResourceReadiness.markUnavailable(
        "Сервер втратив доступ до Service. Підключення буде закрито.")

    local now = os.time()
    if not repeated or now - lastUnavailableLogAt >= repeatedErrorLogIntervalSeconds then
        lastUnavailableLogAt = now
        logger.warn(("Перевірка Service не пройдена: %s")
            :format(error.message or "невідома помилка"))
    end
end

function VoliaServiceMonitor.reportError(error)
    markUnavailable(error)
end

local function ping()
    if not resourceRuntime.isActive() or isRequestInFlight then return end
    isRequestInFlight = true
    markConnecting()

    ServiceClient.get("/api/server/ping", function(_, error)
        isRequestInFlight = false
        if not isRunning or not resourceRuntime.isActive() then return end
        if error ~= nil then
            markUnavailable(error)
            return
        end

        markReady()
    end)
end

function VoliaServiceMonitor.start()
    if isRunning then
        return
    end

    isRunning = true

    Citizen.CreateThread(function()
        while isRunning and resourceRuntime.isActive() do
            ping()
            Citizen.Wait(pingIntervalMilliseconds)
        end
    end)
end

function VoliaServiceMonitor.stop()
    isRunning = false
    isRequestInFlight = false
end
