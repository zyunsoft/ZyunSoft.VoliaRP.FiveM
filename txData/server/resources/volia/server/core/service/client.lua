local Client = {}
local ServiceClient = Volia.ServiceClient

local function joinUrl(baseAddress, path)
	if path:sub(1, 1) == '/' then
		return baseAddress .. path
	end

	return baseAddress .. '/' .. path
end

local function complete(callback, data, error)
	if callback ~= nil then
		callback(data, error)
	end
end

---@param serviceError ServiceError|nil
---@param fallbackMessage string
---@return string
function Client.getErrorMessage(serviceError, fallbackMessage)
	if serviceError == nil then
		return fallbackMessage
	end

	local details = serviceError.details
	if type(details) == 'table'
		and type(details.title) == 'string'
		and details.title ~= '' then
		return details.title
	end

	if serviceError.code ~= 'transport_error'
		and serviceError.code ~= 'invalid_response'
		and type(serviceError.message) == 'string'
		and serviceError.message ~= '' then
		return serviceError.message
	end

	return fallbackMessage
end

---@class ServiceOperation
---@field scope 'server'|'user'|'character'
---@field source number|nil
---@field userId string|nil Captured owner for queued requests that may finish after disconnect.
---@field operation string
---@field path string
---@field method string
---@field body table|nil
---@field awaitOutcome boolean|nil Keep mutations serialized until the actual HTTP outcome, even after the normal wait budget.

---@param operation ServiceOperation
---@param callback fun(data: any|nil, error: ServiceError|nil)|nil
function Client.execute(operation, callback)
	local config = ServiceClient.Core.Config
	local completed = false
	local timeoutId
	local function finish(data, error)
		if completed then return end
		completed = true
		if timeoutId ~= nil then ClearTimeout(timeoutId) end
		complete(callback, data, error)
	end

	timeoutId = SetTimeout(config.requestTimeoutMilliseconds, function()
		timeoutId = nil
		if operation.awaitOutcome then
			Volia.Logger.warn(('Сервісна дія %s ще виконується; очікую фактичний результат.'):format(operation.operation))
			return
		end
		finish(nil, ServiceClient.Core.Errors.create(
			'request_timeout',
			'Час очікування відповіді від сервісу вичерпано.',
			nil,
			{ operation = operation.operation }))
	end)

	if config.baseAddress == '' then
		return finish(nil, ServiceClient.Core.Errors.create(
			'configuration_error',
			'Не налаштовано Service__BaseAddress.',
			nil,
			nil))
	end

	local context = {
		scope = operation.scope,
		userId = operation.userId,
		source = operation.source,
		operation = operation.operation,
		url = joinUrl(config.baseAddress, operation.path),
		method = operation.method,
		body = operation.body,
		headers = {
			['Accept'] = 'application/json',
		},
	}

	ServiceClient.Core.Middleware.run(context, function(middlewareError)
		if completed then return end
		if middlewareError ~= nil then
			return finish(nil, middlewareError)
		end

		local payload = ''

		if context.body ~= nil then
			local ok, encoded = pcall(json.encode, context.body)

			if not ok then
				return finish(nil, ServiceClient.Core.Errors.create(
					'serialization_error',
					'Не вдалося серіалізувати тіло запиту.',
					nil,
					nil))
			end

			payload = encoded
			context.headers['Content-Type'] = 'application/json'
		end

		PerformHttpRequest(
			context.url,
			function(status, body, _, transportError)
				if completed then return end
				local data, responseError = ServiceClient.Core.Response.parse(
					status,
					body,
					transportError)

				finish(data, responseError)
			end,
			context.method,
			payload,
			context.headers,
			{
				followLocation = true,
			})
	end)
end

ServiceClient.Core.Client = Client
