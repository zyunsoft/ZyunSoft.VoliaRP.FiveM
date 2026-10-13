local ServiceClient = Volia.ServiceClient

ServiceClient.Core.Middleware.Chains.character = {
	ServiceClient.Core.Middleware.Common.serviceAuthorization,
	ServiceClient.Core.Middleware.User.identity,
	ServiceClient.Core.Middleware.Common.rateLimit,
	ServiceClient.Core.Middleware.Character.identity,
}
