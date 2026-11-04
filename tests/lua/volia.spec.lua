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

test(
	'HTTP: таймаут завершує запит один раз, запізніла відповідь ігнорується',
	function()
		local r = Runtime.new()
		local client = service(r)
		client.Core.Config.baseAddress = 'https://example.test'
		client.Core.Config.requestTimeoutMilliseconds = 100
		client.Core.Middleware = {
			run = function(_, done)
				done(nil)
			end,
		}
		client.Core.Response = {
			parse = function()
				return {}, nil
			end,
		}
		local response, calls, lastError
		calls = 0
		r.env.PerformHttpRequest = function(_, callback)
			response = callback
		end
		r.load('server/core/service/client.lua')
		client.Core.Client.execute({ scope = 'server', operation = 'test', path = '/', method = 'GET' }, function(_, error)
			calls, lastError = calls + 1, error
		end)
		r.advance(100)
		assert(calls == 1 and lastError.code == 'request_timeout')
		response(200, '{}')
		assert(calls == 1)
	end
)

test('HTTP: успішна відповідь скасовує таймаут', function()
	local r = Runtime.new()
	local client = service(r)
	client.Core.Config.baseAddress = 'https://example.test'
	client.Core.Config.requestTimeoutMilliseconds = 100
	client.Core.Middleware = {
		run = function(_, done)
			done(nil)
		end,
	}
	client.Core.Response = {
		parse = function()
			return {}, nil
		end,
	}
	r.env.PerformHttpRequest = function(_, callback)
		callback(200, '{}')
	end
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
		execute = function(_, callback)
			responses[#responses + 1] = callback
		end,
		getErrorMessage = function(_, fallback)
			return fallback
		end,
	}
	r.env.GetPlayerIdentifiers = function()
		return { 'license:test', 'fivem:123', 'discord:456' }
	end
	r.env.Volia.Player.State = {
		getUserId = function(id) return bound[id] end,
		setUserId = function(id, user)
			bound[id] = user
			return true
		end,
	}
	r.load('server/core/player/ownership.lua')
	r.load('server/features/player/connection.lua')
	local function connect(id)
		local result = { done = 0 }
		r.emit('playerConnecting', id, 'test', nil, {
			defer = function() end,
			done = function(error)
				result.done = result.done + 1
				result.error = error
			end,
		})
		r.advance(1)
		return result
	end
	return r, client.Server.PlayerConnection, responses, bound, connect
end
local function response(id)
	return { userId = id, settings = {}, characters = {} }
end

test('Підключення: production блокує дубль до HTTP, помилка та таймаут звільняють резервування',function()
	local r,connection,responses,_,connect=connectionRuntime()
	local first=connect(100)
	local duplicate=connect(101)
	assert(#responses==1 and duplicate.done==1 and duplicate.error~=nil)
	responses[1](response('account'))
	r.players[7]='player';assert(connection.bind(7,100))
	assert(connect(102).error~=nil and #responses==1,'A bound session still holds its account reservation')
	r.emit('playerDropped',7)
	local failed=connect(103)
	responses[2](nil,{code='unavailable',message='unavailable'})
	assert(failed.done==1 and failed.error~=nil)
	local expired=connect(104)
	assert(#responses==3)
	r.advance(300001)
	assert(expired.done==1 and expired.error~=nil,'A pending login expires explicitly')
	local fresh=connect(105)
	responses[3](response('stale'))
	assert(fresh.done==0 and expired.done==1,'Late callbacks cannot complete an expired reservation')
	responses[4](response('account'))
	assert(fresh.done==1 and fresh.error==nil and first.done==1)
end)

test('Підключення: sv_devMode дозволяє дві сесії одного облікового запису',function()
	local r,connection,responses,_,connect=connectionRuntime()
	r.env.GetConvar=function()return 'true'end
	local first,second=connect(100),connect(101)
	responses[1](response('account'));responses[2](response('account'))
	r.players[7]='first';r.players[8]='second'
	assert(first.done==1 and second.done==1 and not first.error and not second.error)
	assert(connection.bind(7,100) and connection.bind(8,101))
	connection.get(7).characters={{id='character',status=2,appearanceBeardCode='old'}}
	connection.get(8).characters={{id='character',status=2,appearanceBeardCode='old'}}
	connection.updateCharacter('account',{id='character',status=1,hasClothing=true},{'appearanceBeardCode'})
	assert(connection.get(7).characters[1].status==1 and connection.get(8).characters[1].status==1,'Character updates reach every live session of this account')
	assert(connection.get(8).characters[1].appearanceBeardCode==nil,'Removed appearance fields are cleared in every snapshot')
	r.emit('playerDropped',7)
	connection.updateCharacter('account',{id='character',status=2})
	assert(connection.get(7)==nil and connection.get(8).characters[1].status==2,'Disconnect removes only its own indexed snapshot')
end)

test(
	'Підключення: tempID прив’язується до фінального ID, контекст очищується після виходу',
	function()
		local r, connection, responses, bound, connect = connectionRuntime()
		local pending = connect(100)
		responses[1](response('user-25'))
		assert(pending.done == 1 and bound[100] == nil)
		r.players[7] = 'test'
		assert(connection.bind(7, '100'))
		assert(bound[7] == 'user-25' and connection.get(7).userId == 'user-25')
		assert(connection.get(100) == nil and not connection.bind(7, '100'))
		r.emit('playerDropped', 7)
		assert(connection.get(7) == nil)
	end
)

test(
	'Підключення: відповідь попереднього підключення не перезаписує нове',
	function()
		local r, connection, responses, _, connect = connectionRuntime()
		local first = connect(100)
		r.emit('playerDropped', 100)
		local second = connect(100)
		responses[1](response('old'))
		assert(first.done == 0 and second.done == 0)
		responses[2](response('new'))
		r.players[8] = 'test'
		assert(connection.bind(8, 100) and connection.get(8).userId == 'new')
	end
)

test('Підключення: інша ліцензія не отримує підготовлений контекст', function()
	local r, connection, responses, _, connect = connectionRuntime()
	connect(100)
	responses[1](response('user'))
	r.players[7] = 'other'
	r.env.GetPlayerIdentifiers = function()
		return { 'license:other', 'fivem:123', 'discord:456' }
	end
	assert(not connection.bind(7, 100))
end)

test('Підключення: застаріле оновлення контексту відкидається', function()
	local r, connection, responses, _, connect = connectionRuntime()
	connect(100)
	responses[1](response('initial'))
	r.players[7] = 'test'
	assert(connection.bind(7, 100))
	connection.refresh(7)
	connection.refresh(7)
	responses[3](response('new'))
	responses[2](response('old'))
	assert(connection.get(7).userId == 'new')
end)

test(
	'Сесія: після прив’язки відкриває вибір, помилка прив’язки завершує підключення',
	function()
		local r = Runtime.new()
		service(r)
		local calls, drops = {}, 0
		r.env.Volia.Player.CharacterStatePersistence = {restoreConnection=function() calls[#calls + 1] = 'positions' end}
		r.env.DropPlayer = function()
			drops = drops + 1
		end
		r.env.Volia.ServiceClient.Server.PlayerConnection = {
			bind = function(id)
				calls[#calls + 1] = 'bind'
				return id == 7
			end,
			get = function()
				return {}
			end,
		}
		r.env.Volia.Player.CharacterSelection = {
			open = function()
				calls[#calls + 1] = 'selection'
				return true
			end,
		}
		r.load('server/features/player/session.lua')
		r.emit('playerJoining', 7, '100')
		assert(calls[1] == 'bind' and calls[2] == 'positions' and calls[3] == 'selection' and drops == 0)
		r.emit('playerJoining', 8, '200')
		assert(drops == 1)
	end
)

test(
	'Сесія: рестарт проходить reset, refresh, відновлення вибору в правильному порядку',
	function()
		local r = Runtime.new()
		service(r)
		r.players[7] = 'test'
		local steps = {}
		r.env.Volia.Player.CharacterStatePersistence = {
			restoreConnection = function()
				steps[#steps + 1] = 'positions'
			end,
		}
		r.env.Volia.ServiceClient.Server.PlayerConnection = {
			get = function()
				return {}
			end,
			refresh = function(id, done)
				steps[#steps + 1] = 'refresh'
				done(true)
			end,
		}
		r.env.Volia.Player.CharacterSelection = {
			reset = function()
				steps[#steps + 1] = 'reset'
				return true
			end,
			refresh = function()
				steps[#steps + 1] = 'selection'
				return true
			end,
		}
		r.load('server/features/player/session.lua')
		r.emit('onResourceStart', 0, 'volia')
		assert(table.concat(steps, ',') == 'reset,refresh,positions,selection')
	end
)

test('UI: сервер відхиляє невідомі екрани й реплікує лише ID', function()
	local r = Runtime.new()
	local bag = {
		set = function(self, key, value)
			self[key] = value
		end,
	}
	r.env.Player = function()
		return { state = bag }
	end
	r.load('server/core/player/state.lua')
	r.env.GetPlayerRoutingBucket = function()
		return 7
	end
	r.env.Volia.Player.Dimension = {
		isPrivate = function()
			return true
		end,
		enterPrivate = function()
			return 7
		end,
	}
	r.load('server/core/ui/screens.lua')
	local screens = r.env.Volia.UI.Screens
	local notifications = 0
	screens.onChange(function() error('Тестова помилка споживача') end)
	screens.onChange(function(playerSource, screen)
		assert(playerSource == 7 and screens.get(playerSource) == screen, 'Підписник має бачити зафіксований екран')
		notifications = notifications + 1
	end)
	assert(not screens.set(7, 'unknown', {}))
	assert(notifications == 0)
	assert(screens.set(7, 'character-selection', { characters = {}, privateData = 'owner' }))
	assert(notifications == 1, 'Зміна екрана має сповіщати сервер навіть без state bag callback')
	assert(bag['volia:player:ui:screen'].data == nil and bag['volia:player:ui:screen'].id == 'character-selection')
	assert(r.sent[1].player == 7 and r.sent[1].args[1].data.privateData == 'owner')
	r.emit('volia:ui:screen:request', 7)
	assert(r.sent[2].args[1] == screens.get(7))
	assert(screens.set(7, nil) and notifications == 2)
	r.emit('playerDropped', 7)
	assert(screens.get(7) == nil)
end)

test(
	'NUI: єдиний callback завершується один раз, включно з таймаутом і винятком',
	function()
		local r = Runtime.new()
		r.load('client/core/ui/transport.lua')
		local UI = r.env.Volia.UI
		local complete, calls, last
		calls = 0
		UI.callback('ui-screen-displayed', function(_, done)
			complete = done
		end)
		r.callbacks['ui-screen-displayed']({}, function(value)
			calls = calls + 1
			last = value
		end)
		r.advance(18000)
		assert(calls == 1 and last.ok == false)
		complete({ ok = true })
		assert(calls == 1)
		UI.callback('ui-ready', function()
			error('failure')
		end)
		r.callbacks['ui-ready']({}, function(value)
			assert(value.ok == false)
		end)
		assert(not pcall(UI.callback, 'unknown', function() end))
		assert(not pcall(UI.callback, 'ui-ready', function() end))
	end
)

test(
	'Бінди: реєструються з контракту, доступні лише на призначеному екрані',
	function()
		local r = Runtime.new()
		local commands, mappings, toggles, events, blocked = {}, {}, {}, {}, {}
		local active, gameplayInputAvailable, interactionPressed = false, false, false
		local controlLoop
		r.env.RegisterCommand = function(name, handler)
			assert(commands[name] == nil)
			commands[name] = handler
		end
		r.env.RegisterKeyMapping = function(name, _, _, key)
			mappings[name] = key
		end
		r.env.Volia.UI = {
			isScreenActive = function()
				return active
			end,
			isGameplayInputAvailable = function()
				return gameplayInputAvailable
			end,
			isGameplayControlConsumed = function() return false end,
			toggleOverlay = function(id)
				toggles[#toggles + 1] = id
			end,
		}
		r.env.PlayerPedId = function() return 1 end
		local vehicle = false
		r.env.IsPedInAnyVehicle = function() return vehicle and 1 or 0 end
		r.env.IsPedGettingIntoAVehicle = function() return 0 end
		r.env.TriggerEvent = function(event)
			events[#events + 1] = event
		end
		r.env.DisableControlAction = function(group, control, disabled)
			blocked[#blocked + 1] = { group = group, control = control, disabled = disabled }
		end
		r.env.IsDisabledControlJustReleased = function(group, control)
			return group == 0 and (control == 20 or control == 199) and interactionPressed
		end
		r.env.IsDisabledControlJustPressed = function(group, control)
			return group == 0 and control == 244 and interactionPressed
		end
		r.env.CreateThread = function(callback)
			controlLoop = callback
		end
		r.load('client/core/ui/control-labels.lua')
		r.load('client/core/ui/key-bindings.lua')
		commands.volia_chat()
		assert(#toggles == 0)
		active = true
		commands.volia_chat()
		assert(mappings.volia_chat == 'T' and mappings.volia_game_menu == nil)
		assert(mappings.volia_inventory == 'I', 'Inventory uses the shared I key mapping')
		assert(mappings.volia_pointing == 'TAB' and mappings.volia_seatbelt == nil and commands.volia_seatbelt == nil, 'One Tab binding serves both on-foot and vehicle actions')
		gameplayInputAvailable = true
		local beforeTab = #events
		commands.volia_pointing()
		assert(#events == beforeTab+1 and events[#events]=='volia:player:stance:point')
		events[#events]=nil
		assert(toggles[1] == 'chat-composer')
		assert(commands.volia_map_mode == nil and mappings.volia_map_mode == nil)
		gameplayInputAvailable = true
		interactionPressed = true
		r.call(controlLoop)
		assert(#blocked == 6 and blocked[1].control == 19 and blocked[1].disabled)
		assert(blocked[2].control == 36 and blocked[2].disabled)
		assert(blocked[3].control == 199 and blocked[3].disabled)
		assert(blocked[4].control == 20 and blocked[4].disabled)
		assert(toggles[2] == 'game-menu')
		assert(events[1] == 'volia:map:cycle-display-mode')
		assert(blocked[5].control == 244 and blocked[5].disabled)
		assert(blocked[6].control == 51 and blocked[6].disabled)
		assert(events[2] == 'volia:context-menu:personal:toggle')
		interactionPressed = false
		r.env.IsDisabledControlJustReleased = function(_, control) return control == 244 end
		r.advance(1)
		assert(#events == 2, 'Releasing the UI close key must not reopen the menu through the native binding')
		r.env.IsDisabledControlJustPressed = function(_, control) return control == 36 end
		r.env.IsDisabledControlJustReleased = function() return false end
		r.advance(1)
		assert(events[#events]=='volia:player:stance:crouch:pressed', 'Native stealth press reaches the held binding')
		gameplayInputAvailable = false
		r.env.IsDisabledControlJustPressed = function() return false end
		r.env.IsDisabledControlJustReleased = function(_, control) return control == 36 end
		r.advance(1)
		assert(events[#events]=='volia:player:stance:crouch:released', 'Native release reaches the owner even after focus loss')
		gameplayInputAvailable = true
		r.env.IsDisabledControlJustPressed = function(_, control) return control == 36 end
		r.env.IsDisabledControlJustReleased = function() return false end
		r.advance(1)
		vehicle = true
		local beforeTab=#events
		commands.volia_pointing()
		assert(#events==beforeTab+1, 'Tab in a vehicle dispatches exactly one contextual action')
		assert(events[#events]=='volia:vehicle:seatbelt:toggle')
		local beforeVehicle = #blocked
		r.advance(1)
		for i=beforeVehicle+1,#blocked do
			assert(blocked[i].control ~= 36, 'Stealth binding does not block vehicle controls')
			assert(blocked[i].control ~= 51, 'Target menu binding does not block engine controls in vehicles')
		end
		assert(events[#events]=='volia:player:stance:crouch:released', 'Entering a vehicle releases the held native binding')
		r.env.IsDisabledControlJustPressed = function() return false end
		vehicle = false
		assert(mappings['+volia_stance'] == 'LMENU' and commands.volia_stance == nil)
		commands['+volia_stance']()
		assert(events[#events] == 'volia:player:stance:pressed')
		active, gameplayInputAvailable = false, true
		local eventCount = #events
		commands['+volia_stance']()
		assert(#events == eventCount, 'A press is scoped to the screen and gameplay input')
		commands['-volia_stance']()
		assert(events[#events] == 'volia:player:stance:released', 'A held binding releases even after focus is lost')
		local togglesBeforeInventory = #toggles
		commands.volia_inventory(); assert(#toggles == togglesBeforeInventory, 'Inventory cannot open outside gameplay')
		active = true; commands.volia_inventory(); assert(toggles[#toggles] == 'inventory')
	end
)
print(('Успішно: %s перевірок'):format(count))
