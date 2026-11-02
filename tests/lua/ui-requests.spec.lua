local Runtime = dofile('tests/lua/runtime.lua')
local server, client = Runtime.new(), Runtime.new()
-- Fengari integers are 32-bit; model the production server's 64-bit epoch.
server.env.os=setmetatable({time=function()return os.time()+0.0 end},{__index=os})
local function clone(value)
	if type(value) ~= 'table' then
		return value
	end
	local result = {}
	for k, v in pairs(value) do
		result[k] = clone(v)
	end
	return result
end
local function encode(value)
	if type(value) ~= 'table' then
		return tostring(value)
	end
	local parts = {}
	for k, v in pairs(value) do
		parts[#parts + 1] = tostring(k) .. ':' .. encode(v)
	end
	return '{' .. table.concat(parts, ',') .. '}'
end
local connection = { userId = 'user', characters = {} }
server.players[1] = 'Player'
server.env.Volia.ServiceClient = { Server = { PlayerConnection = {
	get = function()
		return connection
	end,
} } }
server.env.json = { encode = encode }
server.env.exports = { volia = {
	fingerprintUiRequest = function(_, encoded)
		return encoded
	end,
} }
server.load('shared/core/cooldowns.lua')
server.load('server/core/cooldowns.lua')
server.load('server/core/ui/requests.lua')
client.env.GetCloudTimeAsInt = function()return os.time()+86400 end
client.load('client/core/ui/transport.lua')
local policy = client.env.Volia.UI.Contracts.transport
local dropTerminal = false
server.env.TriggerClientEvent = function(event, player, ...)
	local args = { ... }
	if dropTerminal and event == policy.resultEvent and args[2].ok ~= nil then
		dropTerminal = false
		return
	end
	if player == 1 then
		client.emit(event, 65535, table.unpack(clone(args)))
	end
end
client.env.TriggerServerEvent = function(event, packet)
	server.emit(event, 1, clone(packet))
end
client.env.TriggerLatentServerEvent = function(event, _, packet)
	server.emit(event, 1, clone(packet))
end
local function advance(ms)
	for _ = 1, ms / 500 do
		server.advance(500)
		client.advance(500)
	end
end
local calls, done = 0, nil
server.env.Volia.UI.Requests.register('character-selection-play', function(_, _, complete)
	calls = calls + 1
	done = complete
end)
client.env.Volia.UI.serverCallback('character-selection-play')
local function invoke(name, id, payload, createdAt)
	local calibrated
	client.callbacks['ui-operation-clock']({},function(value)calibrated=value end)
	assert(calibrated and calibrated.ok and math.abs(calibrated.epochMs-os.time()*1000.0)<31000,'Server clock is independent of the dev client cloud clock')
	payload = clone(payload or {})
	payload.__operation = { id = id, createdAt = createdAt or os.time() * 1000.0 }
	local response
	client.callbacks[name](payload, function(value)
		response = value
	end)
	assert(response, 'NUI must always receive a bounded immediate response')
	return response
end
assert(invoke('character-selection-play', 'slow', { characterId = 'one' }).pending)
advance(35000)
assert(calls == 1, 'Retries and slow replies must never invoke the operation twice')
assert(invoke('character-selection-play', 'slow', { characterId = 'two' }).ok == false, 'A request ID cannot change its payload')
dropTerminal = true
done({ ok = true })
assert(invoke('character-selection-play', 'slow', { characterId = 'one' }).pending, 'A lost result must not be called success')
advance(2000)
assert(invoke('character-selection-play', 'slow', { characterId = 'one' }).ok and calls == 1, 'Retry must recover the original result')
assert(invoke('character-selection-play', 'rejected', { characterId = 'one' }).pending)
done({ ok = false, error = 'Сервер відхилив дію.' })
assert(invoke('character-selection-play', 'rejected', { characterId = 'one' }).error == 'Сервер відхилив дію.')
assert(invoke('character-selection-play', 'expired', {}, os.time() * 1000.0 - policy.retentionMs - 1000).ok == false)
assert(calls == 2, 'An expired request cannot execute again')
-- Pending ownership outlives a UI wait, but never leaks results to a reused player source.
assert(invoke('character-selection-play', 'old-session', {}).pending)
local oldDone = done
server.emit('playerDropped', 1)
connection = { userId = 'another-user', characters = {} }
local before = #client.sent
oldDone({ ok = true })
assert(#client.sent == before, 'An old session result must not reach a new occupant of the source')
client.emit('onClientResourceStop', 0, 'volia')
-- Local async callbacks have exactly the same polling/replay guarantees.
local localCalls, localDone = 0, nil
client.env.Volia.UI.callback('photo-studio-capture', function(_, finish)
	localCalls = localCalls + 1
	localDone = finish
end)
assert(invoke('photo-studio-capture', 'capture', { code = 'one' }).pending)
advance(65000)
assert(localCalls == 1 and invoke('photo-studio-capture', 'capture', { code = 'one' }).pending)
localDone({ ok = true, path = 'saved' })
assert(invoke('photo-studio-capture', 'capture', { code = 'one' }).path == 'saved')
print(
	'PASS: real NUI/Lua/server route, slow completion, lost replies, rejection, payload identity, expiry, source reuse and local async work'
)
-- A newly arriving command from an old page cannot mutate the replacement page.
local quickCalls = 0
client.env.Volia.UI.isScreenContextCurrent = function(page)
	return page.id == 'photo-studio' and page.revision == 8
end
client.env.Volia.UI.callback('photo-studio-camera', function(_, finish)
	quickCalls = quickCalls + 1
	finish({ ok = true })
end)
local quickResult
client.callbacks['photo-studio-camera']({ __page = { id = 'photo-studio', revision = 7 } }, function(value)
	quickResult = value
end)
assert(quickResult.cancelled and quickCalls == 0)
client.callbacks['photo-studio-camera']({ __page = { id = 'photo-studio', revision = 8 } }, function(value)
	quickResult = value
end)
assert(quickResult.ok and quickCalls == 1)
assert(invoke('photo-studio-capture', 'stale-page', { code = 'one', __page = { id = 'photo-studio', revision = 7 } }).cancelled)
assert(localCalls == 1)
assert(
	invoke('photo-studio-capture', 'capture', { code = 'one', __page = { id = 'photo-studio', revision = 7 } }).path == 'saved',
	'An accepted operation result remains recoverable after the page changes'
)
print('PASS: queued stale page commands are cancelled while accepted results remain retrievable')
