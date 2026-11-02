-- Запускайте з кореня репозиторію через Lua 5.3+ (або fengari-node-cli).
local function fixture()
	local events, callbacks, appliedScreens = {}, {}, {}
	local closed, nativeClosed = 0, 0
	local messages = {}
	Volia = { Logger = { debug = function() end, info = function() end, warn = function() end, error = error } }
	RegisterNetEvent = function(name, callback)
		events[name] = callback
	end
	AddEventHandler = RegisterNetEvent
	TriggerEvent = function(name, screen)
		if name == 'volia:ui:screen:applied' then
			appliedScreens[#appliedScreens + 1] = screen
		end
	end
	RegisterNUICallback = function(name, callback)
		callbacks[name] = callback
	end
	CreateThread = function() end -- Цикл кадрів не впливає на переходи готовності.
	SendNUIMessage = function(message)
		messages[#messages + 1] = message
		assert(message.type ~= 'ui:screen' or message.visible == (closed > 0), 'NUI must stay hidden until the loadscreen closes')
	end
	SetFrontendActive = function() end
	IsPauseMenuActive = function() return false end
	SetNuiFocus = function() end
	DisplayRadar = function() end
	ShutdownLoadingScreen = function()
		nativeClosed = nativeClosed + 1
	end
	ShutdownLoadingScreenNui = function()
		closed = closed + 1
	end
	dofile('tools/tests/ui-contracts.lua')(_G)
	GetPlayerInvincible = function()
		return false
	end
	SetPlayerInvincible = function() end
	PlayerId = function()
		return 0
	end
	dofile('txData/server/resources/volia/client/core/player/protection.lua')
	dofile('txData/server/resources/volia/client/core/ui/page-scope.lua')
	dofile('txData/server/resources/volia/client/core/ui/screens.lua')
	callbacks['ui-ready']({
		version = Volia.UI.Contracts.version,
		screenIds = { 'game', 'character-selection', 'character-creation', 'photo-studio' },
		sessionId = 'fixture',
	}, function(response)
		assert(response.ok)
	end)
	local revision = 0
	local function screen(id, data)
		revision = revision + 1
		events['volia:ui:screen:changed']({ id = id, data = data }, revision)
	end
	local function displayed(id)
		local revision = messages[#messages].revision
		callbacks['ui-screen-displayed']({ screenId = id, revision = revision, sessionId = 'fixture' }, function() end)
	end
	local function emit(kind)
		events['volia:player:character:' .. kind]()
	end
	local function count()
		assert(closed == nativeClosed)
		if closed > 0 then
			assert(messages[#messages].visible == true, 'Closing the loadscreen must reveal NUI')
		end
		return closed
	end
	return screen, displayed, emit, count, appliedScreens, callbacks, messages
end
local selection = { characters = { { id = 'test' } } }
local screen, displayed, emit, count = fixture()
screen('character-selection', selection)
displayed('character-selection')
assert(count() == 0, 'NUI alone cannot confirm a successful preview')
emit('spawned')
assert(count() == 1)
emit('spawned')
assert(count() == 1, 'Loadscreen closure must be idempotent')

screen, displayed, emit, count = fixture()
emit('spawned')
screen('character-selection', selection)
assert(count() == 0)
displayed('character-selection')
assert(count() == 1, 'Spawn-first ordering must work')

screen, displayed, emit, count = fixture()
screen('character-selection', selection)
displayed('character-selection')
emit('failed')
assert(count() == 1, 'A failed preview must reveal the retry interface')

screen, displayed, emit, count = fixture()
emit('failed')
screen('character-selection', selection)
assert(count() == 0)
displayed('character-selection')
assert(count() == 1, 'Failure-first ordering must work')

screen, displayed, emit, count = fixture()
screen('character-selection', selection)
displayed('character-selection')
screen('character-creation', {})
emit('spawned')
assert(count() == 0, 'Previous screen acknowledgement must not acknowledge the next screen')
displayed('character-selection')
assert(count() == 0, 'Stale acknowledgement must be ignored')
displayed('character-creation')
assert(count() == 1)

screen, displayed, emit, count = fixture()
screen('character-selection', { characters = {}, previewError = false })
displayed('character-selection')
assert(count() == 1, 'Empty account can display creation without spawning a preview')

screen, displayed, emit, count = fixture()
screen('character-selection', { characters = selection.characters, previewError = true })
displayed('character-selection')
assert(count() == 1, 'Server preview rejection must reveal the retry interface')

local appliedScreens
screen, displayed, emit, count, appliedScreens = fixture()
screen('photo-studio', {})
screen('game', {})
assert(
	#appliedScreens == 2 and appliedScreens[1].id == 'photo-studio' and appliedScreens[2].id == 'game',
	'HUD consumers must be notified after each screen transition has been applied'
)
print('PASS: NUI/spawn ordering, failure recovery, stale acknowledgements, empty account, single loadscreen closure')

local callbacks, messages
screen, displayed, emit, count, appliedScreens, callbacks, messages = fixture()
screen('game', {})
local oldRevision = messages[#messages].revision
screen('game', {})
callbacks['ui-screen-displayed']({ screenId = 'game', revision = oldRevision, sessionId = 'fixture' }, function() end)
assert(count() == 0, 'A stale acknowledgement cannot acknowledge newer data of the same screen')
displayed('game')
assert(count() == 1)
local result
callbacks['ui-interaction-state']({ sessionId = 'old', focus = true }, function(value)
	result = value
end)
assert(result.ok == false, 'Old UI sessions cannot change native focus')
callbacks['ui-interaction-state']({ sessionId = 'fixture', focus = true }, function(value)
	result = value
end)
assert(result.ok == true)
callbacks['ui-ready']({ version = 99, sessionId = 'bad', screenIds = {} }, function(value)
	result = value
end)
assert(result.ok == false, 'Incompatible screen contracts must be rejected')
print('PASS: same-screen acknowledgement revisions and stale UI session rejection')

screen, displayed, emit, count, appliedScreens, callbacks, messages = fixture()
local failure
callbacks['ui-ready']({ version = 99, screenIds = {}, sessionId = 'recovery' }, function(value)
	failure = value
end)
assert(failure.ok == false)
callbacks['ui-screen-error']({ sessionId = 'recovery', bootFailure = true, fallbackDisplayed = true }, function(value)
	assert(value.ok)
end)
assert(count() == 1, 'An actually rendered startup error must reveal recovery instead of trapping the user in the loadscreen')
callbacks['ui-ready']({
	version = Volia.UI.Contracts.version,
	screenIds = { 'game', 'character-selection', 'character-creation', 'photo-studio' },
	sessionId = 'new',
}, function(value)
	assert(value.ok)
end)
callbacks['ui-interaction-state']({ sessionId = 'recovery', focus = false }, function(value)
	assert(value.ok == false)
end)
print('PASS: startup recovery, native loadscreen release and old-runtime focus isolation')
