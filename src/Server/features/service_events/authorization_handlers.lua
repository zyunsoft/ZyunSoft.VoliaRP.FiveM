-- Застосовує service events авторизації до canonical player state.

local function isCompleted(status)
    return status == 0 or status == "Completed" or status == "completed"
end

local function resolveFailure(payload)
    if payload.status == 1 or payload.status == "Cancelled" or payload.status == "cancelled" then
        return "denied", "cancelled", "Авторизацію скасовано"
    end

    if payload.errorCode == "authorization_expired" then
        return "expired", "expired", "Час авторизації минув"
    end

    return "denied", "failed", "Авторизацію не вдалося завершити"
end

VoliaServiceEventDispatcher.register("authorization.state-changed", function(event, callback)
    local payload = event.payload
    if type(payload) ~= "table" or type(payload.flowId) ~= "string" then
        callback(false, "Некоректний payload завершення авторизації")
        return
    end

    local flow = VoliaRuntimeAuthFlowRegistry.get(payload.flowId)
    if flow == nil then
        callback(true)
        return
    end

    if not isCompleted(payload.status) then
        VoliaRuntimeAuthFlowRegistry.clear(payload.flowId)
        if flow.playerSource ~= nil and VoliaPlayerSession.isCurrent(flow.playerSource, flow.sessionGeneration) then
            local authorization, failure, reason = resolveFailure(payload)
            VoliaPlayerSession.resetToGuest(flow.playerSource, reason, authorization, failure)
        end
        callback(true)
        return
    end

    VoliaRuntimeAuthFlowRegistry.markCompleted(flow, payload)
    if flow.playerSource == nil or not VoliaPlayerSession.isCurrent(flow.playerSource, flow.sessionGeneration) then
        callback(true)
        return
    end

    VoliaAuthorizationFlowCompletion.apply(flow, payload, callback)
end)

VoliaServiceEventDispatcher.register("identity.session-terminated", function(event, callback)
    local payload = event.payload
    if type(payload) ~= "table" or type(payload.sessionId) ~= "string" then
        callback(false, "Некоректний payload завершення Identity-сесії")
        return
    end

    local playerSource = VoliaRuntimeSessionRegistry.clearBySessionId(payload.sessionId)
    if playerSource ~= nil then
		print(("[Volia] Identity завершив активну сесію %s гравця %s")
			:format(payload.sessionId, tostring(playerSource)))
        VoliaPlayerSession.resetToGuest(
            playerSource,
            "Identity-сесію завершено",
            "session_terminated",
            "session_terminated")
	else
		print(("[Volia] Identity завершив сесію %s, яка не належить активному гравцю")
			:format(payload.sessionId))
    end

    callback(true)
end)

VoliaServiceEventDispatcher.register("identity.event", function(event, callback)
	local payload = event.payload
	if type(payload) ~= "table" then
		callback(false, "Некоректний універсальний payload Identity")
		return
	end

	if payload.eventType == "user.deleted" and type(payload.payload) == "table"
		and type(payload.payload.userId) == "string" then
		local externalUserId = payload.payload.userId
        local flow = VoliaRuntimeAuthFlowRegistry.findByExternalUserId(externalUserId)
		if flow ~= nil then
            VoliaRuntimeAuthFlowRegistry.clear(flow.flowId)
			if flow.playerSource ~= nil and VoliaPlayerSession.isCurrent(flow.playerSource, flow.sessionGeneration) then
				VoliaPlayerSession.resetToGuest(
					flow.playerSource,
					"Обліковий запис Identity видалено",
					"session_terminated",
					"session_terminated")
			end
		end

        local playerSource = VoliaRuntimeSessionRegistry.clearByExternalUserId(externalUserId)
		if playerSource ~= nil then
			VoliaPlayerSession.resetToGuest(
				playerSource,
				"Обліковий запис Identity видалено",
				"session_terminated",
				"session_terminated")
		end
	end

	callback(true)
end)
