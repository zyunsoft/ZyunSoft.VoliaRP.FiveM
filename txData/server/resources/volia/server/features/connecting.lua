local ServiceClient = Volia.ServiceClient
local PlayerConnection = ServiceClient.Server.PlayerConnection or {}
local Identifiers = Volia.Player.Identifiers
local State = Volia.Player.State

---@class PlayerConnectionResponse
---@field userId integer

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

AddEventHandler('playerConnecting', function(_, _, deferrals)
	local playerSource = source
	local unavailableMessage =
		'Сервер тимчасово недоступний. Спробуйте підключитися пізніше'

	deferrals.defer()
	Wait(0)
	local identifiers = Identifiers.read(playerSource)

	if identifiers.fivem == nil then
		return deferrals.done(
			'Увійдіть у свій обліковий запис Cfx.re і повторіть спробу')
	end

	if identifiers.discord == nil then
		return deferrals.done(
			'Прив’яжіть Discord до свого облікового запису https://portal.cfx.re/account/linked-accounts та повторіть спробу')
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

		if response == nil or response.userId == nil then
			Volia.Logger.error('Сервіс не повернув ідентифікатор користувача')
			return deferrals.done(unavailableMessage)
		end

		if not State.setUserId(playerSource, response.userId) then
			Volia.Logger.error('Не вдалося отримати серверний контекст гравця')
			return deferrals.done(unavailableMessage)
		end

		deferrals.done()
	end)
end)
