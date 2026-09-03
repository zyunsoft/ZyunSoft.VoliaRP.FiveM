local State = Volia.ServiceClient.Server.State
local handlers = {}

---@alias StateHandler fun(snapshot: StateSnapshot, previous: StateSnapshot|nil, event: Event, done: fun(error: ServiceError|nil))

---@param scope string
---@param handler StateHandler
function State.register(scope, handler)
	local scopeHandlers = handlers[scope]

	if scopeHandlers == nil then
		scopeHandlers = {}
		handlers[scope] = scopeHandlers
	end

	scopeHandlers[#scopeHandlers + 1] = handler
end

---@param scope string
function State.unregister(scope)
	handlers[scope] = nil
end

---@param snapshot StateSnapshot
---@param previous StateSnapshot|nil
---@param event Event
---@param callback fun(error: ServiceError|nil)
function State.dispatch(snapshot, previous, event, callback)
	local scopeHandlers = handlers[snapshot.scope] or {}
	local index = 1

	local function next(error)
		if error ~= nil then
			return callback(error)
		end

		local handler = scopeHandlers[index]
		index = index + 1

		if handler == nil then
			return callback(nil)
		end

		local completed = false

		local function done(handlerError)
			if completed then
				return
			end

			completed = true

			if handlerError ~= nil and type(handlerError) ~= 'table' then
				handlerError = Volia.ServiceClient.Core.Errors.create(
					'state_handler_error',
					tostring(handlerError),
					nil,
					nil)
			end

			next(handlerError)
		end

		local ok, invocationError = xpcall(function()
			handler(snapshot, previous, event, done)
		end, debug.traceback)

		if not ok then
			done(Volia.ServiceClient.Core.Errors.create(
				'state_handler_error',
				'Обробник стану завершився з помилкою.',
				nil,
				{
					scope = snapshot.scope,
					trace = invocationError,
				}))
		end
	end

	next(nil)
end
