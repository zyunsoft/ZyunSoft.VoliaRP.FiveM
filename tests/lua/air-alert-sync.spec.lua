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
	runtime.load('shared/core/cooldowns.lua')
	runtime.load('server/core/cooldowns.lua')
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
	runtime.load('shared/player/hud-panel.lua')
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

test('Налаштування: приватні та невідомі поля не повертаються клієнту', function()
	local runtime = createRuntime()
	local settings = runtime.connections[42].settings
	settings.twoFactor = { ciphertext = 'private-value' }
	settings.hudPanelBackgroundEnabled = true
	runtime.emit(runtime.env.Volia.ServiceClient.Server.PlayerConnection.UpdatedEvent, 0, 42, runtime.connections[42])
	local sent
	for _, message in ipairs(runtime.sent) do
		if message.event == runtime.env.Volia.Player.Settings.SnapshotEvent then sent = message.args[1] end
	end
	assert(sent and sent.twoFactor == nil and sent.hudPanelBackgroundEnabled == true)
	runtime.update({settingName='hudPanelBackgroundEnabled', value=true})
	assert(runtime.result.ok and runtime.result.settings.twoFactor == nil)
	runtime.update({settingName='twoFactor', value={ciphertext='replacement'}})
	assert(not runtime.result.ok and settings.twoFactor.ciphertext == 'private-value')
end)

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

test('Налаштування: обрані дії зберігаються існуючим API користувача, без дублікатів', function()
	local runtime, _, _, requests = createRuntime()
	runtime.update({ settingName = 'contextMenuFavorites', value = { 'documents.identity.show', 'documents.identity.show', 'actions.sit' } })
	assert(#requests == 1)
	assert(requests[1].request.path == '/api/fivem/users/user-default/settings/contextMenuFavorites')
	local ids = requests[1].request.body.value
	assert(#ids == 2 and ids[1] == 'documents.identity.show' and ids[2] == 'actions.sit')
	requests[1].callback({ contextMenuFavorites = ids }, nil)
	assert(runtime.result.ok and runtime.connections[42].settings.contextMenuFavorites[1] == 'documents.identity.show')
	runtime.emit(runtime.env.Volia.Player.Settings.RequestEvent, 42)
	assert(runtime.sent[#runtime.sent].args[1].contextMenuFavorites[2] == 'actions.sit', 'A fresh client receives saved favorite IDs through the shared snapshot')
	runtime.update({ settingName = 'contextMenuFavorites', value = { '../invalid' } })
	assert(#requests == 1 and not runtime.result.ok)
	runtime.update({ settingName = 'contextMenuFavorites', value = { unexpected = 'object' } })
	assert(#requests == 1 and not runtime.result.ok)
	runtime.update({ settingName = 'contextMenuFavorites', value = {} })
	assert(#requests == 2 and next(requests[2].request.body.value) == nil)
	requests[2].callback(nil, { message = 'Failure' })
	assert(not runtime.result.ok and #runtime.connections[42].settings.contextMenuFavorites == 2, 'A failed save retains the previously confirmed snapshot')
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

test('Приватний TOTP зберігається лише після підтвердження сервісу і синхронізується між сесіями', function()
	local runtime, _, _, requests = createRuntime()
	local first = runtime.connections[42]
	runtime.players[43] = 'Second'
	runtime.connections[43] = { userId = first.userId, settings = {} }
	local secret = { id = 'id', secret = { ciphertext = 'encrypted' } }
	local saved
	runtime.env.Volia.Player.Settings.saveTwoFactor(42, first, secret, function(value) saved = value end)
	assert(saved == nil and first.settings.twoFactor == nil)
	assert(requests[1].request.awaitOutcome and requests[1].request.body.value == secret)
	requests[1].callback({twoFactor=secret}, nil)
	assert(saved == true and first.settings.twoFactor == secret and runtime.connections[43].settings.twoFactor == secret)
	for _, event in ipairs(runtime.sent) do assert(event.args[1].twoFactor == nil) end
	runtime.env.Volia.Player.Settings.saveTwoFactor(42, first, nil, function(value) saved = value end)
	requests[2].callback(nil, {code='failure'})
	assert(saved == false and first.settings.twoFactor == secret)
end)

test('Налаштування: тимчасовий чат зберігає режим і перевіряє цілий час показу 3–60 секунд', function()
 local runtime, _, _, requests = createRuntime()
 for _,setting in ipairs({
  {name='chatTransientEnabled',value=true},
  {name='chatTransientDurationSeconds',value=3},
  {name='chatTransientDurationSeconds',value=10},
  {name='chatTransientDurationSeconds',value=60},
 }) do
  local before=#requests
  runtime.update({settingName=setting.name,value=setting.value})
  assert(#requests==before+1)
  requests[#requests].callback({[setting.name]=setting.value},nil)
  assert(runtime.result.ok and runtime.connections[42].settings[setting.name]==setting.value)
  assert(runtime.env.Volia.Player.Settings.clientSnapshot(runtime.connections[42].settings)[setting.name]==setting.value)
 end
 local before=#requests
 for _,invalid in ipairs({0,2,61,3.5,'10',true}) do
  runtime.update({settingName='chatTransientDurationSeconds',value=invalid})
  assert(not runtime.result.ok and #requests==before,'Invalid duration never reaches the persistence service')
 end
 runtime.update({settingName='chatTransientEnabled',value='true'})
 assert(not runtime.result.ok and #requests==before)
end)

test('Налаштування: видимість серверних відігровок перевіряється і зберігається в акаунті', function()
 local runtime, _, _, requests=createRuntime()
 runtime.update({settingName='chatServerRoleplayEnabled',value=false})
 assert(#requests==1)
 requests[1].callback({chatServerRoleplayEnabled=false},nil)
 assert(runtime.result.ok and runtime.connections[42].settings.chatServerRoleplayEnabled==false)
 assert(runtime.env.Volia.Player.Settings.clientSnapshot(runtime.connections[42].settings).chatServerRoleplayEnabled==false)
 runtime.update({settingName='chatServerRoleplayEnabled',value='false'})
 assert(not runtime.result.ok and #requests==1)
end)

print(('Успішно: %s перевірок'):format(count))

local runtime=createRuntime()
local airAlert=runtime.env.Volia.World.AirAlert
assert(airAlert.publish(locations()))
local before=#runtime.sent
for _=1,20 do runtime.emit(airAlert.LocationListRequestEvent,42) end
assert(#runtime.sent==before+1,'Location list flood is bounded by shared cooldown')
runtime.advance(1000);runtime.emit(airAlert.LocationListRequestEvent,42)
assert(#runtime.sent==before+2,'Location list becomes available after cooldown')
assert(airAlert.publish({{name='Одеса',alertType='red'}}))
assert(runtime.sent[#runtime.sent].args[1].locations[1]=='Одеса','Changed location set invalidates cached list')
local sent=#runtime.sent;runtime.emit(airAlert.LocationListRequestEvent,99)
assert(#runtime.sent==sent,'Unknown connection cannot request the list')
