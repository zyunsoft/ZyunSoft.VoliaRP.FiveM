local callbacks = {}
local private = true
local position = { x = 10, y = 20, z = 20 }
local env = setmetatable({
	Volia = {
		Logger = {},
		Player = { State = {}, Dimension = {
			isPrivate = function()
				return private
			end,
		} },
		ServiceClient = {
			Server = {},
			Core = {},
		},
	},
	RegisterNetEvent = function(name, callback)
		callbacks[name] = callback
	end,
	AddEventHandler = function() end,
	GetPlayerPed = function()
		return 7
	end,
	DoesEntityExist = function()
		return true
	end,
	GetEntityCoords = function()
		return position
	end,
}, { __index = _G })
assert(loadfile('txData/server/resources/volia/shared/world/water-surfaces.lua', 't', env))()
assert(loadfile('txData/server/resources/volia/server/core/player/spawn-position.lua', 't', env))()
assert(loadfile('txData/server/resources/volia/server/core/player/ownership.lua', 't', env))()
assert(loadfile('txData/server/resources/volia/server/features/player/connection.lua', 't', env))()
dofile('tools/tests/ui-contracts.lua')(env)
assert(loadfile('txData/server/resources/volia/server/features/player/character-selection.lua', 't', env))()
local handler = env.Volia.UI.Requests.handlers['character-selection-play']
local check
for index = 1, 100 do
	local name, value = debug.getupvalue(handler, index)
	if not name then
		break
	end
	if name == 'isPlayerAtCharacterPosition' then
		check = value
		break
	end
end
assert(check)
local saved = { positionX = 10, positionY = 20, positionZ = 900 }
assert(check(1, saved), 'A large vertical descent must not block entering the game')
position.z = 1000
saved.positionZ = -80
assert(not check(1, saved), 'Rising to an arbitrary roof height must be rejected')
position = { x = -1448, y = -1684, z = 0 }
saved = { positionX = -1448, positionY = -1684, positionZ = -80 }
assert(check(1, saved), 'Rising within a known ocean rectangle is allowed only to its water level')
position.z = 50
assert(not check(1, saved), 'A water location must not authorize rising to a roof')
position.z = 0
local _, confirmed = check(1, saved)
assert(check(1, saved, confirmed), 'The confirmed position must remain eligible to play')
position.z = -10
assert(not check(1, saved, confirmed), 'After confirmation, descending again must be rejected')
position = { x = 794, y = 3924, z = 30 }
saved = { positionX = 794, positionY = 3924, positionZ = 10 }
assert(check(1, saved), 'Known inland water surfaces must use their configured elevation, not sea level zero')
position = { x = 10, y = 20, z = 0 }
saved = { positionX = 10, positionY = 20, positionZ = -80 }
assert(not check(1, saved), 'Unknown water locations must not permit vertical ascents')
position = { x = 10, y = 20, z = 20 }
saved = { positionX = 10, positionY = 20, positionZ = 900 }
position.x = 14
assert(not check(1, saved), 'Horizontal relocation beyond the small replication tolerance must be rejected')
position.x = 10
private = false
assert(not check(1, saved), 'Spawn confirmation is allowed only inside the private selection dimension')
private = true
local function upvalue(fn, wanted)
	for i = 1, 100 do
		local name, value = debug.getupvalue(fn, i)
		if not name then
			break
		end
		if name == wanted then
			return value, i
		end
	end
	error('Missing upvalue ' .. wanted)
end
local ready = callbacks['volia:player:character:preview-ready']
local sessions = upvalue(ready, 'selectionSessions')
local connections = upvalue(env.Volia.ServiceClient.Server.PlayerConnection.get, 'connections')
local savedCharacter = { id = 'test', positionX = 10, positionY = 20, positionZ = 900 }
connections['1'] = { characters = { savedCharacter } }
local session = { phase = 'selection', previewPending = true, previewRequestId = 5, selectedCharacterId = 'test' }
sessions['1'] = session
env.source = 1
env.Volia.Logger.info = function() end
env.Volia.Logger.debug = function() end
local timers = {}
env.SetTimeout = function(_, callback)
	timers[#timers + 1] = callback
end
for _, name in ipairs({ 'publishCharacterSelection', 'logSelectionRejection' }) do
	local _, i = upvalue(ready, name)
	debug.setupvalue(ready, i, function() end)
end
position = { x = 10, y = 20, z = 900 }
ready('test', 5, { x = 10, y = 20, z = 1000 })
assert(session.confirmedSpawnPosition == nil and #timers == 0, 'An invalid claimed target must never start confirmation')
ready('test', 5, { x = 10, y = 20, z = 20 })
assert(
	session.previewPending and session.confirmedSpawnPosition == nil and #timers == 1,
	'The server must wait for replicated coordinates instead of pinning the old airborne position'
)
position.z = 20
table.remove(timers, 1)()
assert(not session.previewPending and session.confirmedSpawnPosition.z == 20, 'Only the actual replicated final position may be confirmed')
assert(check(1, savedCharacter, session.confirmedSpawnPosition))
position.z = 18
assert(not check(1, savedCharacter, session.confirmedSpawnPosition), 'Play must reject movement away from the pinned height')
local expired = { phase = 'selection', previewPending = true, previewRequestId = 6, selectedCharacterId = 'test' }
sessions['1'] = expired
position = { x = 10, y = 20, z = 900 }
ready('test', 6, { x = 10, y = 20, z = 20 })
while #timers > 0 do
	table.remove(timers, 1)()
end
assert(
	expired.previewError and not expired.previewPending and expired.confirmedSpawnPosition == nil,
	'A replication timeout must offer retry without confirming an airborne location'
)
print('PASS: server spawn validation accepts vertical correction and rejects horizontal relocation or wrong dimensions')
