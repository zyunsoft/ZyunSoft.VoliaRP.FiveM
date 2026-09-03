local ServiceClient = Volia.ServiceClient
local PlayerConnection = ServiceClient.Server.PlayerConnection or {}

---@class PlayerConnectionRequest
---@field fivem string
---@field license string|nil
---@field discord string

---@class PlayerConnectionResponse
---@field userId integer

---@param identifiers VoliaPlayerIdentifierMap
---@param callback fun(response: PlayerConnectionResponse|nil, error: ServiceError|nil)|nil
function PlayerConnection.resolve(identifiers, callback)
	local license = Volia.PlayerIdentifiers.getLicense(identifiers)

	return ServiceClient.Core.Client.execute({
		scope = 'server',
		operation = 'server.player-connection.resolve',
		path = '/api/fivem/server/player-connection',
		method = 'POST',
		body = {
			fivem = identifiers.fivem,
			license = license,
			discord = identifiers.discord,
		},
	}, callback)
end

ServiceClient.Server.PlayerConnection = PlayerConnection
