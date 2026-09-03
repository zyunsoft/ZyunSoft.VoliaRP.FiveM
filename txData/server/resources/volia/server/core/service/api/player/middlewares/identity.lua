local ServiceClient = Volia.ServiceClient
local PlayerMiddleware = ServiceClient.Core.Middleware.Player or {}

---@param context table
---@param next fun(error: ServiceError|nil)
function PlayerMiddleware.identity(context, next)
	local identifiers = Volia.PlayerIdentifiers.get(context.source)

	context.playerIdentifiers = identifiers

	if identifiers.fivem ~= nil then
		context.headers['X-FiveM-Identifier'] = identifiers.fivem
	end

	local licenseIdentifier = Volia.PlayerIdentifiers.getLicense(identifiers)

	if licenseIdentifier ~= nil then
		context.headers['X-License-Identifier'] = licenseIdentifier
	end

	if identifiers.discord ~= nil then
		context.headers['X-Discord-Identifier'] = identifiers.discord
	end

	next(nil)
end

ServiceClient.Core.Middleware.Player = PlayerMiddleware
