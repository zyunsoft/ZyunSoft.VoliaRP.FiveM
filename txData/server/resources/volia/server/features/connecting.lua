local ServiceClient = Volia.ServiceClient
local PlayerConnection = ServiceClient.Server.PlayerConnection or {}
local Identifiers = Volia.Player.Identifiers
local State = Volia.Player.State
local connections = {}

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

	PlayerConnection.resolve(identifiers, function(response, connectionError)
		if connectionError ~= nil then
			Volia.Logger.warning(
				('Не вдалося підготувати гравця до підключення [%s]: %s'):format(
					tostring(connectionError.code),
					tostring(connectionError.message)))

			Wait(0)
			return deferrals.done(
				Volia.ServiceClient.Core.Client.getErrorMessage(
					connectionError,
					unavailableMessage))
		end

		if response == nil
			or response.userId == nil
			or type(response.characters) ~= 'table' then
			Volia.Logger.error('Сервіс не повернув повний контекст користувача')
			return deferrals.done(unavailableMessage)
		end

		if not State.setUserId(playerSource, response.userId) then
			Volia.Logger.error('Не вдалося отримати серверний контекст гравця')
			return deferrals.done(unavailableMessage)
		end

		connections[tostring(playerSource)] = response

		deferrals.done()
	end)
end)

AddEventHandler('playerDropped', function()
	connections[tostring(source)] = nil
end)
