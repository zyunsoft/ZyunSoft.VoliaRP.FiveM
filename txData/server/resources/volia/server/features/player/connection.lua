Volia = Volia or {}
Volia.Player = Volia.Player or {}
local ServiceClient = Volia.ServiceClient
local State = Volia.Player.State
local Ownership = Volia.Player.Ownership
local PlayerConnection = {}
local connections, pendingConnections, refreshRequests, users = {}, {}, {}, {}
local connectionUpdatedEvent = 'volia:player:connection:updated'
PlayerConnection.UpdatedEvent = connectionUpdatedEvent
PlayerConnection.CharacterUpdatedEvent = 'volia:player:connection:character-updated'
local function cacheConnection(key, response)
	local previous=connections[key]
	if previous and users[previous.userId] then
		users[previous.userId][key]=nil
		if not next(users[previous.userId]) then users[previous.userId]=nil end
	end
	connections[key]=response
	if response then
		users[response.userId]=users[response.userId] or {}
		users[response.userId][key]=response
	end
end
-- Update only this account's live sessions; no scan of other players and no extra HTTP request.
function PlayerConnection.updateCharacter(userId, snapshot, clearFields)
	for key,connection in pairs(users[userId] or {}) do
		for _,character in ipairs(connection.characters or {}) do
			if character.id==snapshot.id then
				for _,field in ipairs(clearFields or {}) do character[field]=snapshot[field] end
				for field,value in pairs(snapshot) do character[field]=value end
				TriggerEvent(PlayerConnection.CharacterUpdatedEvent,tonumber(key),character.id)
				break
			end
		end
	end
end

---@class VoliaPlayerIdentifiers
---@field fivem string|nil
---@field license string|nil
---@field license2 string|nil
---@field discord string|nil

---@class VoliaCharacterConnectionResponse
---@field id string
---@field settings table

---@class VoliaPlayerConnectionResponse
---@field userId string
---@field fiveM string
---@field license string
---@field discord string
---@field settings table
---@field characters VoliaCharacterConnectionResponse[]

---@param playerSource number
---@return VoliaPlayerIdentifiers
local function readIdentifiers(playerSource)
	local identifiers = {}

	for _, identifier in ipairs(GetPlayerIdentifiers(playerSource)) do
		local identifierType, identifierValue = identifier:match('^([^:]+):(.+)$')
		if identifierType ~= nil and identifierValue ~= nil and identifiers[identifierType] == nil then
			identifiers[identifierType] = identifierValue
		end
	end

	return identifiers
end

---@param identifiers VoliaPlayerIdentifiers
---@return string|nil
local function getLicense(identifiers)
	return identifiers.license2 or identifiers.license
end

---@param identifiers VoliaPlayerIdentifiers
---@return boolean
local function hasRequiredIdentifiers(identifiers)
	local license = getLicense(identifiers)
	return type(identifiers.fivem) == 'string'
		and identifiers.fivem ~= ''
		and type(license) == 'string'
		and license ~= ''
		and type(identifiers.discord) == 'string'
		and identifiers.discord ~= ''
end

---@param characters any
---@return boolean
local function haveCharacterSettings(characters)
	if type(characters) ~= 'table' then
		return false
	end
	for _, character in ipairs(characters) do
		if type(character) ~= 'table' or type(character.settings) ~= 'table' then
			return false
		end
	end
	return true
end

---@param identifiers VoliaPlayerIdentifiers
---@param callback fun(response: VoliaPlayerConnectionResponse|nil, error: ServiceError|nil)|nil
function PlayerConnection.resolve(identifiers, callback)
	if type(identifiers) ~= 'table' or not hasRequiredIdentifiers(identifiers) then
		local error = ServiceClient.Core.Errors.create(
			'missing_player_identifier',
			'Не вдалося отримати обов’язкові ідентифікатори гравця.',
			nil,
			nil
		)
		Volia.Logger.warn(error.message)
		if callback ~= nil then
			callback(nil, error)
		end
		return false
	end

	return ServiceClient.Core.Client.execute({
		scope = 'server',
		operation = 'server.users.connection',
		path = '/api/fivem/server/users/connection',
		method = 'POST',
		body = {
			fivem = identifiers.fivem,
			license = getLicense(identifiers),
			discord = identifiers.discord,
		},
	}, function(response, connectionError)
		if
			connectionError == nil
			and (
				type(response) ~= 'table'
				or type(response.userId) ~= 'string'
				or type(response.settings) ~= 'table'
				or not haveCharacterSettings(response.characters)
			)
		then
			response = nil
			connectionError = ServiceClient.Core.Errors.create(
				'invalid_connection_response',
				'Сервіс повернув неповний контекст користувача.',
				nil,
				nil
			)
		end
		if connectionError ~= nil then
			Volia.Logger.warn(
				('Не вдалося отримати контекст підключення [%s]: %s'):format(
					tostring(connectionError.code),
					ServiceClient.Core.Errors.describe(connectionError)
				)
			)
		end
		if callback ~= nil then
			callback(response, connectionError)
		end
	end)
end

ServiceClient.Server.PlayerConnection = PlayerConnection

---@param playerSource number|string
---@return VoliaPlayerConnectionResponse|nil
function PlayerConnection.get(playerSource)
	local normalizedPlayerSource = tonumber(playerSource)
	if normalizedPlayerSource == nil then
		return nil
	end
	return connections[tostring(normalizedPlayerSource)]
end

---@param playerSource number
---@param oldPlayerSource number|string
---@return boolean
function PlayerConnection.bind(playerSource, oldPlayerSource)
	local oldKey = tostring(oldPlayerSource)
	local pending = pendingConnections[oldKey]
	if pending == nil or pending.response == nil or GetPlayerName(playerSource) == nil then
		Volia.Logger.error(
			('Немає підготовленого контексту або активного гравця для прив’язки сесії %s.'):format(
				tostring(playerSource)
			)
		)
		return false
	end

	local identifiers = readIdentifiers(playerSource)
	if getLicense(identifiers) ~= pending.license then
		pendingConnections[oldKey] = nil
		Ownership.releaseConnection(pending.lease)
		Volia.Logger.warn(
			('Ідентифікатор ліцензії гравця %s не відповідає підготовленій сесії.'):format(
				tostring(playerSource)
			)
		)
		return false
	end

	if not Ownership.bindConnection(pending.lease,playerSource) or not State.setUserId(playerSource, pending.response.userId) then
		pendingConnections[oldKey]=nil
		Ownership.releaseConnection(pending.lease)
		return false
	end

	cacheConnection(tostring(playerSource), pending.response)
	pendingConnections[oldKey] = nil
	TriggerEvent(connectionUpdatedEvent, playerSource, pending.response)
	return true
end

---@param playerSource number|string
---@param callback fun(success: boolean, error: ServiceError|nil)|nil
---@return boolean
function PlayerConnection.refresh(playerSource, callback)
	local normalizedPlayerSource = tonumber(playerSource)
	if normalizedPlayerSource == nil or GetPlayerName(normalizedPlayerSource) == nil then
		if callback ~= nil then
			callback(false, nil)
		end
		return false
	end

	local identifiers = readIdentifiers(normalizedPlayerSource)
	if not hasRequiredIdentifiers(identifiers) then
		Volia.Logger.warn(
			('Не вдалося отримати обов’язкові ідентифікатори для оновлення контексту гравця %s.'):format(
				tostring(normalizedPlayerSource)
			)
		)
		if callback ~= nil then
			callback(
				false,
				ServiceClient.Core.Errors.create(
					'missing_player_identifier',
					'Не вдалося отримати обов’язкові ідентифікатори гравця.',
					nil,
					nil
				)
			)
		end
		return false
	end

	local key = tostring(normalizedPlayerSource)
	local lease=Ownership.reserveConnection(normalizedPlayerSource,getLicense(identifiers))
	if not lease then
		if callback then callback(false,ServiceClient.Core.Errors.create('user_already_connected',Ownership.connectionInUseMessage)) end
		return false
	end
	local token = {}
	refreshRequests[key] = token
	PlayerConnection.resolve(identifiers, function(response, connectionError)
		if refreshRequests[key] ~= token then
			return
		end
		refreshRequests[key] = nil
		local success = connectionError == nil
			and type(response) == 'table'
			and type(response.userId) == 'string'
			and type(response.settings) == 'table'
			and haveCharacterSettings(response.characters)
			and GetPlayerName(normalizedPlayerSource) ~= nil

		if success and not Ownership.attachUser(lease,response.userId) then
			success=false
			connectionError=ServiceClient.Core.Errors.create('user_already_connected',Ownership.connectionInUseMessage)
		end
		if success and response ~= nil and State.setUserId(normalizedPlayerSource, response.userId) then
			cacheConnection(tostring(normalizedPlayerSource), response)
			TriggerEvent(connectionUpdatedEvent, normalizedPlayerSource, response)
		elseif success then
			success = false
		end
		if not success and connections[key]==nil then Ownership.releaseConnection(lease) end

		if callback ~= nil then
			callback(success, connectionError)
		end
	end)
	return true
end

AddEventHandler('playerConnecting', function(_, _, deferrals)
	local playerSource = source
	local identifiers = readIdentifiers(playerSource)
	local license = getLicense(identifiers)
	local key = tostring(playerSource)

	deferrals.defer()
	Wait(0)

	if not hasRequiredIdentifiers(identifiers) then
		return deferrals.done(
			'Не вдалося отримати обов’язкові ідентифікатори. Перезапустіть FiveM і повторіть спробу.'
		)
	end

	local previous=pendingConnections[key]
	if previous then Ownership.releaseConnection(previous.lease) end
	local lease=Ownership.reserveConnection(playerSource,license)
	if not lease then return deferrals.done(Ownership.connectionInUseMessage) end
	local pending = { license = license,lease=lease }
	pendingConnections[key] = pending
	SetTimeout(300000, function()
		if pendingConnections[key] == pending then
			pendingConnections[key] = nil
			Ownership.releaseConnection(pending.lease)
			if not pending.finished then pending.finished=true;deferrals.done('Час підключення вичерпано. Спробуйте ще раз.') end
		end
	end)

	PlayerConnection.resolve(identifiers, function(response, connectionError)
		if pendingConnections[key] ~= pending then
			return
		end

		if connectionError ~= nil then
			pendingConnections[key] = nil
			Ownership.releaseConnection(pending.lease)
			pending.finished=true
			return deferrals.done(
				ServiceClient.Core.Client.getErrorMessage(
					connectionError,
					'Сервер тимчасово недоступний. Спробуйте підключитися пізніше.'
				)
			)
		end

		if not Ownership.attachUser(pending.lease,response.userId) then
			pendingConnections[key]=nil;Ownership.releaseConnection(pending.lease);pending.finished=true
			return deferrals.done(Ownership.connectionInUseMessage)
		end
		pending.response = response
		pending.finished=true
		deferrals.done()
	end)
end)

AddEventHandler('playerDropped', function()
	local key = tostring(source)
	if pendingConnections[key] then Ownership.releaseConnection(pendingConnections[key].lease) end
	cacheConnection(key,nil)
	pendingConnections[key], refreshRequests[key] = nil, nil
end)
