-- Запуск із кореня репозиторію: lua tests/lua/volia.spec.lua
local Runtime = dofile('tests/lua/runtime.lua')
local count = 0
local function test(name, callback)
	callback()
	count = count + 1
	print('OK: ' .. name)
end

local function service(runtime)
	runtime.load('server/core/service/init.lua')
	runtime.load('server/core/service/config.lua')
	runtime.load('server/core/service/errors.lua')
	return runtime.env.Volia.ServiceClient
end

test('HTTP: таймаут завершує запит один раз, запізніла відповідь ігнорується', function()
	local r = Runtime.new()
	local client = service(r)
	client.Core.Config.baseAddress = 'https://example.test'
	client.Core.Config.requestTimeoutMilliseconds = 100
	client.Core.Middleware = { run = function(_, done) done(nil) end }
	client.Core.Response = { parse = function() return {}, nil end }
	local response, calls, lastError
	calls = 0
	r.env.PerformHttpRequest = function(_, callback) response = callback end
	r.load('server/core/service/client.lua')
	client.Core.Client.execute({ scope = 'server', operation = 'test', path = '/', method = 'GET' }, function(_, error)
		calls, lastError = calls + 1, error
	end)
	r.advance(100)
	assert(calls == 1 and lastError.code == 'request_timeout')
	response(200, '{}')
	assert(calls == 1)
end)

test('HTTP: успішна відповідь скасовує таймаут', function()
	local r = Runtime.new()
	local client = service(r)
	client.Core.Config.baseAddress = 'https://example.test'
	client.Core.Config.requestTimeoutMilliseconds = 100
	client.Core.Middleware = { run = function(_, done) done(nil) end }
	client.Core.Response = { parse = function() return {}, nil end }
	r.env.PerformHttpRequest = function(_, callback) callback(200, '{}') end
	r.load('server/core/service/client.lua')
	local calls = 0
	client.Core.Client.execute({ path = '/', method = 'GET' }, function(_, error)
		assert(error == nil)
		calls = calls + 1
	end)
	r.advance(1000)
	assert(calls == 1 and next(r.timers) == nil)
end)

local function connectionRuntime()
	local r = Runtime.new()
	local client = service(r)
	local responses, bound = {}, {}
	client.Core.Client = {
		execute = function(_, callback) responses[#responses + 1] = callback end,
		getErrorMessage = function(_, fallback) return fallback end,
	}
	r.env.Volia.Player.Identifiers = {
		read = function() return { license = 'license:test', ip = '127.0.0.1' } end,
		getLicense = function(ids) return ids.license end,
		getIp = function(ids) return ids.ip end,
	}
	r.env.Volia.Player.State = { setUserId = function(id, user) bound[id] = user return true end }
	r.load('server/features/connecting.lua')
	local function connect(id)
		local result = { done = 0 }
		r.emit('playerConnecting', id, 'test', nil, {
			defer = function() end,
			done = function(error) result.done = result.done + 1 result.error = error end,
		})
		r.advance(1)
		return result
	end
	return r, client.Server.PlayerConnection, responses, bound, connect
end

test('Підключення: контекст переноситься з tempID на фінальний ID і очищається', function()
	local r, connection, responses, bound, connect = connectionRuntime()
	local pending = connect(100)
	responses[1]({ userId = 25, characters = {} })
	assert(pending.done == 1 and bound[100] == nil)
	r.players[7] = 'test'
	assert(connection.bind(7, '100'))
	assert(bound[7] == 25 and connection.get(7).userId == 25)
	assert(connection.get(100) == nil and not connection.bind(7, '100'))
	r.emit('playerDropped', 7)
	assert(connection.get(7) == nil)
end)

test('Підключення: відповідь старого підключення не перезаписує нове', function()
	local r, connection, responses, _, connect = connectionRuntime()
	local first = connect(100)
	r.emit('playerDropped', 100)
	local second = connect(100)
	responses[1]({ userId = 1, characters = {} })
	assert(first.done == 0 and second.done == 0)
	responses[2]({ userId = 2, characters = {} })
	r.players[8] = 'test'
	assert(connection.bind(8, 100) and connection.get(8).userId == 2)
end)

test('Підключення: інша ліцензія не може забрати підготовлений контекст', function()
	local r, connection, responses, _, connect = connectionRuntime()
	connect(100)
	responses[1]({ userId = 25, characters = {} })
	r.players[7] = 'other'
	r.env.Volia.Player.Identifiers.read = function() return { license = 'other' } end
	assert(not connection.bind(7, 100))
end)

local function sessionRuntime(transition)
	local r = Runtime.new()
	local client = service(r)
	r.players[7] = 'test'
	r.env.Volia.Player.Phase = { INITIAL = 'initial' }
	r.env.Volia.Player.PhaseManager = { transition = transition }
	client.Server.PlayerConnection = { bind = function() return true end }
	r.drops = 0
	r.env.DropPlayer = function() r.drops = r.drops + 1 end
	r.load('server/workflows/player/session.lua')
	return r
end

test('Сесія: тимчасова помилка повторюється до успіху', function()
	local calls = 0
	local r = sessionRuntime(function()
		calls = calls + 1
		return calls >= 3
	end)
	r.emit('playerJoining', 7, '100')
	r.advance(12000)
	assert(calls == 3 and r.drops == 0)
end)

test('Сесія: постійна помилка завершується контрольованим відключенням', function()
	local calls = 0
	local r = sessionRuntime(function() calls = calls + 1 return false end)
	r.emit('playerJoining', 7, '100')
	r.advance(12000)
	assert(calls == 10 and r.drops == 1)
end)

test('Сесія: після виходу старі спроби скасовуються; рестарт зберігає INITIAL', function()
	local calls = 0
	local r = sessionRuntime(function(_, phase)
		assert(phase == 'initial')
		calls = calls + 1
		return false
	end)
	r.emit('playerJoining', 7, '100')
	r.advance(0)
	r.emit('playerDropped', 7)
	r.advance(12000)
	assert(calls == 1 and r.drops == 0)
	r.emit('onServerResourceStart', 0, 'volia')
	r.advance(0)
	assert(calls == 2)
end)

local function snapshot(revision, bucket, channels, epoch)
	return { revision = revision, bucket = bucket or 1000, epoch = epoch or 'epoch-1', channels = channels or { time = {}, weather = {} } }
end

local function environmentRuntime()
	local r = Runtime.new()
	r.load('client/core/environment.lua')
	local environment = r.env.Volia.DimensionEnvironment
	environment.on('time', function(payload) return payload ~= nil end)
	environment.on('weather', function(payload) return payload ~= nil end)
	return r, environment
end

test('Оточення: застарілі snapshot і попередня епоха відкидаються', function()
	local _, environment = environmentRuntime()
	assert(environment.applySnapshot(snapshot(2)))
	assert(not environment.applySnapshot(snapshot(1, 2000)))
	assert(environment.isReady(snapshot(2), { 'time', 'weather' }))
	assert(environment.applySnapshot(snapshot(1, 2000, nil, 'epoch-2')))
	assert(not environment.applySnapshot(snapshot(20)))
end)

test('Оточення: відсутній канал або помилка застосування блокують готовність', function()
	local _, environment = environmentRuntime()
	assert(not environment.applySnapshot(snapshot(1, 1000, { weather = {} })))
	assert(not environment.isReady(snapshot(1), { 'time', 'weather' }))
	environment.on('weather', function() error('native failed') end)
	assert(not environment.applySnapshot(snapshot(2)))
	assert(not environment.isReady(snapshot(2), { 'time', 'weather' }))
end)

test('Оточення: частковий snapshot іншого bucket запитує повну синхронізацію', function()
	local r, environment = environmentRuntime()
	assert(environment.applySnapshot(snapshot(1)))
	r.emit('volia:environment:channel-sync', 65535,
		{ epoch = 'epoch-1', bucket = 2000, revision = 2, channel = 'time', payload = {} })
	assert(not environment.isReady(snapshot(2, 2000), { 'time', 'weather' }))
	assert(#r.sent == 1 and r.sent[1].event == 'volia:environment:request')
end)

test('Погода: стартові запити повторюються після помилки та порожньої відповіді', function()
	local r = Runtime.new()
	local client = service(r)
	client.Server.Events.register = function() end
	local calls = {}
	client.Core.Client = { execute = function(operation, callback)
		local key = operation.operation
		calls[key] = (calls[key] or 0) + 1
		if calls[key] == 1 then callback(nil, { code = 'transport_error', message = 'offline' })
		elseif calls[key] == 2 then callback(nil, nil)
		elseif key == 'server.weather.current' then callback({ weatherType = 'RAIN' })
		else callback({ days = {} }) end
	end }
	local weatherProvider
	r.env.Volia.DimensionEnvironment = {
		registerChannel = function(_, provider) weatherProvider = provider end,
		syncChannelAll = function() end,
	}
	r.load('server/features/world-weather.lua')
	r.emit('onServerResourceStart', 0, 'volia')
	r.advance(20000)
	assert(calls['server.weather.current'] == 3 and calls['server.weather.forecast'] == 3)
	assert(weatherProvider().weatherType == 'RAIN')
	assert(r.env.Volia.WorldWeather.getForecast() ~= nil)
end)

test('Shared dimension: час і погода налаштовані разом', function()
	local r = Runtime.new()
	local channels = {}
	r.env.Volia.Dimensions = {
		getOrCreate = function() return { bucket = 1000 } end,
		registerType = function() end,
	}
	r.env.Volia.DimensionEnvironment = { configure = function(_, channel, options) channels[channel] = options end }
	r.env.SetRoutingBucketPopulationEnabled = function() end
	r.env.SetRoutingBucketEntityLockdownMode = function() end
	r.load('server/features/dimensions/shared.lua')
	r.env.Volia.SharedDimensions.create('test')
	assert(channels.time.mode == 'kyiv' and channels.weather.mode == 'live')
end)

local function initialRuntime()
	local r, environment = environmentRuntime()
	local state = { phase = 'initial', ticket = 'ticket-1' }
	r.env.Volia.Player.StateKey = { PHASE = 'phase', INITIAL_TRANSITION = 'ticket' }
	r.env.Volia.Player.Phase = { INITIAL = 'initial' }
	r.env.Volia.Player.LocalState = { get = function(key) return state[key] end }
	r.env.NetworkIsPlayerActive = function() return true end
	r.env.PlayerId = function() return 1 end
	r.modelCalls, r.spawnCalls = 0, 0
	r.env.Volia.Player.Spawn = {
		applyInitialModel = function() r.modelCalls = r.modelCalls + 1 return r.modelCalls > 1 end,
		reportInitialState = function() end,
		startAirport = function(current)
			assert(current() and environment.isReady(snapshot(1), { 'time', 'weather' }))
			r.spawnCalls = r.spawnCalls + 1
			return true
		end,
	}
	r.load('client/features/player/phase/initial.lua')
	return r, state
end

test('Спавн: модель повторюється, підтвердження після 15 секунд не втрачається', function()
	local r = initialRuntime()
	r.advance(20000)
	assert(r.modelCalls == 2 and #r.sent > 15 and r.spawnCalls == 0)
	r.emit('volia:player:initial:confirmed', 65535, 'ticket-1', snapshot(1, 1000, { weather = {} }))
	r.advance(1000)
	assert(r.spawnCalls == 0)
	r.emit('volia:player:initial:confirmed', 65535, 'ticket-1', snapshot(2))
	r.advance(1000)
	assert(r.spawnCalls == 1)
	r.advance(5000)
	assert(r.spawnCalls == 1)
end)

test('Спавн: підтвердження скасованого переходу ігнорується', function()
	local r, state = initialRuntime()
	r.advance(3000)
	state.ticket = 'ticket-2'
	r.emit('volia:player:initial:confirmed', 65535, 'ticket-1', snapshot(1))
	r.advance(1000)
	assert(r.spawnCalls == 0)
	state.phase = 'playing'
	local requests = #r.sent
	r.advance(5000)
	assert(#r.sent == requests and r.spawnCalls == 0)
end)

local function spawnRuntime()
	local r = Runtime.new()
	r.env.vector4 = function(x, y, z, w) return { x = x, y = y, z = z, w = w } end
	r.env.GetHashKey = function() return 1 end
	r.env.PlayerId = function() return 7 end
	r.env.PlayerPedId = function() return 70 end
	r.env.GetEntityModel = function() return 2 end
	r.env.IsModelInCdimage = function() return true end
	r.env.IsModelValid = function() return true end
	r.env.RequestModel = function() end
	r.env.SetModelAsNoLongerNeeded = function() end
	r.env.HasModelLoaded = function() return false end
	r.modelChanges, r.closed = 0, 0
	r.env.SetPlayerModel = function() r.modelChanges = r.modelChanges + 1 end
	r.env.ShutdownLoadingScreenNui = function() r.closed = r.closed + 1 end
	for _, name in ipairs({ 'SetEntityHealth', 'SetPedArmour', 'ClearPedBloodDamage', 'ResetPedVisibleDamage',
		'ClearPedLastWeaponDamage', 'ClearPlayerWantedLevel', 'SetPlayerWantedLevel', 'SetPlayerWantedLevelNow' }) do
		r.env[name] = function() end
	end
	r.env.GetEntityMaxHealth = function() return 200 end
	r.callbacks = {}
	r.env.exports = { spawnmanager = { spawnPlayer = function(_, _, callback)
		r.callbacks[#r.callbacks + 1] = callback
	end } }
	r.load('client/features/player/spawn.lua')
	return r, r.env.Volia.Player.Spawn
end

test('Модель: скасування під час завантаження не змінює ped', function()
	local r, spawn = spawnRuntime()
	local current, result = true, nil
	r.call(function() result = spawn.applyInitialModel(function() return current end) end)
	r.advance(10)
	current = false
	r.env.HasModelLoaded = function() return true end
	r.advance(10)
	assert(result == false and r.modelChanges == 0)
end)

test('Spawnmanager: таймаут і запізнілий callback не закривають лоадскрін', function()
	local r, spawn = spawnRuntime()
	local result
	r.call(function() result = spawn.startAirport(function() return true end) end)
	r.advance(10000)
	assert(result == false)
	r.callbacks[1]()
	assert(r.closed == 0)
	r.call(function() result = spawn.startAirport(function() return true end) end)
	r.callbacks[2]()
	r.advance(100)
	assert(result == true and r.closed == 1)
end)

test('Spawnmanager: скасована спроба не завершується чужою подією playerSpawned', function()
	local r, spawn = spawnRuntime()
	local current, result = true, nil
	r.call(function() result = spawn.startAirport(function() return current end) end)
	r.emit('playerSpawned', 0)
	assert(r.closed == 0)
	current = false
	r.callbacks[1]()
	r.advance(100)
	assert(result == false and r.closed == 0)
end)

test('Сервер: підтвердження містить snapshot тільки після перевірки bucket і ped', function()
	local r = Runtime.new()
	local state = { phase = 'initial', ticket = 'ticket-1', target = 1000 }
	r.env.Volia.Player.Phase = { INITIAL = 'initial' }
	r.env.Volia.Player.StateKey = { PHASE = 'phase', INITIAL_TRANSITION = 'ticket' }
	r.env.Volia.Player.State = { get = function(_, key) return state[key] end }
	r.env.Volia.Player.PhaseManager = { registerEnterHandler = function() end }
	r.env.Volia.Dimensions = {
		BaseBucket = 0,
		StateKey = { TARGET = 'target', MANAGED = 'managed', BUCKET = 'bucket', TYPE = 'type', KEY = 'key' },
		getPlayer = function() return { type = 'personal', bucket = 1000 } end,
	}
	r.env.Volia.DimensionEnvironment = { createSnapshot = function(bucket) return snapshot(1, bucket) end }
	r.env.GetPlayerPed = function() return 70 end
	r.env.DoesEntityExist = function() return true end
	r.env.GetEntityRoutingBucket = function() return 0 end
	r.load('server/features/player/phase/initial.lua')
	r.emit('volia:player:initial:confirm', 7, 'ticket-1')
	assert(#r.sent == 0)
	r.env.GetEntityRoutingBucket = function() return 1000 end
	r.emit('volia:player:initial:confirm', 7, 'ticket-1')
	assert(#r.sent == 1 and r.sent[1].args[2].bucket == 1000)
end)

print(('Успішно: %s перевірок'):format(count))
