-- Load the production contract loader against JSON data prepared from its real source by run-lua.mjs.
return function(env)
	env = env or _G
	if env.Volia.UI == nil or env.Volia.UI.Contracts == nil then
		local contracts = assert(loadfile(assert(os.getenv('VOLIA_TEST_CONTRACT'), 'Use node tools/tests/run-lua.mjs'), 't', env))()
		local oldJson, oldLoader, oldName = env.json, env.LoadResourceFile, env.GetCurrentResourceName
		env.json = {
			decode = function()
				return contracts
			end,
		}
		env.LoadResourceFile = function()
			return 'fixture'
		end
		env.GetCurrentResourceName = function()
			return 'volia'
		end
		assert(loadfile('txData/server/resources/volia/shared/ui/contracts.lua', 't', env))()
		env.json, env.LoadResourceFile, env.GetCurrentResourceName = oldJson, oldLoader, oldName
	end
	env.Volia.UI.send = env.Volia.UI.send or function(message)
		env.SendNUIMessage(message)
	end
	env.Volia.UI.callback = env.Volia.UI.callback or function(name, handler)
		env.RegisterNUICallback(name, handler)
	end
	env.Volia.UI.serverCallback = env.Volia.UI.serverCallback or function(name)
		env.Volia.UI.callback(name, function(_, callback) callback({ok=true}) end)
	end
	env.Volia.UI.Requests = env.Volia.UI.Requests or {handlers={}}
	env.Volia.UI.Requests.register = env.Volia.UI.Requests.register or function(name, handler)
		env.Volia.UI.Requests.handlers[name] = handler
	end
	return env.Volia.UI
end
