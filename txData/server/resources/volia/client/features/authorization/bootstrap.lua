-- Запускає первинний authorization flow після отримання guest-state.
-- Спочатку пробує відновити сесію з локального FiveM KVP.

VoliaClientAuthorizationBootstrap = {}

local automaticAuthorizationRequested = false
local sessionRestoreRequested = false

function VoliaClientAuthorizationBootstrap.clear()
    automaticAuthorizationRequested = false
    sessionRestoreRequested = false
end

function VoliaClientAuthorizationBootstrap.onPlayerStateChanged(playerState)
    if type(playerState) ~= "table" or playerState.lifecycle ~= "guest" then
        return
    end

    if playerState.authorization == "session_terminated" then
        VoliaClientAuthorizationBootstrap.clear()
        return
    end

    if playerState.authorization ~= "required" or automaticAuthorizationRequested or sessionRestoreRequested then
        return
    end

    sessionRestoreRequested = true
    local session = VoliaClientAuthorizationSessionStore.get()
    if session ~= nil then
        print("[Volia] Знайдено збережену сесію, пробуємо відновити авторизацію")
        VoliaRequestBus.send("authorization.resumeSession", session)
        return
    end

    print("[Volia] Збереженої сесії немає, запускаємо нову авторизацію")
    automaticAuthorizationRequested = true
    VoliaRequestBus.send("authorization.startByIdentifiers")
end

RegisterNetEvent("volia:request:response", function(result)
    if type(result) ~= "table" or result.action ~= "authorization.resumeSession" then
        return
    end

    if result.success then
        if type(result.data) == "table" and result.data.status ~= "authorized" then
            print("[Volia] Для збереженої сесії потрібна двоетапна автентифікація")
        else
            print("[Volia] Авторизацію відновлено зі збереженої сесії")
        end
        return
    end

    print(("[Volia] Збережена сесія недійсна: %s"):format(tostring(result.message)))
    VoliaClientAuthorizationSessionStore.clear()
    sessionRestoreRequested = false
    automaticAuthorizationRequested = true
    VoliaRequestBus.send("authorization.startByIdentifiers")
end)
