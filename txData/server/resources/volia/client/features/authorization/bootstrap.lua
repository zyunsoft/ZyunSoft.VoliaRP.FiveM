-- Запускає первинний authorization flow після отримання guest-state.
-- Спочатку пробує відновити сесію з локального FiveM KVP.

VoliaClientAuthorizationBootstrap = {}

local automaticAuthorizationRequested = false
local sessionRestoreRequested = false
local authorizationAttemptGeneration = 0
local authorizationAttemptTimeoutMilliseconds = 10000

local function invalidateAuthorizationAttempt()
    authorizationAttemptGeneration = authorizationAttemptGeneration + 1
end

local function scheduleAuthorizationAttemptTimeout(kind)
    local generation = authorizationAttemptGeneration

    Citizen.SetTimeout(authorizationAttemptTimeoutMilliseconds, function()
        if generation ~= authorizationAttemptGeneration then
            return
        end

        if kind == "session" and sessionRestoreRequested then
            print("[Volia] Відновлення сесії не відповіло вчасно, запускаємо нову перевірку")
            VoliaClientAuthorizationSessionStore.clear()
            sessionRestoreRequested = false
            automaticAuthorizationRequested = false
            VoliaRequestBus.send("authorization.startByIdentifiers")
            automaticAuthorizationRequested = true
            scheduleAuthorizationAttemptTimeout("authorization")
            return
        end

        if kind == "authorization" and automaticAuthorizationRequested then
            print("[Volia] Запуск авторизації не відповів вчасно, повторюємо запит")
            automaticAuthorizationRequested = false
            sessionRestoreRequested = false
            VoliaRequestBus.send("authorization.startByIdentifiers")
            automaticAuthorizationRequested = true
            scheduleAuthorizationAttemptTimeout("authorization")
        end
    end)
end

function VoliaClientAuthorizationBootstrap.clear()
    invalidateAuthorizationAttempt()
    automaticAuthorizationRequested = false
    sessionRestoreRequested = false
end

function VoliaClientAuthorizationBootstrap.onPlayerStateChanged(playerState)
    if type(playerState) ~= "table" or playerState.lifecycle ~= "guest" then
        invalidateAuthorizationAttempt()
        return
    end

    if playerState.authorization == "session_terminated" then
        VoliaClientAuthorizationBootstrap.clear()
        return
    end

    if playerState.authorization ~= "required" then
        invalidateAuthorizationAttempt()
        return
    end

    if automaticAuthorizationRequested or sessionRestoreRequested then
        return
    end

    local session = VoliaClientAuthorizationSessionStore.get()
    if session ~= nil then
        sessionRestoreRequested = true
        print("[Volia] Знайдено збережену сесію, пробуємо відновити авторизацію")
        VoliaRequestBus.send("authorization.resumeSession", session)
        scheduleAuthorizationAttemptTimeout("session")
        return
    end

    print("[Volia] Збереженої сесії немає, запускаємо нову авторизацію")
    automaticAuthorizationRequested = true
    VoliaRequestBus.send("authorization.startByIdentifiers")
    scheduleAuthorizationAttemptTimeout("authorization")
end

RegisterNetEvent("volia:request:response", function(result)
    if type(result) ~= "table" or result.action ~= "authorization.resumeSession" then
        return
    end

    if result.success then
        invalidateAuthorizationAttempt()
        if type(result.data) == "table" and result.data.status ~= "authorized" then
            print("[Volia] Для збереженої сесії потрібна двоетапна автентифікація")
        else
            print("[Volia] Авторизацію відновлено зі збереженої сесії")
        end
        return
    end

    print(("[Volia] Збережена сесія недійсна: %s"):format(tostring(result.message)))
    invalidateAuthorizationAttempt()
    VoliaClientAuthorizationSessionStore.clear()
    sessionRestoreRequested = false
    automaticAuthorizationRequested = true
    VoliaRequestBus.send("authorization.startByIdentifiers")
    scheduleAuthorizationAttemptTimeout("authorization")
end)
