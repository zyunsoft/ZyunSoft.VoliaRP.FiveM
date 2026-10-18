local ServiceClient = Volia.ServiceClient
local UserMiddleware = ServiceClient.Core.Middleware.User or {}
local State = Volia.Player.State

---@param context table
---@param next fun(error: ServiceError|nil)
function UserMiddleware.identity(context, next)
	local playerSource = tonumber(context.source)
	if playerSource == nil or playerSource <= 0 then
		return next(ServiceClient.Core.Errors.create(
			'invalid_player_source',
			'Не вдалося визначити гравця для запиту до сервісу.',
			nil,
			nil))
	end

	context.source = playerSource
	local userId = context.userId or State.getUserId(playerSource)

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

ServiceClient.Core.Middleware.User = UserMiddleware
