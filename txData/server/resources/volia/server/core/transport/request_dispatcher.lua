VoliaRequestDispatcher = {}

local logger = VoliaLogger
local handlers = {}
local middlewares = {}
local limitsByPlayer = {}
local authorizationLimitsByPlayer = {}
local pendingRequests = {}
local nextPendingRequestId = 0
local rateLimitWindowMilliseconds = 10000
local maxRequestsPerWindow = 30
local authorizationWindowMilliseconds = 30000
local maxAuthorizationRequestsPerWindow = 5
-- Деякі workflows мають два послідовні Service-запити по 30 секунд максимум.
local handlerTimeoutMilliseconds = math.max(1000, GetConvarInt("Request__HandlerTimeoutMilliseconds", 65000))

local function consumeRateLimit(playerSource)
	local now = GetGameTimer()
	local limit = limitsByPlayer[playerSource]
	if limit == nil or now < limit.startedAt or now - limit.startedAt >= rateLimitWindowMilliseconds then
		limitsByPlayer[playerSource] = { startedAt = now, count = 1 }
		return true
	end

	if limit.count >= maxRequestsPerWindow then return false end
	limit.count = limit.count + 1
	return true
end

local function consumeAuthorizationRateLimit(playerSource, action)
	if action:sub(1, 14) ~= "authorization." then return true end

	local now = GetGameTimer()
	local limit = authorizationLimitsByPlayer[playerSource]
	if limit == nil or now < limit.startedAt or now - limit.startedAt >= authorizationWindowMilliseconds then
		authorizationLimitsByPlayer[playerSource] = { startedAt = now, count = 1 }
		return true
	end
	if limit.count >= maxAuthorizationRequestsPerWindow then return false end
	limit.count = limit.count + 1
	return true
end

function VoliaRequestDispatcher.use(middleware)
	assert(type(middleware) == "function", "Middleware запиту має бути функцією")
	table.insert(middlewares, middleware)
end

local function validateRequirements(action, requirements)
	assert(type(requirements) == "table",
		("Action '%s' повинен мати явні вимоги доступу або public = true"):format(action))

	local isPublic = requirements.public == true
	local hasAccessRequirements = requirements.lifecycle ~= nil
		or requirements.authorization ~= nil
		or requirements.spawnStatus ~= nil
		or requirements.accessProfile ~= nil
		or requirements.characterStatus ~= nil

	assert(isPublic or hasAccessRequirements,
		("Action '%s' повинен мати хоча б одну вимогу доступу або public = true"):format(action))
	assert(not (isPublic and hasAccessRequirements),
		("Публічний action '%s' не може одночасно мати вимоги доступу"):format(action))
end

function VoliaRequestDispatcher.register(action, requirements, handler)
	assert(type(action) == "string" and action ~= "", "Action запиту не може бути порожнім")
	assert(type(handler) == "function", "Handler запиту має бути функцією")
	assert(handlers[action] == nil, ("Action вже зареєстрований: %s"):format(action))
	validateRequirements(action, requirements)

	handlers[action] = {
		requirements = requirements,
		handler = handler
	}
end

local function sendResponse(playerSource, request, success, message, data)
	TriggerClientEvent("volia:request:response", playerSource, {
		id = request.id,
		action = request.action,
		success = success,
		message = message,
		data = data
	})
end

RegisterNetEvent("volia:request", function(request)
	local playerSource = tonumber(source)
	if playerSource == nil or not VoliaContracts.isClientRequest(request) then
		return
	end
	if not consumeRateLimit(playerSource) then
		sendResponse(playerSource, request, false, "Забагато запитів. Спробуйте трохи пізніше", {
			code = "request_rate_limited"
		})
		return
	end
	if not consumeAuthorizationRateLimit(playerSource, request.action) then
		sendResponse(playerSource, request, false, "Забагато запитів авторизації. Спробуйте трохи пізніше", {
			code = "authorization_rate_limited"
		})
		return
	end

	local action = request.action
	local registered = handlers[action]
	local responded = false
	local sessionGeneration = VoliaPlayerSession.getGeneration(playerSource)
	nextPendingRequestId = nextPendingRequestId + 1
	local pendingRequestId = nextPendingRequestId

	local function respond(success, message, data)
		if responded then
			return
		end

		responded = true
		pendingRequests[pendingRequestId] = nil
		if sessionGeneration ~= nil and VoliaPlayerSession.isCurrent(playerSource, sessionGeneration) then
			sendResponse(playerSource, request, success, message, data)
		end
	end

	pendingRequests[pendingRequestId] = {
		playerSource = playerSource,
		deadline = os.time() + math.ceil(handlerTimeoutMilliseconds / 1000),
		respond = respond
	}

	if registered == nil then
		respond(false, "Невідомий або некоректний запит")
		return
	end

	local context = {
		playerSource = playerSource,
		action = action,
		payload = request.payload,
		state = nil,
		requirements = registered.requirements,
		sessionGeneration = sessionGeneration
	}

	local function execute(index)
		if index <= #middlewares then
			local middleware = middlewares[index]
			return middleware(context, function()
				return execute(index + 1)
			end, respond)
		end

		local ok, success, message, data = pcall(
			registered.handler,
			context.playerSource,
			context.payload,
			context.state,
			respond)

		if not ok then
			logger.error(("Помилка handler '%s' гравця %s: %s")
				:format(tostring(action), tostring(playerSource), tostring(success)))
			respond(false, "Внутрішня помилка обробки запиту")
			return
		end

		if success ~= nil then
			respond(success ~= false, message, data)
		end
	end

	local ok, errorMessage = pcall(execute, 1)
	if not ok then
		logger.error(("Помилка pipeline '%s' гравця %s: %s")
			:format(tostring(action), tostring(playerSource), tostring(errorMessage)))
		respond(false, "Внутрішня помилка обробки запиту")
	end
end)

function VoliaRequestDispatcher.removePlayer(playerSource)
	limitsByPlayer[playerSource] = nil
	authorizationLimitsByPlayer[playerSource] = nil
	for requestId, pending in pairs(pendingRequests) do
		if pending.playerSource == playerSource then pendingRequests[requestId] = nil end
	end
end

CreateThread(function()
	while VoliaResourceRuntime.isActive() do
		local now = os.time()
		local expired = {}
		for _, pending in pairs(pendingRequests) do
			if now >= pending.deadline then expired[#expired + 1] = pending end
		end
		for _, pending in ipairs(expired) do
			pending.respond(false, "Перевищено час виконання запиту", {
				code = "request_timeout"
			})
		end
		Wait(1000)
	end
end)

VoliaRequestDispatcher.register(
	"state.requestSnapshot",
	{ public = true },
	function(playerSource)
		VoliaStateSynchronizer.sendSnapshot(playerSource)
		VoliaStateSynchronizer.sendPlayerSnapshot(playerSource)

		local flow = VoliaAuthorizationAttemptRegistry.getByPlayer(playerSource)
		if flow ~= nil and type(flow.authorizationUrl) == "string" then
			TriggerClientEvent("volia:authorization:flowStarted", playerSource, {
				flowId = flow.flowId,
				authorizationUrl = flow.authorizationUrl
			})
		end

		local twoFactorChallenge = VoliaTwoFactorAuthenticationChallengeRegistry.get(playerSource)
		if twoFactorChallenge ~= nil then
			TriggerClientEvent("volia:authorization:twoFactorRequired", playerSource, {
				challengeId = twoFactorChallenge.id,
				status = twoFactorChallenge.status,
				remainingAttempts = twoFactorChallenge.remainingAttempts,
				expiresAt = twoFactorChallenge.expiresAt
			})
		end

		return true, "Стан синхронізовано"
	end)

VoliaRequestDispatcher.use(function(context, next, respond)
	local allowed, reason, playerState = VoliaPlayerStateGuard.require(
		context.playerSource,
		context.requirements)

	if not allowed then
		respond(false, reason)
		return
	end

	context.state = playerState
	return next()
end)
