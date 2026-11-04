local Runtime=dofile('tests/lua/runtime.lua')
local r=Runtime.new();local e=r.env
r.load('shared/player/vehicle.lua')
local s={owner=true,driver=2,running=false,gas=0,speed=0,writes=0,steering=0,available=true,
 marker={id='push:1',action='push',player=1}}
e.GetVehicleDoorLockStatus=function()return s.lockStatus or 1 end
e.PlayerPedId=function()return 2 end
e.GetVehiclePedIsIn=function()return 20 end
e.GetPedInVehicleSeat=function()return s.driver end
e.GetIsVehicleEngineRunning=function()return s.running end
e.GetControlNormal=function(_,control)return control==76 and (s.brake and 1 or 0) or control==71 and s.gas or 0 end
e.GetDisabledControlNormal=function()return 0 end
e.IsPedAPlayer=function()return true end
e.NetworkGetPlayerIndexFromPed=function(ped)return ped+100 end
e.GetPlayerServerId=function(index)return index+1000 end -- Deliberately distinct from entity handles.
e.GetVehicleThrottleOffset=function()return 0.5 end -- Idle remote estimates cannot override the local driver's controls.
e.Volia.UI={isGameplayInputAvailable=function()return s.available end}
e.NetworkGetEntityFromNetworkId=function(id)return id==10 and 20 or 0 end
e.NetworkGetNetworkIdFromEntity=function()return 10 end
e.DoesEntityExist=function()return true end
e.GetEntityModel=function()return 100 end
e.NetworkHasControlOfEntity=function()return s.owner end
e.Entity=function()return {state={['volia:vehicle:maneuver']=s.marker}}end
e.GetModelDimensions=function()return {x=-1,y=-2,z=-1},{x=1,y=2,z=1}end
e.GetEntitySpeedVector=function()return {y=s.speed}end
e.SetVehicleSteerBias=function(_,v)s.steering=v end
e.SetVehicleSteeringAngle=function()end
e.HasEntityCollidedWithAnything=function()return false end
e.IsEntityInAir=function()return false end
e.GetEntityHeightAboveGround=function()return 0 end
e.IsEntityInWater=function()return false end
e.GetEntityUprightValue=function()return 1 end
e.SetVehicleHandbrake=function(_,held)s.handbrake=held end
e.GetEntitySpeed=function()return math.abs(s.speed)end
e.GetEntityVelocity=function()return{x=0,y=s.speed,z=-0.3}end
e.GetEntityHeading=function()return 0 end
e.SetEntityVelocity=function(_,_,y,z)assert(z==-0.3);s.speed=y;s.writes=s.writes+1 end
r.load('client/features/vehicle/push-physics.lua')
local input={id='push:1',player=1,networkId=10,model=100,direction=1,steering=0,sprinting=false,reverse=false}
r.emit('volia:vehicle:maneuver:push-owner-input',1,input);r.advance(10)
assert(s.writes==0,'A non-server event cannot apply pushing physics')
s.gas=1
r.emit('volia:vehicle:maneuver:push-owner-input',65535,input);r.advance(100)
assert(s.writes>0 and s.speed>0,'Gas with the engine off permits delegated pushing')
s.brake=true
local beforeBrake=s.writes
r.emit('volia:vehicle:maneuver:push-owner-input',65535,input);r.advance(100)
assert(s.writes==beforeBrake and s.handbrake==true,'Driver handbrake blocks external acceleration with the engine off')
s.brake=false
r.emit('volia:vehicle:maneuver:push-owner-input',65535,input);r.advance(50)
assert(s.writes>beforeBrake and s.handbrake==false,'Releasing Space resumes the push without ending the lease')
s.running=true;s.gas=0
r.emit('volia:vehicle:maneuver:push-owner-input',65535,input);r.advance(100)
assert(s.speed>0,'An idling local driver permits pushing despite a non-zero estimated throttle')
s.available=false;s.gas=1
assert(not e.Volia.Vehicle.PushPhysics.driverTakingOver(20),'Typing or blocked gameplay input is not an accelerator action')
s.available=true
local writes=s.writes;r.advance(2)
assert(s.writes==writes,'Physics stops before writing over the accelerating driver')
local signal=false
for _,message in ipairs(r.sent)do if message.event=='volia:vehicle:maneuver:driver-takeover' then signal=true end end
assert(signal,'The actual driver reports a running-engine accelerator press')
s.driver=3;assert(not e.Volia.Vehicle.PushPhysics.driverTakingOver(20),'A remote player idling with non-zero throttle estimate is not treated as pressing gas');s.driver=2
s.driver=3;s.marker.handbrakeDriver={player=1103,held=true}
assert(e.Volia.Vehicle.PushPhysics.driverHandbrake(20),'The owner respects an authenticated remote driver handbrake')
s.driver=4;assert(not e.Volia.Vehicle.PushPhysics.driverHandbrake(20),'Brake state belonging to the previous driver is ignored')
s.driver=2;s.marker.handbrakeDriver=nil

s.gas=0;s.running=false;s.marker={id='push:2',action='push',player=1}
input.id='push:2';r.emit('volia:vehicle:maneuver:push-owner-input',65535,input);r.advance(600)
writes=s.writes;r.advance(100)
assert(s.writes==writes,'Lost input expires instead of accelerating the car indefinitely')
s.marker={id='push:3',action='push',player=1};input.id='push:2'
r.emit('volia:vehicle:maneuver:push-owner-input',65535,input);r.advance(10)
assert(s.writes==writes,'An old lease cannot inject movement into the next push')
input.id='push:3';r.emit('volia:vehicle:maneuver:push-owner-input',65535,input);r.advance(20)
s.owner=false;writes=s.writes;r.advance(5)
assert(s.writes==writes,'Ownership loss stops the former owner from applying physics')
r.emit('onClientResourceStop',0,'volia');r.advance(100)
print('PASS: owner delegation, engine/accelerator conjunction, driver input isolation, lease identity, stale input expiry and ownership loss')

local pose={phase=0.35,at=r.now}
local scope={maintainAnimation=function()end,setPlaybackRate=function(_,rate)assert(rate==0)end,setAnimationProgress=function(_,phase)s.phase=phase end}
s.speed=0;e.Volia.Vehicle.PushPhysics.updatePose(pose,scope,20,1,r.now+100)
assert(s.phase==0.35,'Standing braced does not step in place')
s.speed=1.6;e.Volia.Vehicle.PushPhysics.updatePose(pose,scope,20,1,r.now+200)
local forward=s.phase;assert(forward>0.35,'Actual forward travel advances the gait')
s.speed=-1.6;e.Volia.Vehicle.PushPhysics.updatePose(pose,scope,20,1,r.now+300)
assert(s.phase<forward,'Backward travel reverses the gait while hands keep facing the car')
e.Volia.Vehicle.PushPhysics.updatePose(pose,scope,20,-1,r.now+400)
assert(s.phase>0.35,'Pushing from the front mirrors the gait direction')
s.speed=0;local held=s.phase;e.Volia.Vehicle.PushPhysics.updatePose(pose,scope,20,-1,r.now+500)
assert(s.phase==held,'A blocked or handbraked car holds the braced pose without walking')
print('PASS: brake ownership, standing brace, forward/backward gait and mirrored front pushing')

-- The solver may stop the car without a reliable collision flag/normal.
local velocity={x=0,y=0,z=-0.3}
local writes,rotations=0,0
local contact,normal=false,nil
e.GetEntityVelocity=function()return velocity end
e.GetEntitySpeedVector=function()return {y=velocity.y}end
e.GetEntitySpeed=function()return math.abs(velocity.y)end
e.SetEntityVelocity=function(_,x,y,z)velocity={x=x,y=y,z=z};writes=writes+1 end
e.HasEntityCollidedWithAnything=function()return contact end
e.GetCollisionNormalOfLastHitForEntity=function()return normal end
e.GetEntityRotation=function()return {x=0,y=0,z=0}end
e.SetEntityRotation=function()rotations=rotations+1 end
local physics=e.Volia.Vehicle.PushPhysics
local controller=physics.new(20)
local command={direction=1,steering=1,sprinting=true,reverse=false}
for frame=1,100 do
 velocity={x=0,y=0,z=-0.3} -- Collision solver consumes the previous frame's push.
 physics.step(controller,command,r.now+frame*16)
 assert(velocity.y<=0.500001,'An unreported obstruction cannot store full pushing speed')
end
contact=true;normal={x=0,y=-1,z=0};velocity={x=0,y=0,z=-0.3}
local before=writes;local beforeTurn=rotations
physics.step(controller,command,r.now+1616)
assert(writes==before and rotations==beforeTurn,'Pushing into a contact neither overwrites impact velocity nor rotates through the obstacle')
command.direction=-1
physics.step(controller,command,r.now+1632)
assert(velocity.y<0 and rotations==beforeTurn,'Reversing out of persistent contact remains possible without forcing rotation')
normal={x=-1,y=0,z=0};velocity={x=-0.4,y=0.2,z=-0.3};command.direction=1
physics.step(controller,command,r.now+1648)
assert(velocity.x==-0.4 and velocity.z==-0.3,'A side contact retains lateral and vertical momentum')
assert(rotations==beforeTurn,'Steering cannot directly rotate the body through a side obstacle')
print('PASS: blocked motion cannot store speed, contact prevents forced rotation, reverse escape and lateral collision momentum')

-- Resting friction consumes small per-frame commands. Effort must survive that
-- dead zone instead of resetting to zero at every sample of actual velocity.
contact=false
for _,frameMs in ipairs({7,16,33})do
 for _,direction in ipairs({-1,1})do
  velocity={x=0,y=0,z=-0.3}
  local applied=0
  e.SetEntityVelocity=function(_,x,y,z)
   applied=y
   velocity={x=x,y=math.abs(y)<0.18 and 0 or y*0.999,z=z}
  end
  controller=physics.new(20)
  command={direction=direction,steering=0,sprinting=false,reverse=false}
  for frame=1,math.ceil(1200/frameMs)do
   physics.step(controller,command,r.now+frame*frameMs)
  end
  assert(velocity.y*direction>2,'Resting friction must not prevent starting in either direction at different frame rates')
  assert(math.abs(applied)<=4.8,'Starting effort still respects the pushing speed limit')
 end
end
print('PASS: starts through resting friction forwards and backwards at 30, 60 and 144 FPS')

s.lockStatus=2
local lockedWrites=s.writes
assert(not physics.step(physics.new(20),{direction=1,steering=0,sprinting=false,reverse=false},r.now+20))
assert(s.writes==lockedWrites,'The network owner cannot apply pushing physics to a locked vehicle')
print('PASS: owner physics rejects locked vehicles')
