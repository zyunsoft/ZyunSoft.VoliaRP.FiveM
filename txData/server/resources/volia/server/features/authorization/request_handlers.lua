-- Дії авторизації, доступні лише через VoliaRequestDispatcher.

local function removePrefix(value, prefix)
    if type(value) ~= "string" then
        return nil
    end

    return value:sub(1, #prefix) == prefix and value:sub(#prefix + 1) or value
end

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
        respond(false, "Сесію не знайдено")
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
            or type(payload.id) ~= "string" or payload.id == ""
            or type(payload.secret) ~= "string" or payload.secret == "" then
            respond(false, "Збережені дані сесії некоректні")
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
                sessionSecret = payload.secret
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
                    respond(false, "Збережена сесія більше не дійсна")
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
        if challenge == nil or session == nil then
            respond(false, "Запит двоетапної автентифікації більше не дійсний")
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
        -- FiveM не надає окремого Social Club identifier на сервері.
        -- License є стабільним Rockstar/FiveM-ідентифікатором, який використовуємо як local social club id.
        local socialClubId = removePrefix(GetPlayerIdentifierByType(playerSource, "license"), "license:")
        if socialClubId == nil then
            return false, "Не вдалося визначити ідентифікатор Rockstar"
        end

        local discordId = removePrefix(GetPlayerIdentifierByType(playerSource, "discord"), "discord:")
        local correlationId = createCorrelationId(playerSource)
        startFlow(playerSource, "/api/server/authorization/identifiers", {
            socialClubId = socialClubId,
            discordId = discordId,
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

        startFlow(playerSource, "/api/server/authorization/nickname", {
            nickname = nickname,
			socialClubId = removePrefix(GetPlayerIdentifierByType(playerSource, "license"), "license:"),
			discordId = removePrefix(GetPlayerIdentifierByType(playerSource, "discord"), "discord:"),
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
        local socialClubId = removePrefix(GetPlayerIdentifierByType(playerSource, "license"), "license:")
        local discordId = removePrefix(GetPlayerIdentifierByType(playerSource, "discord"), "discord:")
        startFlow(playerSource, "/api/server/authorization/registration", {
			socialClubId = socialClubId,
			discordId = discordId,
            correlationId = createCorrelationId(playerSource),
            clientIpAddress = getClientIpAddress(playerSource)
        }, respond)
    end)
