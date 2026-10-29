local Runtime = dofile('tests/lua/runtime.lua')
local r = Runtime.new()
local e = r.env
local loaded, requests, removals, stopped = false, {}, {}, 0
e.DoesEntityExist = function() return true end
e.RequestAnimDict = function(name) requests[name]=(requests[name] or 0)+1 end
e.RequestAnimSet = e.RequestAnimDict
e.HasAnimDictLoaded = function() return loaded end
e.HasAnimSetLoaded = e.HasAnimDictLoaded
e.RemoveAnimDict = function(name) removals[name]=(removals[name] or 0)+1 end
e.RemoveAnimSet = e.RemoveAnimDict
r.load('client/core/animations/service.lua')
local animations = e.Volia.Animations
local first = animations.acquire(1, 'first', function() stopped=stopped+1 end)
local second = animations.acquire(2, 'second')
local firstLoaded, secondLoaded
r.call(function() firstLoaded=first:load('dict','shared',function() return true end) end)
r.call(function() secondLoaded=second:load('dict','shared',function() return true end) end)
assert(requests.shared==1, 'Concurrent owners share an asset request')
first:release(); first:release()
assert(stopped==1 and not removals.shared, 'Idempotent release retains assets used by another ped')
loaded=true; r.advance(1)
assert(firstLoaded==false and secondLoaded==true, 'Cancelled loading cannot apply after an asset arrives')
second:release()
assert(removals.shared==1, 'Only the last owner releases the shared asset')
local previous = animations.acquire(1, 'previous', function() stopped=stopped+1 end)
assert(previous:load('set', 'walk', function() return true end))
local replacement = animations.acquire(1, 'replacement')
assert(not previous:isActive() and replacement:isActive() and stopped==2 and removals.walk==1)
local calls=0
local idleCalls=0
e.SetPedCanPlayAmbientIdles = function(_, block, remove)
	assert(block and remove); idleCalls=idleCalls+1
end
e.SetPedCanPlayAmbientAnims = function() calls=calls+1 end
e.SetPedCanPlayAmbientBaseAnims = function() end
previous:blockAmbient(); previous:setMovement('walk','strafe'); previous:clearMovement(); previous:stopAnimation()
assert(calls==0 and idleCalls==0, 'A stale owner cannot mutate the replacement animation')
replacement:blockAmbient(); replacement:blockAmbient()
assert(calls==1, 'Ambient policy is applied once per active owner, not every frame')
assert(idleCalls==2, 'Frame-scoped idle suppression is renewed on every update')
assert(not replacement:load('dict','cancelled',function() return false end) and not requests.cancelled)
assert(not replacement:play('missing','idle'), 'Playback requires a loaded owned asset')
loaded=false
r.call(function() replacement:load('dict','timeout',function() return true end) end)
r.advance(5001)
assert(not replacement:isActive() and removals.timeout==1, 'Asset timeout cancels the owner and releases requests')
local pending = animations.acquire(1, 'pending')
r.call(function() pending:load('dict','pending',function() return true end) end)
r.emit('volia:player:character:loading',0)
assert(not pending:isActive() and removals.pending==1)
loaded=true; r.advance(1)
local cancelled = animations.acquire(1, 'cancelled-in-predicate')
assert(not cancelled:load('dict','late',function() cancelled:release(); return true end))
assert(not requests.late, 'A predicate that releases its scope cannot create a stale asset request')
local reentrant
local old = animations.acquire(1, 'old', function()
 reentrant=animations.acquire(1, 'reentrant')
 assert(reentrant:load('dict', 'reentrant_asset', function() return true end))
end)
local superseded = animations.acquire(1, 'outer')
assert(not superseded and reentrant:isActive(), 'Newer reentrant owner wins')
assert(not removals.reentrant_asset, 'The active owner keeps its assets')
reentrant:release(); assert(removals.reentrant_asset==1, 'Winning owner releases its assets')
local attempted
local stoppingOwner = animations.acquire(1, 'stopping', function() attempted=animations.acquire(1, 'during-stop') end)
animations.stopAll()
assert(not attempted and not stoppingOwner:isActive(), 'Cleanup callbacks cannot acquire during stopAll')
local faulty = animations.acquire(1, 'faulty', function() error('cleanup failed') end)
local recovered = animations.acquire(1, 'recovered')
assert(recovered:isActive() and #r.logs==1, 'A callback error is logged and does not break ownership')
recovered:release()
local completed=false
local broken=animations.acquire(1,'broken-native',function()completed=true end)
assert(broken:load('dict','broken-asset',function()return true end))
broken.ambientBlocked=true
local restored=false
e.SetPedCanPlayAmbientAnims=function()error('native failure')end
e.SetPedCanPlayAmbientBaseAnims=function()restored=true end
e.RemoveAnimDict=function(name)removals[name]=(removals[name] or 0)+1;error('unload failure')end
broken:release();broken:release()
assert(not broken:isActive() and completed and restored and removals['broken-asset']==1,'Native failures cannot retain ownership or skip independent cleanup')
local recoveredNative=animations.acquire(1,'after-native-failure');assert(recoveredNative);recoveredNative:release()
local final = animations.acquire(1, 'final')
r.emit('onClientResourceStop',0,'other'); assert(final:isActive())
r.emit('onClientResourceStop',0,'volia'); assert(not final:isActive())
assert(not animations.acquire(1, 'after-stop'), 'Resource shutdown permanently rejects new animation owners')
assert(next(r.timers)==nil)
io.write('PASS: central animation ownership, shared assets, cancellation, timeout, stale owners and lifecycle cleanup\n')
