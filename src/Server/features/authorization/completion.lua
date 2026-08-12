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

function VoliaAuthorizationFlowCompletion.apply(flow, payload, callback)
    assert(type(callback) == "function", "Для completion потрібен callback")

    if flow.playerSource == nil or flow.sessionGeneration == nil
        or not VoliaPlayerSession.isCurrent(flow.playerSource, flow.sessionGeneration) then
        callback(false, "Гравець більше не підключений")
        return
    end

    local session = payload.session
    if type(session) ~= "table" or type(session.id) ~= "string" or type(session.secret) ~= "string"
        or type(payload.externalUserId) ~= "string" then
        callback(false, "Service event не містить даних сесії авторизації")
        return
    end

    VoliaRuntimeSessionRegistry.bind(flow.playerSource, session, {
        externalUserId = payload.externalUserId,
        userId = nil
    })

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

    VoliaRuntimeAuthFlowRegistry.clear(flow.flowId)
	callback(true)
end
