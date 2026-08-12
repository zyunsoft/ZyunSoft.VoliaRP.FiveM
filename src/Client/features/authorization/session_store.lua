-- Локальне сховище credentials авторизаційної сесії FiveM-клієнта.
-- Дані не вважаються довіреними: сервер у будь-якому випадку перевіряє їх через Service.

VoliaClientAuthorizationSessionStore = {}

local sessionIdKey = "volia.authorization.session.id"
local sessionSecretKey = "volia.authorization.session.secret"

local function isNonEmptyString(value)
    return type(value) == "string" and value ~= ""
end

function VoliaClientAuthorizationSessionStore.get()
    local sessionId = GetResourceKvpString(sessionIdKey)
    local sessionSecret = GetResourceKvpString(sessionSecretKey)

    if not isNonEmptyString(sessionId) or not isNonEmptyString(sessionSecret) then
        return nil
    end

    return {
        id = sessionId,
        secret = sessionSecret
    }
end

function VoliaClientAuthorizationSessionStore.save(session)
    if type(session) ~= "table"
        or not isNonEmptyString(session.id)
        or not isNonEmptyString(session.secret) then
        return false
    end

    SetResourceKvp(sessionIdKey, session.id)
    SetResourceKvp(sessionSecretKey, session.secret)
    print("[Volia] Credentials авторизаційної сесії збережено локально")
    return true
end

function VoliaClientAuthorizationSessionStore.clear()
    DeleteResourceKvp(sessionIdKey)
    DeleteResourceKvp(sessionSecretKey)
end
