local ServiceClient = Volia.ServiceClient
local ServiceEvents = ServiceClient.Server.ServiceEvents
local handlers = {}

---@alias ServiceEventHandler fun(event: ServiceEvent, done: fun(error: ServiceError|nil))

---@param eventType string
---@param handler ServiceEventHandler
function ServiceEvents.register(eventType, handler)
	handlers[eventType] = handler
end

---@param eventType string
function ServiceEvents.unregister(eventType)
	handlers[eventType] = nil
end

---@param event ServiceEvent
---@param callback fun(error: ServiceError|nil)
function ServiceEvents.dispatch(event, callback)
	local handler = handlers[event.type]

	if handler == nil then
		return callback(ServiceClient.Core.Errors.create(
			'unknown_service_event',
			'Не зареєстровано обробник події сервісу.',
			nil,
			{
				eventType = event.type,
			}))
	end

	local completed = false

	local function done(error)
		if completed then
			return
		end

		completed = true

		if error ~= nil and type(error) ~= 'table' then
			error = ServiceClient.Core.Errors.create(
				'service_event_handler_error',
				tostring(error),
				nil,
				nil)
		end

		callback(error)
	end

	local ok, invocationError = xpcall(function()
		handler(event, done)
	end, debug.traceback)

	if not ok then
		done(ServiceClient.Core.Errors.create(
			'service_event_handler_error',
			'Обробник події сервісу завершився з помилкою.',
			nil,
			{
				trace = invocationError,
			}))
	end
end
