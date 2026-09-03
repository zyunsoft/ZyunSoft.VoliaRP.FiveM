local ServiceClient = Volia.ServiceClient

ServiceClient.Core.Middleware.Chains.player = {
	ServiceClient.Core.Middleware.Common.serviceAuthorization,
	ServiceClient.Core.Middleware.Player.rateLimit,
	ServiceClient.Core.Middleware.Player.identity,
}
