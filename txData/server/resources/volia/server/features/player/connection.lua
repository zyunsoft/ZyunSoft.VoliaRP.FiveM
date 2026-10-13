Volia = Volia or {}
Volia.Player = Volia.Player or {}

local ServiceClient = Volia.ServiceClient
local State = Volia.Player.State
local Dimension = Volia.Player.Dimension
local PlayerConnection = ServiceClient.Server.PlayerConnection or {}
local connections = {}
local pendingConnections = {}

---@class VoliaPlayerIdentifiers
---@field fivem string|nil
---@field license string|nil
---@field license2 string|nil
---@field discord string|nil

---@class VoliaPlayerConnectionResponse
---@field userId string
---@field fiveM string
---@field license string
---@field discord string
---@field characters table[]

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

---@param identifiers VoliaPlayerIdentifiers
---@param callback fun(response: VoliaPlayerConnectionResponse|nil, error: ServiceError|nil)|nil
function PlayerConnection.resolve(identifiers, callback)
	if type(identifiers) ~= 'table' or not hasRequiredIdentifiers(identifiers) then
		local error = ServiceClient.Core.Errors.create(
			'missing_player_identifier',
			'Не вдалося отримати обов’язкові ідентифікатори гравця.',
			nil,
			nil)
		Volia.Logger.warn(error.message)
		if callback ~= nil then callback(nil, error) end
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
		if connectionError == nil and (type(response) ~= 'table'
			or type(response.userId) ~= 'string'
			or type(response.characters) ~= 'table') then
			response = nil
			connectionError = ServiceClient.Core.Errors.create(
				'invalid_connection_response', 'Сервіс повернув неповний контекст користувача.', nil, nil)
		end
		if connectionError ~= nil then
			Volia.Logger.warn(('Не вдалося отримати контекст підключення [%s]: %s'):format(
				tostring(connectionError.code), ServiceClient.Core.Errors.describe(connectionError)))
		end
		if callback ~= nil then callback(response, connectionError) end
	end)
end

ServiceClient.Server.PlayerConnection = PlayerConnection

---@param playerSource number|string
---@return VoliaPlayerConnectionResponse|nil
function PlayerConnection.get(playerSource)
	local normalizedPlayerSource = tonumber(playerSource)
	if normalizedPlayerSource == nil then return nil end
	return connections[tostring(normalizedPlayerSource)]
end

---@param playerSource number
---@param connection VoliaPlayerConnectionResponse
---@param characterId string
---@return boolean
local function selectCharacter(playerSource, connection, characterId)
	for _, character in ipairs(connection.characters) do
		if type(character) == 'table' and character.id == characterId then
			if not State.setSelectedCharacterId(playerSource, characterId) then return false end
			if not State.setCharacterVisuals(playerSource, character) then return false end
			if not State.setCharacterSpawnPosition(playerSource, {
				x = character.positionX,
				y = character.positionY,
				z = character.positionZ,
				heading = character.positionHeading,
			}) then
				return false
			end
			return true
		end
	end

	Volia.Logger.warn(('Персонаж %s не належить контексту підключення гравця %s.'):format(
		tostring(characterId), tostring(playerSource)))
	return false
end

---@param playerSource number
---@param connection VoliaPlayerConnectionResponse
---@return boolean
local function selectFirstCharacter(playerSource, connection)
	local firstCharacter = connection.characters[1]
	if type(firstCharacter) ~= 'table' or type(firstCharacter.id) ~= 'string' then
		Volia.Logger.error(('У контексті підключення гравця %s немає коректного першого персонажа.'):format(
			tostring(playerSource)))
		return false
	end

	return selectCharacter(playerSource, connection, firstCharacter.id)
end

---@param playerSource number
---@param oldPlayerSource number|string
---@return boolean
function PlayerConnection.bind(playerSource, oldPlayerSource)
	local oldKey = tostring(oldPlayerSource)
	local pending = pendingConnections[oldKey]
	if pending == nil or pending.response == nil or GetPlayerName(playerSource) == nil then
		Volia.Logger.error(('Немає підготовленого контексту або активного гравця для прив’язки сесії %s.'):format(
			tostring(playerSource)))
		return false
	end

	local identifiers = readIdentifiers(playerSource)
	if getLicense(identifiers) ~= pending.license then
		pendingConnections[oldKey] = nil
		Volia.Logger.warn(('Ідентифікатор ліцензії гравця %s не відповідає підготовленій сесії.'):format(
			tostring(playerSource)))
		return false
	end

	if not State.setUserId(playerSource, pending.response.userId) then
		return false
	end

	connections[tostring(playerSource)] = pending.response
	pendingConnections[oldKey] = nil
	return true
end

---@param playerSource number|string
---@param callback fun(success: boolean, error: ServiceError|nil)|nil
---@return boolean
function PlayerConnection.refresh(playerSource, callback)
	local normalizedPlayerSource = tonumber(playerSource)
	if normalizedPlayerSource == nil or GetPlayerName(normalizedPlayerSource) == nil then
		if callback ~= nil then callback(false, nil) end
		return false
	end

	local identifiers = readIdentifiers(normalizedPlayerSource)
	if not hasRequiredIdentifiers(identifiers) then
		Volia.Logger.warn(('Не вдалося отримати обов’язкові ідентифікатори для оновлення контексту гравця %s.'):format(
			tostring(normalizedPlayerSource)))
		if callback ~= nil then
			callback(false, ServiceClient.Core.Errors.create(
				'missing_player_identifier',
				'Не вдалося отримати обов’язкові ідентифікатори гравця.',
				nil,
				nil))
		end
		return false
	end

	PlayerConnection.resolve(identifiers, function(response, connectionError)
		local success = connectionError == nil
			and type(response) == 'table'
			and type(response.userId) == 'string'
			and type(response.characters) == 'table'
			and GetPlayerName(normalizedPlayerSource) ~= nil

		if success and State.setUserId(normalizedPlayerSource, response.userId) then
			connections[tostring(normalizedPlayerSource)] = response
			success = selectFirstCharacter(normalizedPlayerSource, response)
		elseif success then
			success = false
		end

		if callback ~= nil then callback(success, connectionError) end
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
			'Не вдалося отримати обов’язкові ідентифікатори. Перезапустіть FiveM і повторіть спробу.')
	end

	local pending = { license = license }
	pendingConnections[key] = pending
	SetTimeout(300000, function()
		if pendingConnections[key] == pending then
			pendingConnections[key] = nil
		end
	end)

	PlayerConnection.resolve(identifiers, function(response, connectionError)
		if pendingConnections[key] ~= pending then return end

		if connectionError ~= nil then
			pendingConnections[key] = nil
			return deferrals.done(ServiceClient.Core.Client.getErrorMessage(
				connectionError,
				'Сервер тимчасово недоступний. Спробуйте підключитися пізніше.'))
		end

		pending.response = response
		deferrals.done()
	end)
end)

AddEventHandler('playerJoining', function(oldPlayerSource)
	local playerSource = source
	if Dimension.enterPrivate(playerSource) == nil then
		return DropPlayer(playerSource, 'Не вдалося підготувати ігровий вимір. Спробуйте підключитися повторно.')
	end

	if not PlayerConnection.bind(playerSource, oldPlayerSource) then
		return DropPlayer(playerSource, 'Не вдалося підготувати ігрову сесію. Спробуйте підключитися повторно.')
	end

	local connection = PlayerConnection.get(playerSource)
	if connection == nil then
		Volia.Logger.error(('Втрачено контекст підключення гравця %s після прив’язки сесії.'):format(
			tostring(playerSource)))
		return DropPlayer(playerSource, 'Не вдалося завантажити персонажа. Спробуйте підключитися повторно.')
	end
	if not selectFirstCharacter(playerSource, connection) then
		return DropPlayer(playerSource, 'Не вдалося завантажити персонажа. Спробуйте підключитися повторно.')
	end
end)

RegisterNetEvent('volia:player:character:select', function(characterId)
	local playerSource = source
	local connection = PlayerConnection.get(playerSource)
	if type(characterId) ~= 'string' or connection == nil then return end
	selectCharacter(playerSource, connection, characterId)
end)

AddEventHandler('playerDropped', function()
	local playerSource = source
	connections[tostring(playerSource)] = nil
	pendingConnections[tostring(playerSource)] = nil
end)

AddEventHandler('onResourceStart', function(resourceName)
	if resourceName ~= GetCurrentResourceName() then return end

	for _, playerSource in ipairs(GetPlayers()) do
		Dimension.enterPrivate(tonumber(playerSource))
		PlayerConnection.refresh(playerSource)
	end
end)
