local ServiceClient = Volia.ServiceClient
local CharacterMiddleware = ServiceClient.Core.Middleware.Character or {}
local State = Volia.Player.State

---@param context table
---@param next fun(error: ServiceError|nil)
function CharacterMiddleware.identity(context, next)
	local characterId = State.getSelectedCharacterId(context.source)

	if characterId == nil or characterId == '' then
		return next(ServiceClient.Core.Errors.create(
			'character_not_selected',
			'Для запиту потрібно вибрати персонажа.',
			nil,
			nil))
	end

	context.characterId = characterId
	context.headers['X-Character-Id'] = characterId
	next(nil)
end

ServiceClient.Core.Middleware.Character = CharacterMiddleware
