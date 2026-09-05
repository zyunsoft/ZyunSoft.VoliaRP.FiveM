local ServiceClient = Volia.ServiceClient
local CommonMiddleware = ServiceClient.Core.Middleware.Common or {}

---@param context table
---@param next fun(error: ServiceError|nil)
function CommonMiddleware.serviceAuthorization(context, next)
	local accessToken = ServiceClient.Core.Config.accessToken

	if accessToken == nil or accessToken == '' then
		return next(ServiceClient.Core.Errors.create(
			'configuration_error',
			'Не налаштовано Service__AccessToken.',
			nil,
			nil))
	end

	context.headers['Authorization'] = 'Bearer ' .. accessToken
	next(nil)
end

ServiceClient.Core.Middleware.Common = CommonMiddleware
