local ServiceClient = Volia.ServiceClient

ServiceClient.Core.Middleware.Chains.user = {
	ServiceClient.Core.Middleware.Common.serviceAuthorization,
	ServiceClient.Core.Middleware.User.identity,
	ServiceClient.Core.Middleware.Common.rateLimit,
}
