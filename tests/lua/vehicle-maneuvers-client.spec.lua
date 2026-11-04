-- Placement streams collision before probing a new recovery point.
local Runtime=dofile('tests/lua/runtime.lua')
local r=Runtime.new()
local e=r.env
local s={up=0.3, speed=0, driver=0, attached=false, input=nil, messages={}, requests={}, press={}, held={}, minigame=nil, complete=nil, force=0, rolls=0, cancels=0, steering={}}
local noop=function() end
e.Volia.UI={Contracts={reticles={interaction={maxDistance=3}}}, isScreenActive=function() return true end,
 consumeGameplayControl=function(control) s.consumed=control end,
 consumePausePress=function() s.cancels=s.cancels+1 end,
 blockGameplayControlsWithCamera=function() s.cameraFrames=(s.cameraFrames or 0)+1 end,
 isGameplayInputAvailable=function(token) return s.input==nil or token==s.input end,
 acquireGameplayInput=function(token) if s.input then return nil end;s.input=token;return function() if s.input==token then s.input=nil end end end,
 send=function(m) s.messages[#s.messages+1]=m end,callback=function(name,fn) r.callbacks[name]=fn end,
 requestServer=function(name,data,fn)
  s.requests[#s.requests+1]={name=name,data=data}
  if name=='vehicle-maneuver-begin' then fn({ok=true,sessionId='maneuver:1'})
  elseif name=='vehicle-maneuver-push-ready' and s.deniedPush then fn({ok=true,allowed=false})
  elseif name=='vehicle-maneuver-flip' then s.up=1;if s.dieOnFlip then s.alive=false end;if s.blockOnFlip then s.actionsBlocked=true end;fn({ok=true,relocated=s.flipRelocated==true}) else fn({ok=true}) end
 end}
e.Volia.ContextMenus={activeTarget=function() return 20 end,isTargetInRange=function() return s.near~=false end}
e.Volia.Player.Stance={isActive=function() return false end}
e.Volia.Player.Sprint={canSprint=function() return s.sprintAllowed~=false end}
e.Volia.Animations={isAvailable=function() return s.alive~=false end,acquire=function(_,_,onStop)
 local scope={isActive=function() return true end,load=function() return true end,play=function() return 1000 end,
  maintainAnimation=noop,setPlaybackRate=function(_,rate)s.poseRate=rate end,setAnimationProgress=function(_,phase)s.posePhase=phase end,release=function() if s.releaseFails then error('cleanup test') end;onStop() end}
 return scope
end}
e.Volia.Minigames={start=function(kind,config,done) assert(kind=='timed-action' and config.durationMs==3000 and config.control==nil);s.complete=done;s.minigame='game:1';return s.minigame end,
 cancel=function() s.minigame=nil end}
e.Volia.Cooldowns={notifyBlocked=noop}
e.Volia.Vehicle={}
e.PlayerPedId=function() return 1 end
e.GetPlayerFromServerId=function() return 0 end
e.GetPlayerPed=function() return 1 end
e.IsEntityDead=function() return s.alive==false end
e.IsPedRagdoll=function() return false end
e.IsPedInAnyVehicle=function() return false end
e.DoesEntityExist=function() return true end
e.IsEntityAVehicle=function(vehicle) return vehicle==20 end
e.IsEntityInAir=function() return s.air or false end
e.GetEntityHeightAboveGround=function() return s.height or 0 end
e.GetEntitySpeed=function() return math.abs(s.speed) end
e.GetEntitySpeedVector=function() return {x=0,y=s.speed,z=0} end
e.GetPedInVehicleSeat=function() return s.driver end
e.GetVehiclePedIsIn=function()return 0 end
e.GetVehicleDoorLockStatus=function()return s.lockStatus or 1 end
e.GetIsVehicleEngineRunning=function()return s.engine==true end
e.GetVehicleThrottleOffset=function()return s.throttle or 0 end
e.IsPedAPlayer=function()return false end
e.GetControlNormal=function()return 0 end
e.GetDisabledControlNormal=function()return 0 end
e.HasEntityClearLosToEntity=function() return s.los~=false end
e.GetEntityUprightValue=function() return s.up end
e.GetEntityModel=function() return 123 end
e.IsThisModelACar=function() return s.isCar~=false end
e.NetworkGetNetworkIdFromEntity=function() return 10 end
e.NetworkGetEntityFromNetworkId=function(id) return id==10 and 20 or 0 end
e.NetworkHasControlOfEntity=function() return s.control~=false end
e.NetworkRequestControlOfEntity=noop
e.GetGamePool=function()return {}end
e.GetWaterHeightNoWaves=function()return false end
e.GetEntityCoords=function(entity) return entity==1 and (s.playerPosition or {x=0,y=-2,z=1}) or {x=0,y=0,z=1} end
e.GetModelDimensions=function() return {x=-1,y=-2,z=-1},{x=1,y=2,z=1} end
e.GetOffsetFromEntityInWorldCoords=function(_,x,y,z) return {x=x,y=y,z=z+1} end
e.GetOffsetFromEntityGivenWorldCoords=function(_,x,y,z) return {x=x,y=y,z=z-1} end
e.TaskGoStraightToCoord=noop
e.GetEntityHeading=function() return s.heading or 0 end
e.GetEntityRotation=function() return {x=12,y=3,z=s.heading or 0} end
e.SetEntityRotation=function(entity,x,y,z) if entity==20 then s.heading=z;s.pitch=x;s.roll=y end end
e.GetEntityVelocity=function() return {x=0,y=s.speed,z=-0.4} end
e.Entity=function() return {state={['volia:vehicle:maneuver']=s.placementActive~=false and {id=s.placementSession or 'test',player=1,action='flip'} or nil}} end
e.SetEntityCoordsNoOffset=function(entity,x,y,z) if entity==20 then s.relocations=(s.relocations or 0)+1;s.placedZ=z;s.placedX=x;s.placedY=y else s.pedX=x;s.pedY=y;s.pedZ=z end end
e.ActivatePhysics=function(entity) assert(entity==20);s.physicsAwake=true end
e.SetEntityHeading=function(entity,heading) if entity==20 then s.heading=heading end end
e.GetHeadingFromVector_2d=function() return 0 end
e.ClearPedTasks=noop
e.TaskTurnPedToFaceEntity=noop
e.DoesAnimDictExist=function() return true end
e.IsEntityPlayingAnim=function() return s.animation~=false end
e.IsEntityInWater=function() return s.water or false end
e.GetEntitySubmergedLevel=function()return s.submerged or 0.8 end
e.IsVehicleOnAllWheels=function() return not s.noWheelContact and (s.allWheels or s.groundedSession==(s.placementSession or 'test')) end
e.SetVehicleOnGroundProperly=function() s.placements=(s.placements or 0)+1;s.groundedSession=s.placementSession or 'test';s.up=1;return not s.groundFailure end
e.GetNthClosestVehicleNodeWithHeading=function()return false end
e.GetEntityCollisionDisabled=function() return s.collisionDisabled or false end
e.SetEntityCollision=function(_,enabled) s.collisionDisabled=not enabled end
e.SetEntityNoCollisionEntity=function(ped,vehicle,frame)assert(ped==1 and vehicle==20 and frame==true);s.pairIgnored=true end
e.AttachEntityToEntity=function(_,_,_,_,y,_,_,_,rotation) s.attached=true;s.collisionDisabled=true;s.attachedY=y;s.attachRotation=rotation end
e.IsEntityAttachedToEntity=function() return s.attached end
e.DetachEntity=function() s.attached=false end
e.DisableAllControlActions=noop
e.IsDisabledControlJustPressed=function(_,control) local value=s.press[control];s.press[control]=false;return value end
e.IsControlPressed=function(_,control) return s.enabledHeld and s.enabledHeld[control] or false end
e.GetVehicleHandbrake=function() return s.driver==0 or s.driverBrake==true end
e.SetVehicleHandbrake=function(_,value) s.handbrake=value end
e.HasEntityCollidedWithAnything=function() return s.collided or false end
 e.GetCollisionNormalOfLastHitForEntity=function()
 local heading=math.rad(s.heading or 0)
 return s.contactNormal or {x=math.sin(heading)*(s.wall or 0),y=-math.cos(heading)*(s.wall or 0),z=0}
 end
e.IsDisabledControlPressed=function(_,control) return s.held[control] or false end
e.GetControlInstructionalButton=function(_,control) return 't_'..control end
e.ApplyForceToEntityCenterOfMass=function() s.force=s.force+1 end
e.SetEntityVelocity=function(entity,x,y,z)
 if entity==1 then s.pedVelocity={x=x,y=y,z=z};return end
 if x==0 and y==0 and z==0 then assert(not s.attached,'Only wheel recovery resets gravity velocity');s.speed=0;return end
 assert(z==-0.4,'Terrain/gravity velocity must be preserved')
 local heading=math.rad(s.heading or 0)
 local speed=-math.sin(heading)*x+math.cos(heading)*y
 assert(math.abs(speed)<=7.20001);s.speed=speed*(s.drag or 1);s.commanded=speed;s.rolls=s.rolls+1
 if s.wall and speed*s.wall>0 then s.speed=0 end -- Small steps away from contact remain free.
end
e.SetVehicleSteerBias=function(_,value) s.steering[#s.steering+1]=value end
e.SetVehicleSteeringAngle=function(_,value) s.wheelAngle=value end
e.RequestCollisionAtCoord=function()end
e.StartShapeTestCapsule=function(x,y) s.exitX=x;s.exitY=y;return 1 end
e.StartShapeTestLosProbe=function(_,_,z,_,endY,endZ,flags)
 if flags==17 and z==endZ then s.pathY=endY;return 5 end
 return z==endZ and 2 or 3
end
s.boxes={}
e.StartShapeTestBox=function(x,y,z,_,_,_,_,_,_,_,flags)
 local id=100+#s.boxes+1;s.boxes[#s.boxes+1]={x=x,y=y,z=z,flags=flags};return id
end
e.GetShapeTestResult=function(probe)
 if s.exitPending and (probe==1 or probe==3) then return 1 end
 if probe==1 then return 2,s.exitAllBlocked or (s.exitWall and s.exitY < -2.5) or false end
 if probe==5 then return 2,(s.exitPathWall and s.pathY < -2.5) or false end
 if probe==3 then return 2,not s.noGround,{x=0,y=0,z=0},{x=0,y=0,z=1} end
 local box=s.boxes[probe-100]
 if box and box.flags==2 then return 2,false end
 if box then return 2,s.blocked or (s.blockedNear and box.x*box.x+box.y*box.y<s.blockedNear*s.blockedNear) or (s.clearAbove and box.z<s.clearAbove) or false end
 if probe==2 then return 2,true,{x=0,y=s.rear or -1.8,z=1},nil,20 end
 return 2,s.obstructed or false
end
r.load('shared/player/vehicle.lua')
r.load('client/features/vehicle/push-physics.lua');r.load('client/features/vehicle/placement.lua');r.load('client/features/vehicle/maneuvers.lua')
r.emit('volia:vehicle:maneuver:place-on-ground',0,10,123,'test')
assert(not s.placements, 'Local events cannot trigger placement')
s.up=1;s.height=0.8
r.emit('volia:vehicle:maneuver:place-on-ground',65535,10,123,'test');r.advance(250)
assert(s.placements==1, 'The owner places a nearby upright automobile on the ground')
-- Retries of a completed command only acknowledge it; they never move the car again.
s.allWheels=true
r.emit('volia:vehicle:maneuver:place-on-ground',65535,10,123,'test');r.advance(250)
assert(s.placements==1 and r.sent[#r.sent].args[3]==true,'A lost acknowledgement can be retried without repeating placement')
s.placementSession='preflight'
r.emit('volia:vehicle:maneuver:place-on-ground',65535,10,123,'preflight');r.advance(250)
assert(s.placements==1 and r.sent[#r.sent].args[3]==false,'A new command for a car on its wheels must fail before moving it')
local wheelNative=e.IsVehicleOnAllWheels
e.IsVehicleOnAllWheels=nil
r.emit('volia:vehicle:maneuver:place-on-ground',65535,10,123,'preflight');r.advance(250)
assert(s.placements==1 and r.sent[#r.sent].args[3]==false,'Unknown wheel contact must not allow an upright car to be moved')
e.IsVehicleOnAllWheels=wheelNative
local placedBeforeOwnerRetry=s.placements
s.placementSession='owner-retry'
r.emit('volia:vehicle:maneuver:place-on-ground',65535,10,123,'owner-retry',{x=0,y=0,z=0});r.advance(250)
assert(s.placements==placedBeforeOwnerRetry,'A new owner must not place an already recovered vehicle again')
local retryAck=r.sent[#r.sent]
assert(retryAck.event=='volia:vehicle:maneuver:placed' and retryAck.args[3]==true,'A new owner acknowledges an already recovered vehicle')
s.placementSession='preflight';s.allWheels=false
s.control=false;r.emit('volia:vehicle:maneuver:place-on-ground',65535,10,123,'preflight');r.advance(250);s.control=true
s.water=true;r.emit('volia:vehicle:maneuver:place-on-ground',65535,10,123,'preflight');r.advance(250);s.water=false
r.emit('volia:vehicle:maneuver:place-on-ground',65535,10,456,'preflight');r.advance(250)
assert(s.placements==1,'Wrong owner, water and reused identities do not trigger placement')
s.placementSession='unsupported';s.noWheelContact=true
r.emit('volia:vehicle:maneuver:place-on-ground',65535,10,123,'unsupported');r.advance(1000)
assert(r.sent[#r.sent].args[3]==false and r.sent[#r.sent].args[4]=='wheel_support',
 'An upright vehicle without all-wheel contact must not be acknowledged as recovered')
s.noWheelContact=false;s.placementSession='ground-failure';s.groundFailure=true
r.emit('volia:vehicle:maneuver:place-on-ground',65535,10,123,'ground-failure');r.advance(250)
assert(r.sent[#r.sent].event=='volia:vehicle:maneuver:placed' and r.sent[#r.sent].args[3]==true
 and r.sent[#r.sent].args[4]==nil,
 'Confirmed wheel contact reports success to the server even when the native returned false')
s.groundFailure=false;s.groundedSession=nil;s.placementActive=false;s.up=0.3;s.height=0
local function start(action)
 local result
 r.callbacks['vehicle-maneuver-start']({action=action,networkId=10},function(value) result=value end)
 assert(result and result.ok);r.advance(5)
end
local options=e.Volia.Vehicle.Maneuvers.options(20)
assert(options.flip and not options.push,'An overturned car exposes flip only')
s.water=true;s.submerged=0.1
assert(e.Volia.Vehicle.Maneuvers.options(20).flip,'An overturned car touching shallow shoreline water exposes flip')
s.submerged=0.8
assert(not e.Volia.Vehicle.Maneuvers.options(20).flip,'Deeply submerged vehicles remain ineligible')
s.submerged=0/0
assert(not e.Volia.Vehicle.Maneuvers.options(20).flip,'Unknown immersion cannot authorize recovery')
s.submerged=nil;s.water=false
s.driver=2;assert(e.Volia.Vehicle.Maneuvers.options(20).flip,'Occupied vehicles can be flipped');s.driver=0
s.air=true;s.height=0.8;assert(e.Volia.Vehicle.Maneuvers.options(20).flip,'A car resting upside down remains eligible even if reported airborne')
s.height=10;assert(not e.Volia.Vehicle.Maneuvers.options(20).flip,'Airborne vehicles cannot be righted');s.air=false;s.height=0
start('flip');assert(s.minigame and s.complete,'Flipping starts the registered minigame')
s.complete('success');r.advance(10)
local flipped=false
for _,request in ipairs(s.requests) do if request.name=='vehicle-maneuver-flip' then flipped=true end end
assert(flipped and s.up==1,'Successful minigame and clearance request the server flip')
s.up=0.3;s.flipRelocated=true;s.pedX=nil;s.pedY=nil
start('flip');s.complete('success');r.advance(20)
assert(s.pedX~=nil and s.pedY~=nil and s.pedZ==1,'A relocated flip settles the local actor in a tested clear position beside the vehicle')
s.up=0.3;s.dieOnFlip=true;s.pedX=nil
start('flip');s.complete('success');r.advance(20)
assert(s.pedX==nil and not s.input,'A character killed before relocation is never teleported or left with an input lease')
s.dieOnFlip=false;s.alive=true;s.up=0.3;s.pedX=nil
 e.Volia.Player.Actions={allows=function()return not s.actionsBlocked end};s.blockOnFlip=true
start('flip');s.complete('success');r.advance(20)
assert(s.pedX==nil and not s.input,'A newly incapacitated character is not moved by completion of an older flip')
e.Volia.Player.Actions=nil;s.actionsBlocked=false;s.blockOnFlip=false;s.flipRelocated=false
s.up=0.3;s.obstructed=true;s.requests={};s.complete=nil
start('flip');s.complete('success');r.advance(10)
local repeated=false
for _,request in ipairs(s.requests) do if request.name=='vehicle-maneuver-flip' then repeated=true end end
assert(repeated,'A nearby obstacle does not prevent an authorized flip')
s.obstructed=false;s.up=1;s.allWheels=true;s.requests={};s.minigame=nil
options=e.Volia.Vehicle.Maneuvers.options(20);assert(options.push and not options.flip,'An upright car on all wheels only exposes push')
s.lockStatus=2;assert(not e.Volia.Vehicle.Maneuvers.options(20).push,'Locked vehicles hide the push action')
s.lockStatus=1
start('push');assert(s.attached and s.input)
s.lockStatus=2;r.advance(5)
assert(not s.attached and not s.input and not s.collisionDisabled,'Locking stops pushing and releases attachment, controls and collision')
s.lockStatus=1;s.speed=0;s.held={};s.press={}

s.playerPosition={x=0,y=2,z=1};assert(e.Volia.Vehicle.Maneuvers.options(20).push,'Push is available in front of the car')
s.playerPosition={x=2.5,y=0,z=1};assert(not e.Volia.Vehicle.Maneuvers.options(20).push,'Push is hidden beside the car')
s.playerPosition=nil;assert(e.Volia.Vehicle.Maneuvers.options(20).push,'Push is available behind the car')
s.up=0.98;assert(not e.Volia.Vehicle.Maneuvers.options(20).flip,'A car resting on its wheels on a slope needs no flip');s.up=1
s.allWheels=false;assert(e.Volia.Vehicle.Maneuvers.options(20).flip,'A car not resting on all wheels can be righted');s.allWheels=true
s.air=true;s.height=0.8;assert(e.Volia.Vehicle.Maneuvers.options(20).push,'A stationary car close to the ground can be pushed')
s.height=10;assert(not e.Volia.Vehicle.Maneuvers.options(20).push,'An airborne car cannot be pushed');s.air=false;s.height=0
s.isCar=false;assert(not e.Volia.Vehicle.Maneuvers.options(20).push);s.isCar=true
s.deniedPush=true
local beforeDenied=#s.messages
start('push');r.advance(2)
assert(not s.attached and not s.input, 'A denied push releases the animation and input')
for index=beforeDenied+1,#s.messages do
 assert(s.messages[index].type~='ui:notification', 'TRY outcome must not be duplicated by a toast')
end
s.deniedPush=false
start('push');assert(s.attached and s.input and s.cameraFrames>0,'Push owns gameplay input while leaving camera controls available')
assert(not s.collisionDisabled and s.pairIgnored,'Pushing retains world collision')
assert(math.abs(s.attachedY - (-2.6))<0.001,'Placement uses the measured rear surface with room for the animation')
s.held[32]=true;r.advance(300);assert(s.speed>0.5 and s.rolls>0,'Forward input accelerates the car')
local normalSpeed=s.speed;s.held[21]=true;r.advance(100)
assert(s.speed>normalSpeed+0.4,'Sprint accelerates faster while it is allowed')
s.held[21]=false
s.held[34]=true;r.advance(30);assert(s.steering[#s.steering]>0,'Left input steers the wheels left')
assert(s.pitch==12 and s.roll==3,'Steering must preserve the terrain slope')
assert(s.heading>0 and s.wheelAngle>0,'Left input turns the vehicle and wheels')
s.held[34]=false;s.held[35]=true;r.advance(100);assert(s.steering[#s.steering]<0,'Right input steers the wheels right')
assert(s.wheelAngle<0,'Right input turns the vehicle and wheels in the opposite direction')
s.held[35]=false
s.drag=0.9999;r.advance(2500) -- Roughly 10% drag per second at the fixture's 1 ms frames.
assert(s.commanded>4.7,'Normal speed ramps up despite per-frame drag')
s.enabledHeld={[21]=true};r.advance(1000)
assert(s.commanded>7.1 and s.handbrake==false,'Enabled sprint input reaches sprint speed despite drag')
s.sprintAllowed=false;r.advance(1200)
assert(s.commanded<=4.8,'The central sprint policy lowers the target to walking push speed')
s.sprintAllowed=true;s.enabledHeld=nil
s.speed=0;r.advance(1);s.collided=true;s.speed=0;r.advance(1)
assert(s.commanded<0.1,'A collision clears stored acceleration')
s.collided=false;s.drag=nil
s.held[32]=false;local releasedRolls=s.rolls;r.advance(50)
assert(s.rolls==releasedRolls,'Releasing movement leaves vehicle momentum to physics')
s.held[33]=true;r.advance(1500)
assert(s.commanded < -2.3,'S moves backward at a reduced speed')
s.held[21]=true;r.advance(800)
assert(s.commanded < -3.5,'Sprint also accelerates backward movement')
s.held[33]=false;s.held[21]=false
s.press[322]=true;r.advance(2)
assert(not s.attached and not s.input and not s.collisionDisabled and s.cancels==1,'Escape restores owned collision, detaches, releases input and consumes the pause press')
local ended=false
for _,request in ipairs(s.requests) do if request.name=='vehicle-maneuver-end' then ended=true end end
assert(ended,'Cancellation releases the server lease')
s.up=0.3;s.speed=0;s.requests={};s.minigame=nil;s.animation=false
start('flip');r.advance(1600)
assert(not s.input and not s.minigame,'A missing animation releases input without starting the minigame')
for _,request in ipairs(s.requests) do assert(request.name~='vehicle-maneuver-flip','A missing animation must not rotate the vehicle') end
s.animation=true;s.requests={};s.minigame=nil
start('flip');assert(s.minigame);s.near=false;r.advance(5)
assert(not s.input and not s.minigame,'Moving out of range cancels the interaction')
for _,request in ipairs(s.requests) do assert(request.name~='vehicle-maneuver-flip','Moving away must not rotate the vehicle') end
s.near=true;s.up=1;s.speed=0;s.requests={};s.minigame=nil;s.rear=-1.4
start('push');assert(s.attached and math.abs(s.attachedY-(-2.2))<0.001,'A different rear surface adjusts the position')
s.driver=2;local beforeDriver=#s.steering;local rollsBefore=s.rolls;r.advance(5)
assert(s.attached and s.input,'A seated driver does not interrupt the push')
s.engine=false;s.throttle=1;r.advance(5);assert(s.attached,'Gas with the engine off does not interrupt')
s.engine=true;s.throttle=0;r.advance(5);assert(s.attached,'An idling driver does not interrupt')
s.throttle=1;r.advance(5);assert(not s.attached and not s.input,'Gas with a running engine interrupts the push')
s.engine=false;s.throttle=0
s.driver=0;s.control=true;s.speed=0;s.up=1;s.held={};s.press={}
start('push');s.driver=2;s.control=false;r.advance(60)
assert(s.attached and s.input,'Ownership transfer to a seated driver does not detach the pusher')
local relayed=false
for _,message in ipairs(r.sent)do if message.event=='volia:vehicle:maneuver:push-input' then relayed=true end end
assert(relayed,'Input is sent to the current network owner while the pusher lacks control')
s.engine=true;s.throttle=1;r.advance(5);assert(not s.attached,'Driver acceleration also stops a delegated push')
s.engine=false;s.throttle=0;s.control=true;s.driver=0
print('PASS: maneuver visibility, minigame, obstruction, server flip, push force and cleanup')
for _,reason in ipairs({'control','water','airborne','death','speed','impact'}) do
 s.driver=0;s.control=true;s.water=false;s.air=false;s.height=0;s.alive=true;s.up=1;s.speed=0;s.collided=false
 start('push');assert(s.attached)
 if reason=='control' then s.control=false
 elseif reason=='water' then s.water=true
 elseif reason=='airborne' then s.air=true;s.height=3
 elseif reason=='death' then s.alive=false
 elseif reason=='impact' then s.collided=true;s.speed=4
 else s.speed=12 end
 local rolls=s.rolls
 r.advance(5)
 assert(not s.attached and not s.input and not s.collisionDisabled,'Automatic stop restores the character: '..reason)
 assert(s.rolls==rolls,'Automatic stop does not change vehicle momentum: '..reason)
end
print('PASS: automatic push cancellation on ownership loss, water, airborne vehicle, death and excess speed')

s.driver=0;s.control=true;s.water=false;s.air=false;s.height=0;s.alive=true;s.up=1;s.speed=0;s.collided=false
s.collided=false
s.held[23]=true;s.press[23]=true
start('push');assert(s.attached,'Opening press must not immediately cancel pushing')
s.press[23]=false;s.held[23]=false;r.advance(2)
s.held[23]=true;s.press[23]=true;r.advance(2)
assert(not s.attached and not s.input and s.consumed==23,'Fresh Enter Vehicle press stops pushing and is consumed before menus can reopen')

s.held[23]=false;s.press[23]=false;s.speed=0;s.playerPosition=nil;s.pedZ=nil
start('push')
s.playerPosition={x=0,y=-2.6,z=1.5}
s.press[23]=true;r.advance(5)
assert(s.pedZ==1 and not s.collisionDisabled,'Cancellation settles a suspended character on the nearby ground and restores collision')

-- Keep a clear release position; move toward the car only when the body or path is obstructed.
s.press[23]=false;s.speed=0;s.playerPosition=nil
start('push');s.playerPosition={x=0,y=-2.6,z=1};s.pedX=nil;s.pedY=nil;s.pedZ=nil
s.press[23]=true;r.advance(5)
assert(s.pedX==nil and s.pedY==nil and s.pedZ==nil,'A free current position is kept without teleporting')
for _,obstruction in ipairs({'exitWall','exitPathWall'}) do
 s.press[23]=false;s.speed=0;s.playerPosition=nil
 start('push');s.playerPosition={x=0,y=-2.6,z=1};s[obstruction]=true;s.pedY=nil
 s.press[23]=true;r.advance(5)
 assert(s.pedY and s.pedY > -2.6 and not s.collisionDisabled and not s.input,
  'A blocked body or a position beyond a wall is moved closer to the car before restoring collision: '..obstruction)
 s[obstruction]=false
end

-- Collision reading failures still leave a normally collidable character after cancellation.
s.held[23]=false;s.press[23]=false;s.speed=0;s.playerPosition=nil
local collisionNative=e.GetEntityCollisionDisabled
e.GetEntityCollisionDisabled=nil
start('push');s.press[23]=true;r.advance(5)
assert(not s.attached and not s.collisionDisabled,'Missing collision getter must not strand the character without collision')
e.GetEntityCollisionDisabled=collisionNative
s.collisionDisabled=true;s.press[23]=false;s.speed=0
start('push');s.press[23]=true;r.advance(5)
assert(not s.attached and s.collisionDisabled,'An existing collision restriction is preserved')
s.collisionDisabled=false;s.press[23]=false;s.speed=0;s.playerPosition={x=0,y=-4,z=1}
e.TaskGoStraightToCoord=function() s.walking=true end
e.ClearPedTasks=function() s.walking=false end
start('push');assert(s.walking and not s.attached,'The character is still approaching the rear')
r.emit('volia:vehicle:maneuver:cancel',65535,'maneuver:1')
assert(not s.walking and not s.input,'Server cancellation immediately stops the owned approach task')

-- The same controller handles both ends, in the character's facing direction.
s.exitPending=false;s.exitAllBlocked=false;s.exitWall=false;s.exitPathWall=false
s.alive=true;s.control=true;s.driver=0;s.water=false;s.air=false;s.height=0;s.up=1;s.speed=0;s.collided=false
s.playerPosition={x=0,y=2.2,z=1};s.rear=1.8;s.held={};s.press={};s.deniedPush=false
start('push');assert(s.attached and math.abs(s.attachedY-2.6)<0.001 and s.attachRotation==180,'Front placement mirrors the rear and faces the body')
s.held[32]=true;r.advance(400)
assert(s.commanded < -0.8,'W pushes the vehicle backward from the front')
s.held[21]=true;r.advance(1200);assert(s.commanded < -6.5,'Front pushing keeps full sprint acceleration')
s.held[34]=true;r.advance(100);assert(s.wheelAngle<0,'Front steering follows the character facing direction')
s.driver=2;r.advance(5);assert(s.attached,'A driver can sit during front pushing')
s.engine=true;s.throttle=1;r.advance(5);assert(not s.attached and not s.input,'Driver acceleration cancels front pushing');s.engine=false;s.throttle=0
s.driver=0;s.speed=0;s.playerPosition=nil;s.rear=nil;s.held={};s.press={}


for _,side in ipairs({1,-1}) do
 for _,wall in ipairs({1,-1}) do
  s.driver=0;s.speed=0;s.up=1;s.held={};s.press={};s.collided=false;s.wall=nil
  if side==1 then s.playerPosition=nil;s.rear=nil else s.playerPosition={x=0,y=2.2,z=1};s.rear=1.8 end
  start('push');assert(s.attached)
  s.wall=wall;s.collided=true
  local toward=wall*side==1 and 32 or 33
  local away=toward==32 and 33 or 32
  s.held[toward]=true;r.advance(300);assert(s.speed==0,'Obstacle stops movement into it')
  s.held[toward]=false;s.held[away]=true;r.advance(500)
  assert(s.commanded*wall < -0.5 and s.speed*wall < -0.5,'Can accelerate away from persistent contact from either end')
  s.wall=nil;s.collided=false;s.press[23]=true;r.advance(5);assert(not s.attached)
 end
end
s.speed=0;s.held={};s.press={};s.playerPosition=nil;s.rear=nil

s.speed=0;s.held={};s.press={};s.playerPosition=nil;s.collided=false
start('push');s.collided=true;s.contactNormal={x=0,y=-0.3,z=0.95};s.held[32]=true;r.advance(400)
assert(s.speed>0.8,'Ground contact on a slope does not suppress acceleration')
s.contactNormal=nil;s.collided=false;s.press[23]=true;r.advance(5)
s.speed=0;s.held={};s.press={}
-- The owner must allow the same shoreline case that the menu allows.
s.alive=true;s.control=true;s.driver=0;s.up=0.3;s.speed=0;s.height=0;s.water=true;s.submerged=0.1
s.blockedNear=nil;s.clearAbove=nil;s.placementActive=true;s.placementSession='shoreline'
local beforeShore=s.placements
r.emit('volia:vehicle:maneuver:place-on-ground',65535,10,123,'shoreline');r.advance(350)
assert(s.placements==beforeShore+1,'Shallow water does not invalidate an owner placement onto a verified dry surface')
s.water=false;s.submerged=nil
s.up=1;s.exitPending=false
s.held[23]=false;s.press[23]=false;s.speed=0;s.playerPosition=nil;s.releaseFails=true
start('push');s.exitPending=true;s.press[23]=true;r.advance(1)
assert(s.attached and s.input and not s.collisionDisabled and s.pairIgnored,'A pending release retains world collision and ignores only the pushed car')
r.emit('onClientResourceStop',0,'volia');r.advance(1)
assert(not s.input and not s.attached and not s.collisionDisabled,'Resource stop releases controls and collision even if animation cleanup fails')
local last=s.requests[#s.requests]
assert(last.name=='vehicle-maneuver-end','Cleanup failure must not strand the server lease')
