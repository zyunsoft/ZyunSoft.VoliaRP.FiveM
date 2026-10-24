-- Feature tests use the production resource scope with native boundaries mocked.
return function(env, id, definition)
	local noop = function() end
	env.GetPlayerInvincible = env.GetPlayerInvincible or function()
		return false
	end
	env.SetPlayerInvincible = env.SetPlayerInvincible or noop
	env.PlayerId = env.PlayerId or function()
		return 0
	end
	if not (env.Volia.Player and env.Volia.Player.Protection) then
		assert(loadfile('txData/server/resources/volia/client/core/player/protection.lua', 't', env))()
	end
	assert(loadfile('txData/server/resources/volia/client/core/ui/page-scope.lua', 't', env))()
	local options = {}
	for key, value in pairs(env.Volia.UI.Contracts.screens[id]) do
		options[key] = value
	end
	for key, value in pairs(definition) do
		options[key] = value
	end
	local scope
	local state, close, frame = definition.onState, definition.onClose, definition.onFrame
	definition.onState = function(screen)
		if not scope then
			scope = env.Volia.UI.createScreenScope(id, options, function(value)
				return scope == value
			end)
			scope:activate()
		end
		if state then
			state(screen, scope)
		end
	end
	definition.onFrame = function(screen)
		if scope then
			scope:update()
		end
		if frame then
			frame(screen, scope)
		end
	end
	definition.onClose = function(screen)
		if scope then
			scope:destroy()
			scope = nil
		end
		if close then
			close(screen)
		end
	end
	return definition
end
