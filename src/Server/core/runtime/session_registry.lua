-- Лише runtime-прив'язка service session до активного FiveM-гравця.
-- Джерело істини для сесій знаходиться в Service.

VoliaRuntimeSessionRegistry = {}

local sessionsByPlayer = {}
local playerBySessionId = {}
local playerByExternalUserId = {}

function VoliaRuntimeSessionRegistry.bind(playerSource, session, user)
    assert(type(playerSource) == "number", "Для runtime-сесії потрібен player source")
    assert(type(session) == "table" and type(session.id) == "string" and session.id ~= "", "Потрібен service session id")
    assert(type(session.secret) == "string" and session.secret ~= "", "Потрібен service session secret")
    assert(type(user) == "table" and type(user.externalUserId) == "string", "Потрібен runtime-користувач")

    VoliaRuntimeSessionRegistry.clearPlayer(playerSource)

    local stored = {
        id = session.id,
        secret = session.secret,
        externalUserId = user.externalUserId,
        userId = user.userId,
        validatedUntil = os.time() + 300
    }

    sessionsByPlayer[playerSource] = stored
    playerBySessionId[stored.id] = playerSource
    playerByExternalUserId[stored.externalUserId] = playerSource
    return stored
end

function VoliaRuntimeSessionRegistry.getByPlayer(playerSource)
    return sessionsByPlayer[playerSource]
end

function VoliaRuntimeSessionRegistry.isValidationCurrent(playerSource)
    local session = sessionsByPlayer[playerSource]
    return session ~= nil and session.validatedUntil > os.time()
end

function VoliaRuntimeSessionRegistry.markValidated(playerSource, validation)
    local session = sessionsByPlayer[playerSource]
    if session == nil or session.id ~= validation.sessionId then return false end
    session.externalUserId = validation.externalUserId
    session.userId = validation.userId
    session.validatedUntil = os.time() + 300
    return true
end

function VoliaRuntimeSessionRegistry.clearPlayer(playerSource)
    local session = sessionsByPlayer[playerSource]
    if session == nil then return false end
    sessionsByPlayer[playerSource] = nil
    if playerBySessionId[session.id] == playerSource then playerBySessionId[session.id] = nil end
    if playerByExternalUserId[session.externalUserId] == playerSource then playerByExternalUserId[session.externalUserId] = nil end
    return true
end

function VoliaRuntimeSessionRegistry.clearBySessionId(sessionId)
    local playerSource = playerBySessionId[sessionId]
    if playerSource == nil then return nil end
    VoliaRuntimeSessionRegistry.clearPlayer(playerSource)
    return playerSource
end

function VoliaRuntimeSessionRegistry.clearByExternalUserId(externalUserId)
    local playerSource = playerByExternalUserId[externalUserId]
    if playerSource == nil then return nil end
    VoliaRuntimeSessionRegistry.clearPlayer(playerSource)
    return playerSource
end
