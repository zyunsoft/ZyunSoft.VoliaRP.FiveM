local ServiceClient = Volia.ServiceClient
local PlayerMiddleware = ServiceClient.Core.Middleware.Player or {}
local State = ServiceClient.Server.State

---@param context table
---@param next fun(error: ServiceError|nil)
function PlayerMiddleware.identity(context, next)
	local userId = State.getPlayerUserId(context.source)

	if userId == nil then
		return next(ServiceClient.Core.Errors.create(
			'user_not_bound',
			'Користувача ще не підготовлено до роботи.',
			nil,
			nil))
	end

	context.userId = userId
	context.headers['X-User-Id'] = userId
	next(nil)
end

ServiceClient.Core.Middleware.Player = PlayerMiddleware
