-- Дії авторизації, доступні лише через VoliaRequestDispatcher.

local function createCorrelationId(playerSource)
    return ("authorization:%s:%s:%s")
        :format(playerSource, VoliaPlayerSession.getGeneration(playerSource), GetGameTimer())
end

local function getClientIpAddress(playerSource)
    local endpoint = GetPlayerEndpoint(playerSource)
    return type(endpoint) == "string" and endpoint ~= "" and endpoint or "127.0.0.1"
end

local function describeServiceError(serviceError, fallback)
    if type(serviceError) ~= "table" then
        return fallback
    end

    local message = type(serviceError.message) == "string" and serviceError.message or fallback
    return type(serviceError.status) == "number"
        and ("HTTP %s: %s"):format(serviceError.status, message)
        or message
end

local function getAuthorizationErrorCode(serviceError)
    if type(serviceError) ~= "table" then
        return nil
    end

    if type(serviceError.code) == "string" then
        return serviceError.code
    end

    -- Сумісність із старим ServiceClient, який міг передати ProblemDetails
    -- як сирий JSON у message.
    if type(serviceError.message) == "string" then
        if serviceError.message:find('"authorization_user_not_found"', 1, true) ~= nil then
            return "authorization_user_not_found"
        end
        if serviceError.message:find('"authorization_identifiers_not_linked"', 1, true) ~= nil then
            return "authorization_identifiers_not_linked"
        end
    end

    return nil
end

local function transitionToAuthenticating(playerSource)
    local changed = VoliaPlayerStateDispatcher.apply(playerSource, {
        lifecycle = "authenticating",
        authorization = "pending",
        authorizationFailure = "none"
    }, "очікуємо завершення авторизації")

    return changed
end

local function completeRestoredAuthorization(operation, respond)
    if not VoliaAuthorizationOperationRegistry.isCurrent(operation) then return end

    local restored = VoliaPlayerStateDispatcher.apply(operation.playerSource, {
        lifecycle = "authorized",
        authorization = "authorized",
        authorizationFailure = "none"
    }, "авторизацію відновлено")

    VoliaAuthorizationOperationRegistry.finish(operation)
    if not restored then
        VoliaRuntimeSessionRegistry.clearPlayer(operation.playerSource)
        respond(false, "Не вдалося відновити стан авторизації")
        return
    end

    VoliaTwoFactorAuthenticationChallengeRegistry.clearPlayer(operation.playerSource)
    print(("[Volia] Сесію гравця %s відновлено через Service")
        :format(tostring(operation.playerSource)))
    respond(true, "Авторизацію відновлено", { status = "authorized" })
end

local function publishTwoFactorAuthenticationRequired(playerSource, challenge)
    TriggerClientEvent("volia:authorization:twoFactorRequired", playerSource, {
        challengeId = challenge.id,
        status = challenge.status,
        remainingAttempts = challenge.remainingAttempts,
        expiresAt = challenge.expiresAt
    })
end

local function disconnectForTwoFactorAuthenticationAttempts(playerSource)
    Citizen.SetTimeout(0, function()
        DropPlayer(playerSource, "Перевищено максимальну кількість спроб двоетапної автентифікації")
    end)
end

local function requestTwoFactorAuthentication(operation, correlationId, respond)
    local session = VoliaRuntimeSessionRegistry.getByPlayer(operation.playerSource)
    if session == nil then
        VoliaAuthorizationOperationRegistry.finish(operation)
        respond(false, "Сесію не знайдено", { code = "authorization_session_not_found" })
        return
    end

    ServiceClient.post(
        "/api/server/two-factor-authentication/challenges",
        {
            sessionId = session.id,
            sessionSecret = session.secret,
            purpose = 1,
            correlationId = correlationId
        },
        function(requirement, error)
            if not VoliaAuthorizationOperationRegistry.isCurrent(operation) then return end

            if error ~= nil or not VoliaContracts.isTwoFactorAuthenticationRequirement(requirement) then
                VoliaAuthorizationOperationRegistry.finish(operation)
                print(("[Volia] Не вдалося перевірити 2FA гравця %s: %s")
                    :format(tostring(operation.playerSource),
                        describeServiceError(error, "Service повернув некоректну відповідь")))
                respond(false, "Не вдалося перевірити двоетапну автентифікацію")
                return
            end

            if requirement.status == "notrequired" then
                completeRestoredAuthorization(operation, respond)
                return
            end

            local challenge = VoliaTwoFactorAuthenticationChallengeRegistry.set(operation.playerSource, {
                id = requirement.challengeId,
                correlationId = requirement.correlationId,
                purpose = 1,
                sessionGeneration = operation.sessionGeneration,
                status = requirement.status,
                remainingAttempts = requirement.remainingAttempts,
                expiresAt = requirement.expiresAt
            })
            local changed, stateError = VoliaPlayerStateDispatcher.apply(operation.playerSource, {
                authorization = "two_factor_required",
                authorizationFailure = "none"
            }, "потрібна двоетапна автентифікація")

            VoliaAuthorizationOperationRegistry.finish(operation)
            if not changed and stateError ~= "Стан гравця вже актуальний" then
                respond(false, "Не вдалося застосувати стан двоетапної автентифікації")
                return
            end

            publishTwoFactorAuthenticationRequired(operation.playerSource, challenge)
            respond(true, "Потрібен код двоетапної автентифікації", {
                status = challenge.status,
                challengeId = challenge.id,
                remainingAttempts = challenge.remainingAttempts,
                expiresAt = challenge.expiresAt
            })
            if challenge.status == "locked" then
                disconnectForTwoFactorAuthenticationAttempts(operation.playerSource)
            end
        end)
end

VoliaRequestDispatcher.register(
    "authorization.resumeSession",
    {
        lifecycle = "guest",
        authorization = { required = true, denied = true, expired = true, session_terminated = true }
    },
	function(playerSource, payload, _, respond)
		if type(payload) ~= "table"
			or not VoliaContracts.isNonEmptyString(payload.id, 64)
			or not VoliaContracts.isNonEmptyString(payload.secret, 4096) then
			respond(false, "Збережені дані сесії некоректні", { code = "authorization_session_invalid" })
			return
		end

		local identifiers, identifiersError = VoliaPlayerIdentifiers.resolve(playerSource)
		if identifiers == nil then
			respond(false, identifiersError)
			return
		end

        local operation, operationError = VoliaAuthorizationOperationRegistry.begin(playerSource, "resume_session")
        if operation == nil then
            respond(false, operationError)
            return
        end

        ServiceClient.post(
            "/api/server/authorization/session/validate",
			{
				sessionId = payload.id,
				sessionSecret = payload.secret,
				socialClubId = identifiers.socialClubId,
				discordId = identifiers.discordId
			},
            function(validation, error)
                if not VoliaAuthorizationOperationRegistry.isCurrent(operation) then
                    return
                end

				if error ~= nil or not VoliaContracts.isSessionValidation(validation) then
                    print(("[Volia] Не вдалося відновити сесію гравця %s: %s")
                        :format(tostring(playerSource),
                            describeServiceError(error, "Service повернув некоректну відповідь")))
					VoliaAuthorizationOperationRegistry.finish(operation)
					if error ~= nil and error.code == "authorization_identifier_mismatch" then
						Citizen.SetTimeout(0, function()
							DropPlayer(playerSource, "Ідентифікатори Rockstar або Discord не відповідають сесії")
						end)
					end
					respond(false, "Збережена сесія більше не дійсна", { code = "authorization_session_invalid" })
                    return
                end

                local _, displacedPlayers = VoliaRuntimeSessionRegistry.bind(playerSource, {
                    id = payload.id,
                    secret = payload.secret
                }, {
                    identityUserId = validation.identityUserId,
                    userId = validation.userId
                })
                for _, displacedPlayerSource in ipairs(displacedPlayers) do
                    VoliaPlayerSession.resetToGuest(
                        displacedPlayerSource,
                        "Identity-сесію відкрито іншим підключенням",
                        "session_terminated",
                        "session_terminated")
                end

                local started, startError = VoliaPlayerStateDispatcher.apply(playerSource, {
                    lifecycle = "authenticating",
                    authorization = "pending",
                    authorizationFailure = "none"
                }, "відновлюємо авторизацію")

                if not started and startError ~= "Стан гравця вже актуальний" then
                    VoliaRuntimeSessionRegistry.clearPlayer(playerSource)
                    VoliaAuthorizationOperationRegistry.finish(operation)
                    print(("[Volia] Не вдалося розпочати відновлення сесії гравця %s: %s")
                        :format(tostring(playerSource), tostring(startError)))
                    respond(false, "Не вдалося відновити стан авторизації")
                    return
                end

                requestTwoFactorAuthentication(operation, createCorrelationId(playerSource), respond)
            end)
    end)

VoliaRequestDispatcher.register(
    "authorization.verifyTwoFactorAuthentication",
    {
        lifecycle = "authenticating",
        authorization = "two_factor_required"
    },
    function(playerSource, payload, _, respond)
        if type(payload) ~= "table" or type(payload.code) ~= "string"
            or payload.code:match("^%d%d%d%d%d%d$") == nil then
            respond(false, "Введіть шестизначний код")
            return
        end

        local challenge = VoliaTwoFactorAuthenticationChallengeRegistry.get(playerSource)
        local session = VoliaRuntimeSessionRegistry.getByPlayer(playerSource)
        if session == nil then
            respond(false, "Сесію не знайдено", { code = "authorization_session_not_found" })
            return
        end
        if challenge == nil then
            respond(false, "Запит двоетапної автентифікації більше не дійсний", {
                code = "authorization_two_factor_challenge_invalid"
            })
            return
        end

        local operation, operationError = VoliaAuthorizationOperationRegistry.begin(playerSource, "verify_two_factor_authentication")
        if operation == nil then
            respond(false, operationError)
            return
        end

        ServiceClient.post(
            ("/api/server/two-factor-authentication/challenges/%s/verify"):format(challenge.id),
            {
                sessionId = session.id,
                sessionSecret = session.secret,
                correlationId = challenge.correlationId,
                code = payload.code
            },
            function(verification, error)
                if not VoliaAuthorizationOperationRegistry.isCurrent(operation) then return end

                if error ~= nil or not VoliaContracts.isTwoFactorAuthenticationVerification(verification) then
                    VoliaAuthorizationOperationRegistry.finish(operation)
                    respond(false, "Не вдалося перевірити код двоетапної автентифікації")
                    return
                end

                challenge.status = verification.status
                challenge.remainingAttempts = verification.remainingAttempts
                challenge.expiresAt = verification.expiresAt
                VoliaTwoFactorAuthenticationChallengeRegistry.set(playerSource, challenge)

                if verification.status == "locked" then
                    VoliaAuthorizationOperationRegistry.finish(operation)
                    respond(false, "Перевищено максимальну кількість спроб", {
                        status = verification.status,
                        remainingAttempts = verification.remainingAttempts
                    })
                    disconnectForTwoFactorAuthenticationAttempts(playerSource)
                    return
                end

                if verification.status ~= "verified" then
                    VoliaAuthorizationOperationRegistry.finish(operation)
                    publishTwoFactorAuthenticationRequired(playerSource, challenge)
                    respond(false, "Код не підходить", {
                        status = verification.status,
                        remainingAttempts = verification.remainingAttempts
                    })
                    return
                end

                ServiceClient.post(
                    ("/api/server/two-factor-authentication/challenges/%s/consume"):format(challenge.id),
                    {
                        sessionId = session.id,
                        sessionSecret = session.secret,
                        purpose = challenge.purpose,
                        correlationId = challenge.correlationId
                    },
                    function(_, consumeError)
                        if not VoliaAuthorizationOperationRegistry.isCurrent(operation) then return end
                        if consumeError ~= nil then
                            VoliaAuthorizationOperationRegistry.finish(operation)
                            respond(false, "Не вдалося завершити двоетапну автентифікацію")
                            return
                        end

                        completeRestoredAuthorization(operation, respond)
                    end)
            end)
    end)

local function startFlow(playerSource, path, body, respond)
    local operation, operationError = VoliaAuthorizationOperationRegistry.begin(playerSource, "start_flow")
    if operation == nil then
        respond(false, operationError)
        return
    end

    if not transitionToAuthenticating(playerSource) then
        VoliaAuthorizationOperationRegistry.finish(operation)
        respond(false, "Не вдалося розпочати авторизацію")
        return
    end

    ServiceClient.post(path, body, function(flow, error)
        if not VoliaAuthorizationOperationRegistry.isCurrent(operation) then
            return
        end

		if error ~= nil or not VoliaContracts.isAuthorizationFlow(flow) then
			local details = describeServiceError(error, "Service повернув неповні дані flow")
			local errorCode = getAuthorizationErrorCode(error)
			if errorCode == "authorization_user_not_found"
				or errorCode == "authorization_identifiers_not_linked" then
				VoliaAuthorizationOperationRegistry.finish(operation)
				local changed, stateError = VoliaPlayerStateDispatcher.apply(playerSource, {
					lifecycle = "guest",
					authorization = "denied",
					authorizationFailure = "none"
				}, "Користувача не знайдено за доступними ідентифікаторами")
				if not changed and stateError ~= "Стан гравця вже актуальний" then
					print(("[Volia] Не вдалося показати альтернативні способи авторизації гравця %s: %s")
						:format(tostring(playerSource), tostring(stateError)))
				end
				local message = errorCode == "authorization_identifiers_not_linked"
					and "Цей nickname не прив’язаний до поточного Social Club або Discord облікового запису"
					or "Користувача не знайдено. Введіть nickname або створіть новий обліковий запис"
				respond(false, message, {
					code = errorCode
				})
				return
			end

			print(("[Volia] Не вдалося створити authorization flow для гравця %s: %s")
                :format(tostring(playerSource), tostring(details)))
            VoliaAuthorizationOperationRegistry.finish(operation)
            VoliaPlayerSession.resetToGuest(
                playerSource,
                "Не вдалося створити запит авторизації",
                "denied",
                "failed")
            respond(false, error and error.message or "Не вдалося створити запит авторизації")
            return
        end

        VoliaAuthorizationOperationRegistry.finish(operation)
        local _, displacedPlayerSource = VoliaAuthorizationAttemptRegistry.create(
            playerSource,
            operation.sessionGeneration,
            {
                flowId = flow.flowId,
                authorizationUrl = flow.authorizationUrl
            })
        if displacedPlayerSource ~= nil then
            VoliaPlayerSession.resetToGuest(
                displacedPlayerSource,
                "Запит авторизації відкрито іншим підключенням",
                "required",
                "none")
        end

        TriggerClientEvent("volia:authorization:flowStarted", playerSource, {
            flowId = flow.flowId,
            authorizationUrl = flow.authorizationUrl
        })
        respond(true, "Запит авторизації створено", {
            flowId = flow.flowId,
            authorizationUrl = flow.authorizationUrl
        })
    end)
end

VoliaRequestDispatcher.register(
    "authorization.startByIdentifiers",
	{
		lifecycle = "guest",
		authorization = { required = true, denied = true, expired = true, session_terminated = true }
    },
	function(playerSource, _, _, respond)
		local identifiers, identifiersError = VoliaPlayerIdentifiers.resolve(playerSource)
		if identifiers == nil then
			return false, identifiersError
		end

		local correlationId = createCorrelationId(playerSource)
		startFlow(playerSource, "/api/server/authorization/identifiers", {
			socialClubId = identifiers.socialClubId,
			discordId = identifiers.discordId,
            correlationId = correlationId,
            clientIpAddress = getClientIpAddress(playerSource)
        }, respond)
    end)

VoliaRequestDispatcher.register(
    "authorization.startByNickname",
	{
		lifecycle = "guest",
		authorization = { required = true, denied = true, expired = true, session_terminated = true }
    },
	function(playerSource, payload, _, respond)
        if type(payload) ~= "table" or type(payload.nickname) ~= "string" then
            return false, "Вкажіть нікнейм"
        end

		local nickname = payload.nickname:match("^%s*(.-)%s*$")
		if nickname == "" or #nickname > 64 then return false, "Нікнейм має містити від 1 до 64 символів" end
		local identifiers, identifiersError = VoliaPlayerIdentifiers.resolve(playerSource)
		if identifiers == nil then return false, identifiersError end

		startFlow(playerSource, "/api/server/authorization/nickname", {
			nickname = nickname,
			socialClubId = identifiers.socialClubId,
			discordId = identifiers.discordId,
            correlationId = createCorrelationId(playerSource),
            clientIpAddress = getClientIpAddress(playerSource)
        }, respond)
    end)

VoliaRequestDispatcher.register(
    "authorization.startRegistration",
	{
		lifecycle = "guest",
		authorization = { required = true, denied = true, expired = true, session_terminated = true }
    },
	function(playerSource, _, _, respond)
		local identifiers, identifiersError = VoliaPlayerIdentifiers.resolve(playerSource)
		if identifiers == nil then return false, identifiersError end
		startFlow(playerSource, "/api/server/authorization/registration", {
			socialClubId = identifiers.socialClubId,
			discordId = identifiers.discordId,
            correlationId = createCorrelationId(playerSource),
            clientIpAddress = getClientIpAddress(playerSource)
        }, respond)
    end)
