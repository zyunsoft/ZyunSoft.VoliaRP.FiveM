local Runtime = dofile('tests/lua/runtime.lua')
local r = Runtime.new()
local e = r.env
local loaded, requests, removals, stopped = false, {}, {}, 0
local ragdoll, falling, airborne = false, false, false
e.IsPedRagdoll=function()return ragdoll end
e.IsPedFalling=function()return falling end
e.IsEntityInAir=function()return airborne end
local onFoot,jumping=true,false
e.IsPedOnFoot=function()return onFoot end
e.IsPedJumping=function()return jumping end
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
assert(replacement:load('dict','clips',function() return true end))
local clipDuration,playCalls=0,0
e.GetAnimDuration=function() return clipDuration end
e.TaskPlayAnim=function() playCalls=playCalls+1 end
e.SetEntityAnimSpeed=function() end
e.StopAnimTask=function() end
for _,duration in ipairs({0,-1,0/0,math.huge}) do
 clipDuration=duration
 assert(not replacement:play('clips','invalid') and playCalls==0 and not replacement.animation,
  'Unavailable clips must not become owned tasks or be treated as 100ms animations')
end
clipDuration=1
assert(replacement:play('clips','valid')==1000 and playCalls==1,'Valid clips use the shared native playback path')
local animPlaying=false
e.IsEntityPlayingAnim=function()return animPlaying end
assert(not replacement:isAnimationPlaying())
animPlaying=true;assert(replacement:isAnimationPlaying(),'The owner observes the native task, not just its logical animation')
assert(not previous:isAnimationPlaying(),'A superseded scope cannot report playback')
local phaseApplied
e.SetEntityAnimCurrentTime=function(_,_,_,phase)phaseApplied=phase end
replacement:setPlaybackRate(0.0)
replacement:setAnimationProgress(0.35)
assert(phaseApplied==0.35 and replacement.animation.phase==0.35,'An owned standing pose can be held at a chosen phase')
assert(not pcall(function()replacement:setAnimationProgress(1.1)end),'Animation phases are bounded')
loaded=false
r.call(function() replacement:load('dict','timeout',function() return true end) end)
r.advance(5001)
assert(not replacement:isActive() and removals.timeout==1, 'Asset timeout cancels the owner and releases requests')
loaded=true
for _, reason in ipairs({'ragdoll','fall'}) do
 local physical=animations.acquire(1,'physical-interruption')
 assert(physical:load('dict','physical-clip',function()return true end))
 assert(physical:play('physical-clip','idle'))
 local count=playCalls
 r.advance(300)
 if reason=='ragdoll'then ragdoll=true else falling=true;airborne=true end
 physical:maintainAnimation()
 assert(not physical:isActive()and playCalls==count,'Shared pose recovery yields to '..reason..' instead of replaying its task')
 ragdoll,falling,airborne=false,false,false
end
loaded=false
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

-- Wading permission is opt-in; swimming and deeply submerged actors still interrupt.
e.PlayerPedId=function()return 1 end
e.IsPedHuman=function()return true end
e.IsEntityDead=function()return false end
e.IsPedClimbing=function()return false end
e.IsPedInMeleeCombat=function()return false end
e.IsPedInAnyVehicle=function()return false end
e.IsPedGettingIntoAVehicle=function()return false end
e.IsPlayerSwitchInProgress=function()return false end
e.IsEntityInWater=function()return true end
local swimming,immersion=false,0.1
e.IsPedSwimming=function()return swimming end
e.IsPedSwimmingUnderWater=function()return false end
e.GetEntitySubmergedLevel=function()return immersion end
assert(not animations.isAvailable(1),'Other actions retain their existing water restriction')
assert(animations.isAvailable(1,{allowShallowWater=true}),'A grounded actor wading in shallow water may flip a shoreline car')
swimming=true;assert(not animations.isAvailable(1,{allowShallowWater=true}))
swimming=false;immersion=0.6;assert(not animations.isAvailable(1,{allowShallowWater=true}))
print('PASS: opt-in shallow-water animations preserve swimming and immersion interruptions')
e.IsEntityInWater=function()return false end
falling=true
assert(animations.isAvailable(1),'Transient Falling on the ground must not interrupt scripted transitions')
assert(not animations.isAvailable(1,{requireGrounded=true}),'Starting a ground pose still rejects transient Falling')
falling=false;jumping=true
assert(not animations.isAvailable(1,{requireGrounded=true}),'A ground pose cannot start while jumping')
jumping=false;onFoot=false
assert(not animations.isAvailable(1,{requireGrounded=true}),'A ground pose requires an actor on foot')
onFoot=true;falling=true
airborne=true
assert(not animations.isAvailable(1),'Actual airborne falls interrupt ground actions')
assert(not animations.isAvailable(1,{allowRagdoll=true}),'Preparing a knock pose does not permit airborne falls')
falling=false;ragdoll=true
assert(not animations.isAvailable(1))
assert(animations.isAvailable(1,{allowRagdoll=true}),'Preparing ground assets may wait through ragdoll')
print('PASS: central fall detection distinguishes animation flags from physical falls')
ragdoll=false;falling=false;airborne=false
e.IsEntityInWater=function()return false end
e.IsPedInAnyVehicle=function()return true end
assert(not animations.isAvailable(1),'Ground actions still reject a seated character')
assert(animations.isAvailable(1,{allowVehicle=true}),'A seated action explicitly opts into the shared physical guards')
ragdoll=true;assert(not animations.isAvailable(1,{allowVehicle=true}),'Seated animation does not bypass ragdoll interruptions')
ragdoll=false
e.IsPedGettingIntoAVehicle=function()return true end
assert(not animations.isAvailable(1,{allowVehicle=true}),'Allowing seated actions alone cannot allow an entry task')
assert(animations.isAvailable(1,{allowVehicle=true,allowVehicleEntry=true}),'Native carjacking explicitly opts into entry task flags')
ragdoll=true;assert(not animations.isAvailable(1,{allowVehicle=true,allowVehicleEntry=true}),'Entry permission preserves physical interruptions')
