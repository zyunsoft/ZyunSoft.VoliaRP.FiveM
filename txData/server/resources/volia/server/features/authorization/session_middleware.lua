-- Перевіряє server session через Service не частіше ніж раз на п'ять хвилин.

local function requiresAuthorizedSession(requirements)
    if type(requirements) ~= "table" then return false end
    if requirements.authorization == "authorized" then return true end
    return type(requirements.authorization) == "table"
        and requirements.authorization.authorized == true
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
        respond(false, "Потрібна авторизація")
        return
    end

	if VoliaRuntimeSessionRegistry.isValidationCurrent(context.playerSource) then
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

	ServiceClient.post(
        "/api/server/authorization/session/validate",
        {
            sessionId = session.id,
			sessionSecret = session.secret,
			socialClubId = identifiers.socialClubId,
			discordId = identifiers.discordId
        },
        function(validation, error)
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
				respond(false, "Сесію завершено. Авторизуйтеся повторно")
				if error ~= nil and error.code == "authorization_identifier_mismatch" then
					Citizen.SetTimeout(0, function()
						DropPlayer(context.playerSource, "Ідентифікатори Rockstar або Discord не відповідають сесії")
					end)
				end
				return
            end

            context.session = VoliaRuntimeSessionRegistry.getByPlayer(context.playerSource)
            next()
        end)
end)
