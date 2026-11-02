local Runtime = dofile('tests/lua/runtime.lua')
local r = Runtime.new()
local e = r.env
e.Volia.UI = { send = function(message) r.sent[#r.sent + 1] = message end }
local changes = 0
e.TriggerEvent = function() changes = changes + 1 end
r.load('client/core/targeting/registry.lua')
local api = e.Volia.Targeting
api.registerProvider({ id = 'generic', resolve = function() return { label = 'Об’єкт' } end })
local unregister = api.registerProvider({ id = 'specific', priority = 10, resolve = function() return { label = 'Транспорт' } end })
local context = { entity = 9 }
assert(api.resolve(context).providerId == 'specific', 'Specific provider wins by priority')
assert(not pcall(api.registerProvider, { id = 'specific', resolve = function() end }), 'Duplicate provider is rejected')
unregister()
assert(api.resolve(context).providerId == 'generic', 'Unregistered provider is no longer selected')
api.registerProvider({ id = 'broken', priority = 20, resolve = function() error('broken extension') end })
assert(api.resolve(context).providerId == 'generic', 'Broken extension does not disable remaining providers')
local target = api.resolve(context)
api.setTarget(target)
local count = changes
api.setTarget(api.resolve(context))
assert(changes == count, 'Unchanged targets do not generate events')
local snapshot = api.getTarget()
snapshot.entity = 999
assert(api.getTarget().entity == 9, 'Target snapshots do not expose mutable internal state')
api.setTarget(nil)
assert(api.getTarget() == nil , 'Losing the target clears detection state')
api.setTarget(nil, true)
assert(changes == count + 2, 'State can be republished when needed')
local precise = api.resolve({entity = 9, distance = 3.004})
api.setTarget(precise)
api.setTarget(api.resolve({entity = 9, distance = 2.998}))
assert(api.getTarget().distance == 2.998, 'Event deduplication must not keep a stale distance across the interaction boundary')
print('PASS: interaction provider priority, isolation, removal, snapshots and UI deduplication')

local r2 = Runtime.new()
local env = r2.env
local visible, aiming, paused, entity, hitDistance, pendingResult = false, false, false, 9, 2, false
local probes = 0
local probeCreatedAt = 0
local probeReads = 0
local obstacleFlags, probeFlags = 0, 0
local vector
local vectorMeta = {
	__sub = function(a, b) return vector(a.x - b.x, a.y - b.y, a.z - b.z) end,
	__add = function(a, b) return vector(a.x + b.x, a.y + b.y, a.z + b.z) end,
	__mul = function(a, b) return vector(a.x * b, a.y * b, a.z * b) end,
	__len = function(a) return math.sqrt(a.x * a.x + a.y * a.y + a.z * a.z) end,
}
vector = function(x, y, z) return setmetatable({ x = x, y = y, z = z }, vectorMeta) end
env.vector3 = vector
env.Volia.UI = {
	send = function(message) r2.sent[#r2.sent + 1] = message end,
	isScreenActive = function() return visible end,
	isGameplayHudVisible = function() return visible end,
	isGameplayInputAvailable = function() return visible end,
}
env.TriggerEvent = function() end
env.PlayerPedId = function() return 1 end
env.PlayerId = function() return 0 end
env.IsPauseMenuActive = function() return paused end
env.IsEntityDead = function() return false end
env.IsPedInAnyVehicle = function() return false end
env.IsPlayerFreeAiming = function() return aiming end
env.IsAimCamActive = function() return aiming end
env.IsPlayerSwitchInProgress = function() return false end
env.GetEntityCoords = function() return vector(0, 0, 0) end
env.GetGameplayCamCoord = function() return vector(0, -2, 0) end
env.GetGameplayCamRot = function() return vector(0, 0, 0) end
env.DoesEntityExist = function(value) return value ~= 0 end
env.IsEntityAPed = function(value) return value == 11 end
env.IsPedAPlayer = env.IsEntityAPed
env.NetworkGetPlayerIndexFromPed = function() return 2 end
env.NetworkIsPlayerActive = function() return true end
env.GetPlayerServerId = function() return 42 end
env.IsEntityAVehicle = function(value) return value == 9 end
env.StartShapeTestLosProbe = function(_, _, _, _, _, _, flags, ignored, options)
	assert(flags & 256 == 0 and flags & 31 == 31 and flags & 64 == 64 and ignored == 1,
	 'Trace ignores foliage but retains world, objects, vehicles, peds, ragdolls and glass')
	assert(options == 4, 'Only non-collidable surfaces are ignored; glass and see-through obstacles keep their collision policy')
	probeFlags = flags
	probes = probes + 1
	probeCreatedAt = r2.now
	probeReads = 0
	return probes
end
env.GetShapeTestResult = function()
	-- A late read reproduces the invalid handle reported by the actual client.
	if not pendingResult and r2.now - probeCreatedAt >= 16 then return 0 end
	probeReads = probeReads + 1
	if probeReads == 1 then return 1 end
	return pendingResult and 1 or 2, true, vector(0, hitDistance, 0), vector(0, 0, 1), obstacleFlags & probeFlags ~= 0 and 0 or entity
end
r2.load('shared/player/targeting.lua')
r2.load('client/core/targeting/registry.lua')
r2.load('client/features/targeting/providers.lua')
r2.load('client/features/targeting/scanner.lua')
r2.advance(100)
assert(probes == 0, 'Hidden gameplay performs no raycasts')
visible = true
r2.advance(150)
assert(env.Volia.Targeting.getTarget().providerId == 'vehicle', 'Nearby vehicle is detected')
entity = 11
r2.advance(60)
assert(env.Volia.Targeting.getTarget().playerServerId == 42, 'Player target has server id')
for _,targetEntity in ipairs({9,11}) do
 entity,obstacleFlags=targetEntity,256
 r2.advance(60)
 assert(env.Volia.Targeting.getTarget().entity==targetEntity, 'Foliage does not hide a vehicle or another player')
 for _,solid in ipairs({1,2,16,64,257}) do
  obstacleFlags=solid;r2.advance(60)
  assert(env.Volia.Targeting.getTarget()==nil, 'Solid world, objects, vehicles or glass still block a target, including behind foliage')
 end
 obstacleFlags=256;r2.advance(60)
 assert(env.Volia.Targeting.getTarget().entity==targetEntity, 'The marker returns when only foliage remains')
end
obstacleFlags=0

entity = 0
r2.advance(60)
assert(env.Volia.Targeting.getTarget() == nil, 'World geometry blocks targets behind it')
entity, hitDistance = 9, 16
r2.advance(60)
assert(env.Volia.Targeting.getTarget() == nil, 'Outside interaction range is excluded')
hitDistance = 2
r2.advance(60)
assert(env.Volia.Targeting.getTarget() ~= nil)
pendingResult = true
r2.advance(300)
assert(env.Volia.Targeting.getTarget() == nil, 'Timed-out probe cannot leave stale marker')
pendingResult = false
r2.advance(60)
assert(env.Volia.Targeting.getTarget() ~= nil)
aiming = true
r2.advance(60)
assert(env.Volia.Targeting.getTarget() ~= nil, 'Target detection remains independent of weapon aiming')
aiming, paused = false, true
local previousProbes = probes
r2.advance(100)
assert(probes == previousProbes, 'Paused gameplay performs no raycasts')
paused = false
r2.advance(150)
assert(env.Volia.Targeting.getTarget() ~= nil)
r2.emit('onClientResourceStop', 0, 'volia')
assert(env.Volia.Targeting.getTarget() == nil, 'Resource stop clears target')
previousProbes = probes
r2.advance(200)
assert(probes == previousProbes, 'Resource stop terminates scanner')
io.write('PASS: interaction providers, scanning, obstacles, range, timeout and lifecycle\n')
