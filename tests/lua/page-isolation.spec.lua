local Runtime = dofile('tests/lua/runtime.lua')
local r = Runtime.new()
local e = r.env
local bucket, failWrite, failRouting = 0, false, false
local bag = {
	set = function(self, key, value)
		if failWrite and key == 'volia:player:ui:screen' then
			error('injected state failure')
		end
		self[key] = value
	end,
}
e.Player = function()
	return { state = bag }
end
e.GetConvarInt = function(_, value)
	return value
end
e.GetPlayerRoutingBucket = function()
	return bucket
end
e.SetPlayerRoutingBucket = function(_, value)
	if failRouting then
		error('injected routing failure')
	end
	bucket = value
end
e.SetRoutingBucketPopulationEnabled = function() end
e.SetRoutingBucketEntityLockdownMode = function() end
r.load('shared/player/dimension.lua')
r.load('server/core/player/state.lua')
r.load('server/core/player/dimension.lua')
r.load('server/core/ui/screens.lua')
local screens = e.Volia.UI.Screens
assert(screens.set(1, 'game', {}) and bucket == 0)
assert(screens.set(1, 'photo-studio', { sessionId = 1 }) and bucket ~= 0)
local private = bucket
assert(screens.set(1, 'character-creation', {}) and bucket == private, 'Private page transitions retain the allocated dimension')
failWrite = true
assert(not screens.set(1, 'game', {}))
assert(bucket ~= 0 and screens.get(1).id == 'character-creation', 'A publication failure must roll back isolation and preserve the page')
failWrite = false
assert(screens.set(1, 'game', {}) and bucket == 0)
failWrite = true
assert(not screens.set(1, 'photo-studio', {}))
assert(bucket == 0 and screens.get(1).id == 'game', 'An unpublished private page must not strand gameplay in a private dimension')
failWrite = false
failRouting = true
assert(not screens.set(1, 'character-selection', {}))
assert(bucket == 0 and screens.get(1).id == 'game')
failRouting = false
assert(screens.prepare(1, 'character-selection') and bucket ~= 0)
assert(screens.set(1, 'character-selection', {}) and screens.get(1).data)
r.emit('playerDropped', 1)
assert(screens.get(1) == nil)
print('PASS: real server page/dimension integration, private reuse, routing rejection, publication rollback and disconnect cleanup')
