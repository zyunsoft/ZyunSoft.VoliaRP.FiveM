local State = Volia.ServiceClient.Server.State
local Events = Volia.ServiceClient.Server.Events

local stateEventType = 'state.changed'

---@param update table
---@param event Event
---@param callback fun(error: ServiceError|nil)
function State.apply(update, event, callback)
	if type(update) ~= 'table'
		or type(update.scope) ~= 'string'
		or update.scope == '' then
		return callback(Volia.ServiceClient.Core.Errors.create(
			'invalid_state',
			'Сервіс повернув некоректний стан.',
			nil,
			nil))
	end

	local scope = update.scope
	local id = update.id

	if scope == State.SERVER_SCOPE then
		id = 'global'
	elseif id == nil or tostring(id) == '' then
		return callback(Volia.ServiceClient.Core.Errors.create(
			'invalid_state_subject',
			'Сервіс не вказав власника стану.',
			nil,
			nil))
	else
		id = tostring(id)
	end

	local revision = tonumber(update.revision)

	if revision == nil or revision <= 0 then
		return callback(Volia.ServiceClient.Core.Errors.create(
			'invalid_state_revision',
			'Сервіс повернув некоректну ревізію стану.',
			nil,
			nil))
	end

	local state = update.state

	if type(state) ~= 'table' then
		return callback(Volia.ServiceClient.Core.Errors.create(
			'invalid_state_data',
			'Сервіс повернув некоректні дані стану.',
			nil,
			nil))
	end

	local userId = update.userId

	if scope == 'character' then
		if userId == nil or tostring(userId) == '' then
			return callback(Volia.ServiceClient.Core.Errors.create(
				'invalid_state_owner',
				'Сервіс не вказав користувача персонажа.',
				nil,
				nil))
		end

		userId = tostring(userId)
	end

	local previous = State.get(scope, id)

	if previous ~= nil and revision <= previous.revision then
		return callback(nil)
	end

	local snapshot = {
		scope = scope,
		id = id,
		revision = revision,
		state = state,
		updatedAt = update.updatedAt or (event and event.createdAt or nil),
		userId = userId,
	}

	State.dispatch(snapshot, previous, event, function(handlerError)
		if handlerError ~= nil then
			return callback(handlerError)
		end

		State.Cache.store(snapshot)
		callback(nil)
	end)
end

---@param event Event
---@param callback fun(error: ServiceError|nil)
function State.receive(event, callback)
	return State.apply(event.payload, event, callback)
end

Events.register(stateEventType, function(event, done)
	State.receive(event, done)
end)
