-- Мінімальний планувальник FiveM для перевірок без запущеної гри.
local Runtime = {}

function Runtime.new()
	local runtime = { now = 0, timers = {}, handlers = {}, logs = {}, sent = {}, players = {} }
	local env = setmetatable({}, { __index = _G })
	runtime.env = env
	local nextId = 0
	local function schedule(thread, delay)
		nextId = nextId + 1
		runtime.timers[nextId] = { thread = thread, at = runtime.now + delay }
		return nextId
	end
	local function resume(thread, ...)
		local success, delay = coroutine.resume(thread, ...)
		assert(success, debug.traceback(thread, tostring(delay)))
		if coroutine.status(thread) ~= 'dead' then
			if type(delay)=='table' and delay.waitingPromise then
				delay.waitingPromise.waiters[#delay.waitingPromise.waiters+1]=thread
				return
			end
			schedule(thread, math.max(delay or 0, 1))
		end
	end
	function runtime.call(callback, ...)
		resume(coroutine.create(callback), ...)
	end
	function runtime.advance(milliseconds)
		local target = runtime.now + milliseconds
		while true do
			local id, earliest
			for key, timer in pairs(runtime.timers) do
				if timer.at <= target and (earliest == nil or timer.at < earliest.at) then
					id, earliest = key, timer
				end
			end
			if earliest == nil then
				break
			end
			runtime.now = earliest.at
			runtime.timers[id] = nil
			resume(earliest.thread)
		end
		runtime.now = target
	end
	function runtime.load(path)
		if not env.Volia.Clock then assert(loadfile('txData/server/resources/volia/shared/core/clock.lua','t',env))() end
		dofile('tools/tests/ui-contracts.lua')(env)
		assert(loadfile('txData/server/resources/volia/' .. path, 't', env))()
	end
	function runtime.emit(event, source, ...)
		local previous = env.source
		env.source = source
		for _, handler in ipairs(runtime.handlers[event] or {}) do
			runtime.call(handler, ...)
		end
		env.source = previous
	end
	function env.AddEventHandler(event, callback)
		local handlers = runtime.handlers[event] or {}
		runtime.handlers[event] = handlers
		handlers[#handlers + 1] = callback
	end
	function env.RegisterNetEvent(event, callback)
		if callback then
			env.AddEventHandler(event, callback)
		end
	end
	env.CreateThread = function(callback)
		return schedule(coroutine.create(callback), 0)
	end
	env.SetTimeout = function(delay, callback)
		return schedule(coroutine.create(callback), delay)
	end
	env.ClearTimeout = function(id)
		runtime.timers[id] = nil
	end
	env.Wait = coroutine.yield
	-- Model FiveM promises by suspending until resolution, without a polling timer.
	env.promise={new=function()
		local value={state=0,waiters={}}
		function value:resolve(result)
			if self.state~=0 then return end
			self.state=1;self.value=result
			for _,thread in ipairs(self.waiters) do schedule(thread,0) end
			self.waiters={}
		end
		return value
	end}
	env.Citizen={Await=function(value)
		if value.state==0 then coroutine.yield({waitingPromise=value}) end
		return value.value
	end}
	env.GetGameTimer = function()
		return runtime.now
	end
	env.GetCurrentResourceName = function()
		return 'volia'
	end
	env.GetPlayerName = function(id)
		return runtime.players[tonumber(id)]
	end
	env.GetPlayers = function()
		local players = {}
		for id in pairs(runtime.players) do
			players[#players + 1] = tostring(id)
		end
		return players
	end
	env.print = function(message)
		runtime.logs[#runtime.logs + 1] = message
	end
	env.GetConvar = function(_, fallback)
		return fallback
	end
	env.GetConvarBool = function(_, fallback)
		return fallback
	end
	env.TriggerServerEvent = function(event, ...)
		runtime.sent[#runtime.sent + 1] = { event = event, args = { ... } }
	end
	env.TriggerClientEvent = function(event, player, ...)
		runtime.sent[#runtime.sent + 1] = { event = event, player = player, args = { ... } }
	end
	runtime.callbacks = {}
	env.RegisterNUICallback = function(name, callback)
		runtime.callbacks[name] = callback
	end
	env.SendNUIMessage = function(message)
		runtime.sent[#runtime.sent + 1] = message
	end
	env.TriggerEvent = function(name, ...)
		runtime.emit(name, env.source, ...)
	end
	env.Volia = { Player = {}, Logger = { debug = function() end, info = env.print, warn = env.print, warning = env.print, error = env.print } }
	return runtime
end

return Runtime
