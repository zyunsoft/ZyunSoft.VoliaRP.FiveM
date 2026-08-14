-- Періодично перевіряє доступність і авторизацію Volia Service.

VoliaServiceMonitor = {}

local pingIntervalMilliseconds = 10000
local isRunning = false
local isRequestInFlight = false

local function transition(stateKey, value, reason)
    if VoliaServerState.getValue(stateKey) ~= value then
        VoliaStateDispatcher.transition(stateKey, value, reason)
    end
end

local function markConnecting()
    if VoliaServerState.getValue("service") ~= "connected" then
        transition("service", "connecting", "перевірка доступності Service")
    end

    if VoliaServerState.getValue("authorization") ~= "authorized" then
        transition("authorization", "pending", "перевірка токена Service")
    end
end

local function markReady()
    transition("service", "connected", "ping Service успішний")
    transition("authorization", "authorized", "токен Service підтверджено")
    VoliaStateDispatcher.clearError("service")
    VoliaStateDispatcher.clearError("authorization")
    transition("resourceLifecycle", "ready", "залежність Service доступна")
    VoliaResourceReadiness.markReady()
end

local function markUnavailable(error)
    if error.status == 401 or error.status == 403 then
        transition("service", "connected", "Service доступний, але авторизація відхилена")
        transition("authorization", "denied", "Service відхилив токен")
        VoliaStateDispatcher.clearError("service")
        VoliaStateDispatcher.setError("authorization", {
            code = "authorization_denied",
            message = "Service відхилив токен доступу",
            status = error.status,
            occurredAt = os.time()
        })
    else
        transition("service", "degraded", error.message or "Service недоступний")
        transition("authorization", "unknown", "неможливо перевірити токен Service")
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

    transition("resourceLifecycle", "degraded", error.message or "залежність Service недоступна")
    VoliaResourceReadiness.markUnavailable(
        "Сервер втратив доступ до Service. Підключення буде закрито.")

    print(("[Volia] Перевірка Service не пройдена: %s")
        :format(error.message or "невідома помилка"))
end

function VoliaServiceMonitor.reportError(error)
    markUnavailable(error)
end

local function ping()
    if isRequestInFlight then return end
    isRequestInFlight = true
    markConnecting()

    ServiceClient.get("/api/server/ping", function(_, error)
        isRequestInFlight = false
        if not isRunning then return end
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
        while isRunning do
            ping()
            Citizen.Wait(pingIntervalMilliseconds)
        end
    end)
end

function VoliaServiceMonitor.stop()
    isRunning = false
    isRequestInFlight = false
end
