-- Перевіряє server session через Service не частіше ніж раз на п'ять хвилин.
-- Для критичних handler використовується:
-- authorization = { authorized = true, freshSession = true }

local function requiresAuthorizedSession(requirements)
    if type(requirements) ~= "table" then return false end
    if requirements.authorization == "authorized" then return true end
    return type(requirements.authorization) == "table"
        and requirements.authorization.authorized == true
end

local function requiresFreshSession(requirements)
    return type(requirements) == "table"
        and type(requirements.authorization) == "table"
        and requirements.authorization.authorized == true
        and requirements.authorization.freshSession == true
end

local freshValidationBatches = {}
local maxFreshValidationWaiters = 16
local freshValidationTimeoutMilliseconds = 35000

local function finishFreshValidationBatch(sessionId, batch, validation, error)
    if freshValidationBatches[sessionId] ~= batch then return end
    freshValidationBatches[sessionId] = nil

    for _, waiter in ipairs(batch.waiters) do
        waiter(validation, error)
    end
end

local function requestFreshValidation(sessionId, payload, callback, reject)
    local batch = freshValidationBatches[sessionId]
    if batch ~= nil then
        if #batch.waiters >= maxFreshValidationWaiters then
            reject()
            return
        end

        batch.waiters[#batch.waiters + 1] = callback
        return
    end

    batch = { waiters = { callback } }
    freshValidationBatches[sessionId] = batch
    ServiceClient.post(
        "/api/server/authorization/session/validate",
        payload,
        function(validation, error)
            finishFreshValidationBatch(sessionId, batch, validation, error)
        end)

    Citizen.SetTimeout(freshValidationTimeoutMilliseconds, function()
        finishFreshValidationBatch(sessionId, batch, nil, {
            message = "Перевищено час очікування свіжої перевірки сесії"
        })
    end)
end

VoliaRequestDispatcher.use(function(context, next, respond)
	if not requiresAuthorizedSession(context.requirements) then
        return next()
    end

    local session = VoliaRuntimeSessionRegistry.getByPlayer(context.playerSource)
    if session == nil then
        VoliaPlayerSession.resetToGuest(
            context.playerSource,
            "Локальна сесія авторизації відсутня",
            "session_terminated",
            "session_terminated")
		respond(false, "Потрібна авторизація", { code = "authorization_session_not_found" })
        return
    end

	local freshSessionRequired = requiresFreshSession(context.requirements)
	if not freshSessionRequired and VoliaRuntimeSessionRegistry.isValidationCurrent(context.playerSource) then
        context.session = session
        return next()
	end

	local identifiers, identifiersError = VoliaPlayerIdentifiers.resolve(context.playerSource)
	if identifiers == nil then
		VoliaRuntimeSessionRegistry.clearPlayer(context.playerSource)
		VoliaPlayerSession.resetToGuest(
			context.playerSource,
			identifiersError,
			"session_terminated",
			"session_terminated")
		respond(false, "Не вдалося перевірити ідентифікатори гравця")
		return
	end

    local validationPayload = {
        sessionId = session.id,
        sessionSecret = session.secret,
		socialClubId = identifiers.socialClubId,
		discordId = identifiers.discordId,
		requireFreshIdentityValidation = freshSessionRequired
    }
    local function completeValidation(validation, error)
            if not VoliaPlayerSession.isCurrent(context.playerSource, context.sessionGeneration) then
                return
            end

			if error ~= nil or not VoliaContracts.isSessionValidation(validation)
				or not VoliaRuntimeSessionRegistry.markValidated(context.playerSource, validation) then
                VoliaRuntimeSessionRegistry.clearPlayer(context.playerSource)
                VoliaPlayerSession.resetToGuest(
                    context.playerSource,
                    "Identity-сесія більше не дійсна",
                    "session_terminated",
                    "session_terminated")
				respond(false, "Сесію завершено. Авторизуйтеся повторно", {
					code = "authorization_session_terminated"
				})
				if error ~= nil and error.code == "authorization_identifier_mismatch" then
					Citizen.SetTimeout(0, function()
						DropPlayer(context.playerSource, "Ідентифікатори Rockstar або Discord не відповідають сесії")
					end)
				end
				return
            end

            context.session = VoliaRuntimeSessionRegistry.getByPlayer(context.playerSource)
            next()
    end

	if freshSessionRequired then
        requestFreshValidation(session.id, validationPayload, completeValidation, function()
            respond(false, "Забагато одночасних критичних запитів")
        end)
    else
        ServiceClient.post(
            "/api/server/authorization/session/validate",
            validationPayload,
            completeValidation)
    end
end)
