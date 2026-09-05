local ServiceClient = Volia.ServiceClient

ServiceClient.Core.Middleware.Chains.server = {
	ServiceClient.Core.Middleware.Common.serviceAuthorization,
}
