-- Єдина server-side точка входу для всіх запитів клієнта.

VoliaRequestDispatcher = {}

local handlers = {}
local middlewares = {}

function VoliaRequestDispatcher.use(middleware)
	assert(type(middleware) == "function", "Middleware запиту має бути функцією")
	table.insert(middlewares, middleware)
end

function VoliaRequestDispatcher.register(action, requirements, handler)
	assert(type(action) == "string" and action ~= "", "Action запиту не може бути порожнім")
	assert(type(handler) == "function", "Handler запиту має бути функцією")
	assert(handlers[action] == nil, ("Action вже зареєстрований: %s"):format(action))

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
	if type(request) ~= "table" then
		return
	end

	local action = request.action
	local registered = handlers[action]
	local responded = false

	local function respond(success, message, data)
		if responded then
			return
		end

		responded = true
		sendResponse(playerSource, request, success, message, data)
	end

	if type(request.id) ~= "string" or request.id == "" or registered == nil then
		respond(false, "Невідомий або некоректний запит")
		return
	end

	local context = {
		playerSource = playerSource,
		action = action,
		payload = request.payload,
		state = nil,
		requirements = registered.requirements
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
			respond(false, success)
			return
		end

		if success ~= nil then
			respond(success ~= false, message, data)
		end
	end

	local ok, errorMessage = pcall(execute, 1)
	if not ok then
		respond(false, errorMessage)
	end
end)

VoliaRequestDispatcher.register(
	"state.requestSnapshot",
	nil,
	function(playerSource)
		VoliaStateSynchronizer.sendSnapshot(playerSource)
		VoliaStateSynchronizer.sendPlayerSnapshot(playerSource)

		local flow = VoliaRuntimeAuthFlowRegistry.getByPlayer(playerSource)
		if flow ~= nil and flow.completion == nil and type(flow.authorizationUrl) == "string" then
			TriggerClientEvent("volia:authorization:flowStarted", playerSource, {
				flowId = flow.flowId,
				authorizationUrl = flow.authorizationUrl
			})
		end

		return true, "Стан синхронізовано"
	end)

-- Базова state middleware. Інші middleware (session, rate limit, permissions)
-- додаються через VoliaRequestDispatcher.use().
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
