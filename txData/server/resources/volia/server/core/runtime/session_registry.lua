-- Лише runtime-прив'язка service session до активного FiveM-гравця.
-- Джерело істини для сесій знаходиться в Service.

VoliaRuntimeSessionRegistry = {}

local sessionsByPlayer = {}
local playerBySessionId = {}
local playerByIdentityUserId = {}

function VoliaRuntimeSessionRegistry.bind(playerSource, session, user)
    assert(type(playerSource) == "number", "Для runtime-сесії потрібен player source")
    assert(type(session) == "table" and VoliaContracts.isNonEmptyString(session.id, 64), "Потрібен service session id")
    assert(VoliaContracts.isNonEmptyString(session.secret, 4096), "Потрібен service session secret")
    assert(type(user) == "table" and VoliaContracts.isNonEmptyString(user.identityUserId, 64),
        "Потрібен runtime-користувач")
    assert(type(user.userId) == "number" and user.userId > 0,
        "Потрібен локальний user id runtime-користувача")

    local displacedPlayers = {}
    local displacedSet = {}

    local function displace(previousPlayerSource)
        if previousPlayerSource == nil or previousPlayerSource == playerSource
            or displacedSet[previousPlayerSource] then return end
        displacedSet[previousPlayerSource] = true
        displacedPlayers[#displacedPlayers + 1] = previousPlayerSource
        VoliaRuntimeSessionRegistry.clearPlayer(previousPlayerSource)
    end

    displace(playerBySessionId[session.id])
    displace(playerByIdentityUserId[user.identityUserId])
    VoliaRuntimeSessionRegistry.clearPlayer(playerSource)

    local stored = {
        id = session.id,
        secret = session.secret,
        identityUserId = user.identityUserId,
        userId = user.userId,
        validatedUntil = os.time() + 300
    }

    sessionsByPlayer[playerSource] = stored
    playerBySessionId[stored.id] = playerSource
    playerByIdentityUserId[stored.identityUserId] = playerSource
    return stored, displacedPlayers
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
    if type(validation.identityUserId) ~= "string" or validation.identityUserId == "" then return false end

    local otherPlayerSource = playerByIdentityUserId[validation.identityUserId]
    if otherPlayerSource ~= nil and otherPlayerSource ~= playerSource then return false end

    if playerByIdentityUserId[session.identityUserId] == playerSource then
        playerByIdentityUserId[session.identityUserId] = nil
    end
    session.identityUserId = validation.identityUserId
    session.userId = validation.userId
    session.validatedUntil = os.time() + 300
    playerByIdentityUserId[session.identityUserId] = playerSource
    return true
end

function VoliaRuntimeSessionRegistry.clearPlayer(playerSource)
    local session = sessionsByPlayer[playerSource]
    if session == nil then return false end
    sessionsByPlayer[playerSource] = nil
    if playerBySessionId[session.id] == playerSource then playerBySessionId[session.id] = nil end
    if playerByIdentityUserId[session.identityUserId] == playerSource then playerByIdentityUserId[session.identityUserId] = nil end
    return true
end

function VoliaRuntimeSessionRegistry.clearBySessionId(sessionId)
    local playerSource = playerBySessionId[sessionId]
    if playerSource == nil then return nil end
    VoliaRuntimeSessionRegistry.clearPlayer(playerSource)
    return playerSource
end

function VoliaRuntimeSessionRegistry.clearByIdentityUserId(identityUserId)
    local playerSource = playerByIdentityUserId[identityUserId]
    if playerSource == nil then return nil end
    VoliaRuntimeSessionRegistry.clearPlayer(playerSource)
    return playerSource
end
