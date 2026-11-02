local Runtime = dofile('tests/lua/runtime.lua')
local r = Runtime.new()
r.env.GlobalState = {}
r.load('server/core/service/init.lua')
r.load('server/core/service/errors.lua')
r.load('shared/world/weather.lua')
local client = r.env.Volia.ServiceClient
local handlers, calls, replies = {}, {}, {}
client.Server.Events.register = function(name, handler)
	handlers[name] = handler
	return function()if handlers[name]==handler then handlers[name]=nil end end
end
client.Core.Client = {
	execute = function(operation, callback)
		local key = operation.operation
		calls[key] = (calls[key] or 0) + 1
		replies[key] = callback
		if calls[key] == 1 then
			callback(nil, { message = 'offline' })
		end
	end,
}
r.load('server/core/service/synchronization.lua')
r.load('server/features/synchronization/weather.lua')
r.load('server/features/synchronization/forecast.lua')
r.advance(1000)
assert(calls['server.weather.current'] == 1 and calls['server.weather.forecast'] == 1)
r.advance(5000)
assert(calls['server.weather.current'] == 2 and calls['server.weather.forecast'] == 2)
local current = {
	weatherType = 'CLEAR',
	rainLevel = 0,
	snowLevel = 0,
	cloudsAlpha = 0,
	windStrength = 0,
	windSpeedMetersPerSecond = 0,
	windDirectionRadians = 0,
	deepOceanScaler = 1,
	forcePedFootstepsTracks = false,
	forceVehicleTrails = false,
	temperatureCelsius = 10,
	feelsLikeCelsius = 9,
}
local weather = r.env.Volia.World.Weather
local dispatched = false
handlers[weather.CurrentUpdatedEventType]({ payload = { current = current } }, function(error)
	assert(error == nil)
	dispatched = true
end)
assert(dispatched and r.env.GlobalState[weather.StateKey] == current)
replies['server.weather.current']({ weatherType = 'RAIN' }, nil)
assert(r.env.GlobalState[weather.StateKey] == current, 'An old startup reply must not replace an event')
replies['server.weather.forecast'](nil, nil)
r.advance(5000)
assert(calls['server.weather.forecast'] == 2, 'Повторні помилки збільшують паузу')
r.advance(5000)
assert(calls['server.weather.current'] == 2 and calls['server.weather.forecast'] == 3)
local forecast =
	{ days = { { date = '2026-10-22', weatherType = 'CLEAR', minimumTemperatureCelsius = 5, maximumTemperatureCelsius = 10 } } }
replies['server.weather.forecast'](forecast, nil)
assert(r.env.GlobalState[weather.ForecastStateKey] == forecast)
r.emit('onResourceStop', 0, 'volia')
r.advance(10000)
assert(calls['server.weather.forecast'] == 3)
assert(next(handlers)==nil and next(r.timers)==nil,'Shutdown releases event registrations and scheduled retries')
local applied=0
local dispose=client.Core.Synchronization.register({eventType='temporary',payloadField='data',description='temporary',errorCode='invalid',operation='temporary',path='/temporary',apply=function()applied=applied+1;return true end})
r.advance(1000)
dispose();replies.temporary({},nil)
assert(applied==0 and handlers.temporary==nil,'A disposed synchronizer ignores an in-flight HTTP result')
local stop=client.Core.Synchronization.register({eventType='early-stop',apply=function()error('not called')end})
stop();r.advance(1000)
assert(next(r.timers)==nil and calls['early-stop']==nil,'Disposal before startup cancels the scheduled request')
print('PASS: current/forecast startup retries, validation, newer event precedence and synchronizer shutdown')
