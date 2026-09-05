local ServiceClient = Volia.ServiceClient
local PlayerMiddleware = ServiceClient.Core.Middleware.Player or {}
local State = Volia.Player.State

---@param context table
---@param next fun(error: ServiceError|nil)
function PlayerMiddleware.identity(context, next)
	local userId = State.getUserId(context.source)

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
