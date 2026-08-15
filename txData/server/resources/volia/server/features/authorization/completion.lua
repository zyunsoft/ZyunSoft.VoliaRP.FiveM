-- Застосовує завершений authorization flow лише до актуального гравця.

VoliaAuthorizationFlowCompletion = {}

local function transitionToAuthorized(playerSource)
    local playerState = VoliaPlayerStateStore.get(playerSource)
    if playerState == nil then
        return false
    end

	if playerState.lifecycle == "guest" and playerState.authorization ~= "pending" then
        local transitioned = VoliaPlayerStateDispatcher.apply(playerSource, {
            lifecycle = "authenticating",
            authorization = "pending"
        }, "відновлюємо завершену авторизацію")
        if not transitioned then
            return false
        end
    end

    local changed = VoliaPlayerStateDispatcher.apply(playerSource, {
        lifecycle = "authorized",
        authorization = "authorized",
        authorizationFailure = "none"
    }, "авторизацію успішно завершено")
    return changed
end

local function bindCompletedSession(flow, payload, session, userId, callback)
    local _, displacedPlayers = VoliaRuntimeSessionRegistry.bind(flow.playerSource, session, {
        identityUserId = payload.identityUserId,
        userId = userId
    })
    for _, displacedPlayerSource in ipairs(displacedPlayers) do
        VoliaPlayerSession.resetToGuest(
            displacedPlayerSource,
            "Identity-сесію відкрито іншим підключенням",
            "session_terminated",
            "session_terminated")
    end

    TriggerClientEvent("volia:authorization:sessionEstablished", flow.playerSource, {
        id = session.id,
        secret = session.secret
    })

    if not transitionToAuthorized(flow.playerSource) then
        VoliaRuntimeSessionRegistry.clearPlayer(flow.playerSource)
        VoliaPlayerSession.resetToGuest(
            flow.playerSource,
            "Не вдалося застосувати авторизацію",
            "denied",
            "failed")
        callback(false, "Не вдалося застосувати стан авторизації")
        return
    end

	VoliaAuthorizationAttemptRegistry.clear(flow.flowId)
	callback(true)
end

function VoliaAuthorizationFlowCompletion.apply(flow, payload, callback)
    assert(type(callback) == "function", "Для completion потрібен callback")

    if flow.playerSource == nil or flow.sessionGeneration == nil
        or not VoliaPlayerSession.isCurrent(flow.playerSource, flow.sessionGeneration) then
        callback(false, "Гравець більше не підключений")
        return
    end

    local session = payload.session
    if type(session) ~= "table"
        or not VoliaContracts.isNonEmptyString(session.id, 64)
        or not VoliaContracts.isNonEmptyString(session.secret, 4096)
        or not VoliaContracts.isNonEmptyString(payload.identityUserId, 64) then
        callback(false, "Service event не містить даних сесії авторизації")
        return
    end

    if type(payload.userId) == "number" and payload.userId > 0 then
        bindCompletedSession(flow, payload, session, payload.userId, callback)
        return
    end

    -- Сумісність з уже опублікованими event попереднього контракту без userId.
    local identifiers, identifiersError = VoliaPlayerIdentifiers.resolve(flow.playerSource)
    if identifiers == nil then
        callback(false, identifiersError)
        return
    end
    ServiceClient.post(
        "/api/server/authorization/session/validate",
        {
            sessionId = session.id,
            sessionSecret = session.secret,
            socialClubId = identifiers.socialClubId,
            discordId = identifiers.discordId
        },
        function(validation, error)
            if not VoliaPlayerSession.isCurrent(flow.playerSource, flow.sessionGeneration) then
                callback(false, "Гравець більше не підключений")
                return
            end
            if error ~= nil or not VoliaContracts.isSessionValidation(validation)
                or validation.identityUserId ~= payload.identityUserId then
                callback(false, error and error.message or "Не вдалося відновити userId завершеної сесії")
                return
            end
            bindCompletedSession(flow, payload, session, validation.userId, callback)
        end)
end
