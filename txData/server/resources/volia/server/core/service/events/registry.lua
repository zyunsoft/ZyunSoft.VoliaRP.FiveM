local ServiceClient = Volia.ServiceClient
local Events = ServiceClient.Server.Events
local handlers = {}

---@alias ServiceEventHandler fun(event: Event, done: fun(error: ServiceError|nil))

---@param eventType string
---@param handler ServiceEventHandler
function Events.register(eventType, handler)
	assert(
		type(eventType) == 'string' and type(handler) == 'function' and handlers[eventType] == nil,
		'Invalid or duplicate service event handler'
	)
	handlers[eventType] = handler
end

---@param eventType string
function Events.unregister(eventType)
	handlers[eventType] = nil
end

---@param event Event
---@param callback fun(error: ServiceError|nil)
function Events.dispatch(event, callback)
	local handler = handlers[event.type]

	if handler == nil then
		return callback(
			ServiceClient.Core.Errors.create(
				'unknown_event',
				'Не зареєстровано обробник події сервісу.',
				nil,
				{
					eventType = event.type,
				}
			)
		)
	end

	local completed = false

	local function done(error)
		if completed then
			return
		end

		completed = true

		if error ~= nil and type(error) ~= 'table' then
			error = ServiceClient.Core.Errors.create('event_handler_error', tostring(error), nil, nil)
		end

		callback(error)
	end

	local ok, invocationError = xpcall(function()
		handler(event, done)
	end, debug.traceback)

	if not ok then
		done(
			ServiceClient.Core.Errors.create(
				'event_handler_error',
				'Обробник події сервісу завершився з помилкою.',
				nil,
				{
					trace = invocationError,
				}
			)
		)
	end
end
