-- Run from the repository root with:
-- npx --yes --package fengari-node-cli fengari tests/lua/air-alert-sync.spec.lua
local Runtime = dofile('tests/lua/runtime.lua')
local count = 0

local function test(name, callback)
	callback()
	count = count + 1
	print('OK: ' .. name)
end

local function createRuntime()
	local runtime = Runtime.new()
	runtime.connections = {}
	runtime.env.json = { null = {} }
	runtime.players[42] = 'Player'
	runtime.connections[42] = {
		userId = 'user-default',
		settings = { airAlertLocationName = runtime.env.json.null },
	}
	runtime.env.GlobalState = {}
	runtime.env.GlobalState['volia:worldAirAlert'] = { stale = true }
	runtime.load('server/core/service/init.lua')
	runtime.load('server/core/service/config.lua')
	runtime.load('server/core/service/errors.lua')

	local client = runtime.env.Volia.ServiceClient
	local handlers = {}
	local requests = {}
	client.Server.Events.register = function(eventType, handler)
		handlers[eventType] = handler
	end
	client.Server.PlayerConnection = {
		UpdatedEvent = 'volia:player:connection:updated',
		get = function(playerSource)
			return runtime.connections[tonumber(playerSource)]
		end,
	}
	client.Core.Client = {
		execute = function(request, callback)
			requests[#requests + 1] = { request = request, callback = callback }
		end,
	}

	runtime.load('server/core/service/synchronization.lua')
	runtime.load('shared/world/air-alert.lua')
	runtime.load('shared/player/settings.lua')
	runtime.load('server/features/player/user-settings.lua')
 runtime.update=function(request)
  runtime.env.Volia.UI.Requests.handlers['user-setting-update'](42,request,function(result)
   runtime.result=result
  end)
 end
	runtime.load('server/features/synchronization/air-alert.lua')
	assert(runtime.env.GlobalState['volia:worldAirAlert'] == nil)
	return runtime, client, handlers, requests
end

local function locations(firstAlertType)
	return {
		{ name = 'Київ', alertType = firstAlertType or 'none' },
		{ name = 'Львів', alertType = 'yellow' },
	}
end

test('Синхронізація: завантажує початковий стан із сервісу', function()
	local runtime, _, _, requests = createRuntime()
	runtime.advance(1000)
	assert(#requests == 1)
	assert(requests[1].request.scope == 'server')
	assert(requests[1].request.operation == 'server.air-alerts.current')
	assert(requests[1].request.path == '/api/fivem/server/air-alerts/current')
	requests[1].callback(locations(), nil)

	local state = runtime.env.Volia.World.AirAlert.getLocations()
	local keyPrefix = runtime.env.Volia.World.AirAlert.LocationStateKeyPrefix
	assert(#state == 2)
	assert(state[1].name == 'Київ' and state[1].alertType == 'none')
	assert(state[2].name == 'Львів' and state[2].alertType == 'yellow')
	assert(runtime.env.GlobalState[keyPrefix .. 'Київ'] == 'none')
	assert(runtime.env.GlobalState[keyPrefix .. 'Львів'] == 'yellow')
	assert(runtime.sent[1].event == 'volia:air-alert:locations:updated')
	assert(runtime.sent[1].player == 42)
	assert(runtime.sent[1].args[1].locations[1] == 'Київ' and runtime.sent[1].args[1].locations[2] == 'Львів')
	local airAlert = runtime.env.Volia.World.AirAlert
	assert(airAlert.getAlertType('Київ') == 'none')
	assert(airAlert.getAlertType(' Львів ') == 'yellow')
	assert(airAlert.getAlertType('Одеса') == nil)
	state[1].alertType = 'red'
	assert(airAlert.getAlertType('Київ') == 'none')
	assert(runtime.env.GlobalState['volia:worldAirAlert'] == nil)
end)

test(
	'Синхронізація: кожна локація має окремий ключ, зниклі ключі видаляються',
	function()
		local runtime = createRuntime()
		local airAlert = runtime.env.Volia.World.AirAlert
		local keyPrefix = airAlert.LocationStateKeyPrefix
		assert(airAlert.publish(locations()))
		assert(runtime.env.GlobalState[keyPrefix .. 'Львів'] == 'yellow')
		local sentCount = #runtime.sent
		assert(airAlert.publish(locations('red')))
		assert(#runtime.sent == sentCount)
		assert(airAlert.publish({ { name = 'Київ', alertType = 'red' } }))
		assert(runtime.env.GlobalState[keyPrefix .. 'Київ'] == 'red')
		assert(runtime.env.GlobalState[keyPrefix .. 'Львів'] == nil)
		assert(#runtime.sent == sentCount + 1)
	end
)

test('Синхронізація: клієнт отримує готовий список за запитом', function()
	local runtime = createRuntime()
	assert(runtime.env.Volia.World.AirAlert.publish(locations()))
	runtime.emit('volia:air-alert:locations:request', 42)
	local response = runtime.sent[#runtime.sent]
	assert(response.event == 'volia:air-alert:locations:updated')
	assert(response.player == 42)
	assert(response.args[1].locations[1] == 'Київ' and response.args[1].locations[2] == 'Львів')
end)

test(
	'Синхронізація: оновлення контексту підключення надсилає користувацькі налаштування',
	function()
		local runtime = createRuntime()
		local airAlert = runtime.env.Volia.World.AirAlert
		assert(airAlert.publish(locations()))
		local connection = runtime.connections[42]
		connection.settings = { airAlertLocationName = 'Львів' }
		runtime.emit(runtime.env.Volia.ServiceClient.Server.PlayerConnection.UpdatedEvent, 0, 42, connection)
		local response = runtime.sent[#runtime.sent]
		assert(response.event == airAlert.LocationListUpdatedEvent and response.player == 42)
		local settingsMessage = runtime.sent[#runtime.sent - 1]
		assert(
			settingsMessage.event == runtime.env.Volia.Player.Settings.SnapshotEvent
				and settingsMessage.args[1].airAlertLocationName == 'Львів'
		)
	end
)

test(
	'Налаштування: сервер перевіряє та зберігає параметр користувача, після чого оновлює сесію',
	function()
		local runtime, _, _, requests = createRuntime()
		local airAlert = runtime.env.Volia.World.AirAlert
		local userId = '11111111-1111-1111-1111-111111111111'
		local connection = {
			userId = userId,
			settings = { airAlertLocationName = runtime.env.json.null },
		}
		runtime.connections[42] = connection
		runtime.players[42] = 'Player'
		assert(airAlert.publish(locations()))
		runtime.update({
			requestId = 11,
			settingName = 'airAlertLocationName',
			value = 'Львів',
		})
		assert(#requests == 1)
		assert(requests[1].request.scope == 'user')
		assert(requests[1].request.source == 42)
		assert(requests[1].request.userId == userId)
		assert(requests[1].request.operation == 'server.users.settings.update')
		assert(requests[1].request.path == '/api/fivem/users/' .. userId .. '/settings/airAlertLocationName')
		assert(requests[1].request.body.userId == nil)
		assert(requests[1].request.body.value == 'Львів')
		requests[1].callback({ airAlertLocationName = 'Львів' }, nil)
		assert(connection.settings.airAlertLocationName == 'Львів')
		assert(runtime.result.ok == true)
	end
)

test(
	'Налаштування: сервер не надсилає до сервісу невідоме ім’я параметра',
	function()
		local runtime, _, _, requests = createRuntime()
		local airAlert = runtime.env.Volia.World.AirAlert
		runtime.connections[42] = { userId = 'user-1', settings = {} }
		runtime.players[42] = 'Player'
		assert(airAlert.publish(locations()))
		runtime.update({
			requestId = 12,
			settingName = 'arbitrarySetting',
			value = true,
		})
		assert(#requests == 0)
		assert(runtime.result.ok == false)
		assert(runtime.result.error == 'Невідомий параметр налаштування.')
	end
)

test('Налаштування: булеві параметри HUD і чату зберігаються через сервіс користувача', function()
	local runtime, _, _, requests = createRuntime()
	local userId = '11111111-1111-1111-1111-111111111111'
	local connection = { userId = userId, settings = {} }
	runtime.connections[42] = connection
	runtime.players[42] = 'Player'

	runtime.update({ settingName = 'hudPanelBackgroundEnabled', value = false })
	assert(#requests == 1)
	assert(requests[1].request.path == '/api/fivem/users/' .. userId .. '/settings/hudPanelBackgroundEnabled')
	requests[1].callback({ hudPanelBackgroundEnabled = false }, nil)
	assert(runtime.result.ok == true and connection.settings.hudPanelBackgroundEnabled == false)

	runtime.update({ settingName = 'chatAutoCloseAfterSend', value = true })
	assert(#requests == 2)
	assert(requests[2].request.path == '/api/fivem/users/' .. userId .. '/settings/chatAutoCloseAfterSend')
	requests[2].callback({ chatAutoCloseAfterSend = true }, nil)
	assert(runtime.result.ok == true and connection.settings.chatAutoCloseAfterSend == true)

	runtime.update({ settingName = 'chatAutoCloseAfterSend', value = 'true' })
	assert(#requests == 2)
	assert(runtime.result.ok == false)
end)

test('Налаштування: null очищає вибір і зберігається як JSON null', function()
	local runtime, _, _, requests = createRuntime()
	local airAlert = runtime.env.Volia.World.AirAlert
	local connection = {
		userId = 'user-1',
		settings = { airAlertLocationName = 'Львів' },
	}
	runtime.connections[42] = connection
	assert(airAlert.publish(locations()))
	runtime.update({
		requestId = 13,
		settingName = 'airAlertLocationName',
		valueIsNull = true,
	})
	assert(#requests == 1)
	assert(requests[1].request.body.value == runtime.env.json.null)
	requests[1].callback({ airAlertLocationName = runtime.env.json.null }, nil)
	assert(connection.settings.airAlertLocationName == runtime.env.json.null)
	assert(runtime.result.ok == true and runtime.result.settings.airAlertLocationName == runtime.env.json.null)
end)

test(
	'Синхронізація: повторює невдалий початковий запит через п’ять секунд',
	function()
		local runtime, _, _, requests = createRuntime()
		runtime.advance(1000)
		requests[1].callback(nil, { code = 'service_unavailable', message = 'тимчасово недоступний' })
		runtime.advance(4999)
		assert(#requests == 1)
		runtime.advance(1)
		assert(#requests == 2)
		requests[2].callback(locations(), nil)
		assert(runtime.env.Volia.World.AirAlert.getLocations()[1].name == 'Київ')
	end
)

test(
	'Синхронізація: подія оновлює стан і не дає старому запиту його перезаписати',
	function()
		local runtime, _, handlers, requests = createRuntime()
		runtime.advance(1000)
		local eventResult
		local eventLocations = locations('red')
		runtime.call(handlers['air-alerts.status.updated'], { payload = { alerts = eventLocations } }, function(error)
			eventResult = error
		end)
		assert(eventResult == nil)
		assert(runtime.env.Volia.World.AirAlert.getLocations()[1].alertType == 'red')
		assert(runtime.env.GlobalState['air-alerts:Київ'] == 'red')

		requests[1].callback(locations(), nil)
		assert(runtime.env.Volia.World.AirAlert.getLocations()[1].alertType == 'red')
	end
)

test('Синхронізація: зупиняє повторні початкові запити після події', function()
	local runtime, _, handlers, requests = createRuntime()
	runtime.advance(1000)
	requests[1].callback(nil, { code = 'service_unavailable', message = 'тимчасово недоступний' })
	runtime.call(handlers['air-alerts.status.updated'], { payload = { alerts = locations() } }, function(error)
		assert(error == nil)
	end)
	runtime.advance(5000)
	assert(#requests == 1)
end)

test(
	'Синхронізація: відхиляє некоректну подію без зміни попереднього стану',
	function()
		local runtime, _, handlers = createRuntime()
		assert(runtime.env.Volia.World.AirAlert.publish(locations()))
		local previousState = runtime.env.Volia.World.AirAlert.getLocations()
		local eventError
		runtime.call(
			handlers['air-alerts.status.updated'],
			{ payload = { alerts = {
				{ name = 'Київ', alertType = 'purple' },
			} } },
			function(error)
				eventError = error
			end
		)
		assert(eventError ~= nil and eventError.code == 'invalid_air_alert_status')
		local currentLocations = runtime.env.Volia.World.AirAlert.getLocations()
		assert(currentLocations[1].alertType == previousState[1].alertType)
		assert(runtime.env.GlobalState['air-alerts:Київ'] == 'none')
		assert(runtime.env.GlobalState['volia:worldAirAlert'] == nil)
	end
)

print(('Успішно: %s перевірок'):format(count))
