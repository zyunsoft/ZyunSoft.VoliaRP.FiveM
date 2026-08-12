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

local function transitionToAuthenticating(playerSource)
    local changed = VoliaPlayerStateDispatcher.apply(playerSource, {
        lifecycle = "authenticating",
        authorization = "pending",
        authorizationFailure = "none"
    }, "очікуємо завершення авторизації")

    return changed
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

        ServiceClient.post(
            "/api/server/authorization/session/validate",
            {
                sessionId = payload.id,
                sessionSecret = payload.secret
            },
            function(validation, error)
                if error ~= nil or type(validation) ~= "table"
                    or type(validation.sessionId) ~= "string"
                    or type(validation.externalUserId) ~= "string" then
                    print(("[Volia] Не вдалося відновити сесію гравця %s: %s")
                        :format(tostring(playerSource), error and (error.body or error.message) or "Service повернув некоректну відповідь"))
                    respond(false, "Збережена сесія більше не дійсна")
                    return
                end

                VoliaRuntimeSessionRegistry.bind(playerSource, {
                    id = payload.id,
                    secret = payload.secret
                }, {
                    externalUserId = validation.externalUserId,
                    userId = validation.userId
                })

                local started, startError = VoliaPlayerStateDispatcher.apply(playerSource, {
                    lifecycle = "authenticating",
                    authorization = "pending",
                    authorizationFailure = "none"
                }, "відновлюємо авторизацію")

                if not started and startError ~= "Стан гравця вже актуальний" then
                    VoliaRuntimeSessionRegistry.clearPlayer(playerSource)
                    print(("[Volia] Не вдалося розпочати відновлення сесії гравця %s: %s")
                        :format(tostring(playerSource), tostring(startError)))
                    respond(false, "Не вдалося відновити стан авторизації")
                    return
                end

                local restored = VoliaPlayerStateDispatcher.apply(playerSource, {
                    lifecycle = "authorized",
                    authorization = "authorized",
                    authorizationFailure = "none"
                }, "авторизацію відновлено")

                if not restored then
                    VoliaRuntimeSessionRegistry.clearPlayer(playerSource)
                    print(("[Volia] Не вдалося застосувати відновлену сесію гравця %s")
                        :format(tostring(playerSource)))
                    respond(false, "Не вдалося відновити стан авторизації")
                    return
                end

                print(("[Volia] Сесію гравця %s відновлено через Service")
                    :format(tostring(playerSource)))
                respond(true, "Авторизацію відновлено")
            end)
    end)

local function resumeFlow(playerSource, flow, respond)
    VoliaRuntimeAuthFlowRegistry.attach(flow, playerSource, VoliaPlayerSession.getGeneration(playerSource))

    if flow.completion ~= nil then
        VoliaAuthorizationFlowCompletion.apply(flow, flow.completion, respond)
        return
    end

    if not transitionToAuthenticating(playerSource) then
        respond(false, "Не вдалося відновити очікування авторизації")
        return
    end

    TriggerClientEvent("volia:authorization:flowStarted", playerSource, {
        flowId = flow.flowId,
        authorizationUrl = flow.authorizationUrl
    })
    respond(true, "Очікуємо завершення авторизації", {
        flowId = flow.flowId,
        authorizationUrl = flow.authorizationUrl
    })
end

local function startFlow(playerSource, path, body, metadata, respond)
    if not transitionToAuthenticating(playerSource) then
        respond(false, "Не вдалося розпочати авторизацію")
        return
    end

    ServiceClient.post(path, body, function(flow, error)
        if error ~= nil or type(flow) ~= "table" or type(flow.flowId) ~= "string"
            or type(flow.authorizationUrl) ~= "string" then
            local details = error ~= nil and (error.body or error.message) or "Service повернув неповні дані flow"
            print(("[Volia] Не вдалося створити authorization flow для гравця %s: %s")
                :format(tostring(playerSource), tostring(details)))
            VoliaPlayerSession.resetToGuest(
                playerSource,
                "Не вдалося створити запит авторизації",
                "denied",
                "failed")
            respond(false, error and error.message or "Не вдалося створити запит авторизації")
            return
        end

        VoliaRuntimeAuthFlowRegistry.create(
            playerSource,
            VoliaPlayerSession.getGeneration(playerSource),
            {
                flowId = flow.flowId,
                correlationId = body.correlationId,
                authorizationUrl = flow.authorizationUrl,
                externalUserId = flow.externalUserId,
                socialClubId = metadata.socialClubId,
                discordId = metadata.discordId,
                nickname = metadata.nickname
            })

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
        local existingFlow = VoliaRuntimeAuthFlowRegistry.findByIdentifiers(socialClubId, discordId)
        if existingFlow ~= nil then
            resumeFlow(playerSource, existingFlow, respond)
            return
        end

        local correlationId = createCorrelationId(playerSource)
        startFlow(playerSource, "/api/server/authorization/identifiers", {
            socialClubId = socialClubId,
            discordId = discordId,
            correlationId = correlationId,
            clientIpAddress = getClientIpAddress(playerSource)
        }, {
            socialClubId = socialClubId,
            discordId = discordId
        }, respond)
    end)

VoliaRequestDispatcher.register(
    "authorization.startByNickname",
	{
		lifecycle = "guest",
		authorization = { required = true, denied = true, expired = true, session_terminated = true }
    },
    function(playerSource, payload, _, respond)
        if type(payload) ~= "table" or type(payload.nickname) ~= "string" or payload.nickname == "" then
            return false, "Вкажіть нікнейм"
        end

        startFlow(playerSource, "/api/server/authorization/nickname", {
            nickname = payload.nickname,
			socialClubId = removePrefix(GetPlayerIdentifierByType(playerSource, "license"), "license:"),
			discordId = removePrefix(GetPlayerIdentifierByType(playerSource, "discord"), "discord:"),
            correlationId = createCorrelationId(playerSource),
            clientIpAddress = getClientIpAddress(playerSource)
        }, {
            nickname = payload.nickname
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
        local existingFlow = VoliaRuntimeAuthFlowRegistry.findByIdentifiers(socialClubId, discordId)
        if existingFlow ~= nil then
            resumeFlow(playerSource, existingFlow, respond)
            return
        end

        startFlow(playerSource, "/api/server/authorization/registration", {
			socialClubId = socialClubId,
			discordId = discordId,
            correlationId = createCorrelationId(playerSource),
            clientIpAddress = getClientIpAddress(playerSource)
        }, {
            socialClubId = socialClubId,
            discordId = discordId
        }, respond)
    end)
