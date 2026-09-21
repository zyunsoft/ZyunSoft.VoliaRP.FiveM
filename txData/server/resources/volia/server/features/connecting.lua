local ServiceClient = Volia.ServiceClient
local PlayerConnection = ServiceClient.Server.PlayerConnection or {}
local Identifiers = Volia.Player.Identifiers
local State = Volia.Player.State
local connections = {}
local pendingConnections = {}

---@class PlayerConnectionResponse
---@field userId integer
---@field characters table[]

---@param identifiers VoliaPlayerIdentifierMap
---@param callback fun(response: PlayerConnectionResponse|nil, error: ServiceError|nil)|nil
function PlayerConnection.resolve(identifiers, callback)
	local license = Identifiers.getLicense(identifiers)
	local ip = Identifiers.getIp(identifiers)

	return ServiceClient.Core.Client.execute({
		scope = 'server',
		operation = 'server.player-connection.resolve',
		path = '/api/fivem/server/player-connection',
		method = 'POST',
		body = {
			fivem = identifiers.fivem,
			license = license,
			discord = identifiers.discord,
			ip = ip,
		},
	}, callback)
end

ServiceClient.Server.PlayerConnection = PlayerConnection

---@param playerSource number
---@return PlayerConnectionResponse|nil
function PlayerConnection.get(playerSource)
	return connections[tostring(playerSource)]
end

-- Викликається до запуску сесії: oldID належить playerConnecting,
-- playerSource — вже остаточний мережевий ідентифікатор.
function PlayerConnection.bind(playerSource, oldID)
	local key = tostring(oldID)
	local pending = pendingConnections[key]
	if pending == nil or pending.response == nil then return false end
	if GetPlayerName(playerSource) == nil then return false end
	local license = Identifiers.getLicense(Identifiers.read(playerSource))
	if license ~= pending.license then return false end
	if not State.setUserId(playerSource, pending.response.userId) then return false end

	connections[tostring(playerSource)] = pending.response
	pendingConnections[key] = nil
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

	local identifiers = Identifiers.read(normalizedPlayerSource)
	local license = Identifiers.getLicense(identifiers)
	local ip = Identifiers.getIp(identifiers)
	if license == nil or ip == nil then
		if callback ~= nil then callback(false, nil) end
		return false
	end

	PlayerConnection.resolve(identifiers, function(response, connectionError)
		local success = connectionError == nil
			and type(response) == 'table'
			and response.userId ~= nil
			and type(response.characters) == 'table'
			and GetPlayerName(normalizedPlayerSource) ~= nil
		if success then
			connections[tostring(normalizedPlayerSource)] = response
			State.setUserId(normalizedPlayerSource, response.userId)
		end

		if callback ~= nil then callback(success, connectionError) end
	end)
	return true
end

AddEventHandler('playerConnecting', function(_, _, deferrals)
	local playerSource = source
	local unavailableMessage =
		'Сервер тимчасово недоступний. Спробуйте підключитися пізніше'

	deferrals.defer()
	Wait(0)
	local identifiers = Identifiers.read(playerSource)
	local license = Identifiers.getLicense(identifiers)
	local ip = Identifiers.getIp(identifiers)

	if license == nil or ip == nil then
		return deferrals.done(
			'Не вдалося отримати обов’язкові ідентифікатори підключення. Перезапустіть FiveM і повторіть спробу')
	end

	local key = tostring(playerSource)
	local pending = { license = license }
	pendingConnections[key] = pending
	local function isCurrent()
		return pendingConnections[key] == pending
	end
	-- Незавершене завантаження клієнта не має утримувати контекст назавжди.
	SetTimeout(300000, function()
		if isCurrent() then pendingConnections[key] = nil end
	end)

	PlayerConnection.resolve(identifiers, function(response, connectionError)
		if not isCurrent() then return end
		if connectionError ~= nil then
			pendingConnections[key] = nil
			Volia.Logger.warning(
				('Не вдалося підготувати гравця до підключення [%s]: %s'):format(
					tostring(connectionError.code),
					ServiceClient.Core.Errors.describe(connectionError)))

			Wait(0)
			return deferrals.done(
				Volia.ServiceClient.Core.Client.getErrorMessage(
					connectionError,
					unavailableMessage))
		end

		if type(response) ~= 'table'
			or response.userId == nil
			or type(response.characters) ~= 'table' then
			Volia.Logger.error('Сервіс не повернув повний контекст користувача')
			pendingConnections[key] = nil
			return deferrals.done(unavailableMessage)
		end

		pending.response = response

		deferrals.done()
	end)
end)

AddEventHandler('playerDropped', function()
	connections[tostring(source)] = nil
	pendingConnections[tostring(source)] = nil
end)
