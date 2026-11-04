-- The network owner applies physics; the pushing player owns input and animation.
local Vehicle=Volia.Vehicle
local Physics={}
Vehicle.PushPhysics=Physics
local function yes(value)return value==true or value==1 end
function Physics.driverTakingOver(vehicle)
 local driver=GetPedInVehicleSeat(vehicle,-1)
 if not driver or driver==0 or not yes(GetIsVehicleEngineRunning(vehicle)) then return false end
 if driver==PlayerPedId() then
  if not Volia.UI.isGameplayInputAvailable() then return false end
  return GetControlNormal(0,71)>0.05 or GetDisabledControlNormal(0,71)>0.05
 end
 -- A remote player's real accelerator is reported by that player's client.
 -- Estimated throttle can be non-zero during idle/startup. NPCs have no such client.
 if yes(IsPedAPlayer(driver)) then return false end
 return GetVehicleThrottleOffset(vehicle)>0.05
end
function Physics.driverHandbrake(vehicle)
 local driver=GetPedInVehicleSeat(vehicle,-1)
 if not driver or driver==0 then return false end
 if driver==PlayerPedId() then
  return Volia.UI.isGameplayInputAvailable() and (GetControlNormal(0,76)>0.05 or GetDisabledControlNormal(0,76)>0.05)
 end
 if yes(IsPedAPlayer(driver)) then
  local marker=Entity(vehicle).state['volia:vehicle:maneuver']
  local brake=type(marker)=='table' and marker.handbrakeDriver or nil
  local index=NetworkGetPlayerIndexFromPed(driver)
  return type(brake)=='table' and index~=-1 and brake.player==GetPlayerServerId(index) and brake.held==true
 end
 return yes(GetVehicleHandbrake(vehicle))
end
function Physics.new(vehicle)
 local minimum,maximum=GetModelDimensions(GetEntityModel(vehicle))
 return {vehicle=vehicle,previous=GetGameTimer(),commandedSpeed=GetEntitySpeedVector(vehicle,true).y,
  steering=0,previousDirection=0,wasColliding=false,wheelbase=math.max(2.0,(maximum.y-minimum.y)*0.6)}
end
function Physics.step(state,input,now)
 local vehicle=state.vehicle
 if not Vehicle.isUnlocked(vehicle) or Physics.driverTakingOver(vehicle) then return false end
 local frame=math.min(0.1,Volia.Clock.elapsed(state.previous,now)/1000)
 state.previous=now
 if Physics.driverHandbrake(vehicle) then
  SetVehicleHandbrake(vehicle,true)
  state.brakingApplied=true
  state.commandedSpeed=0;state.previousDirection=0;state.wasColliding=false
  return true
 end
 if state.brakingApplied then SetVehicleHandbrake(vehicle,false);state.brakingApplied=false end
 local direction=input.direction
 local step=frame*Vehicle.pushSteeringRate
 state.steering=state.steering+math.max(-step,math.min(step,input.steering-state.steering))
 SetVehicleSteerBias(vehicle,state.steering)
 SetVehicleSteeringAngle(vehicle,state.steering*Vehicle.pushSteeringAngle)
 local colliding=yes(HasEntityCollidedWithAnything(vehicle))
 local newCollision=colliding and not state.wasColliding
 state.wasColliding=colliding
 if direction~=0 and not yes(IsEntityInAir(vehicle)) then
  SetVehicleHandbrake(vehicle,false)
  local targetSpeed=(input.sprinting and Vehicle.pushSprintSpeed or Vehicle.pushSpeed)*direction
  if input.reverse then targetSpeed=targetSpeed*0.5 end
  local acceleration=input.sprinting and Vehicle.pushSprintAcceleration or Vehicle.pushAcceleration
  local forwardSpeed=GetEntitySpeedVector(vehicle,true).y
  -- Retain enough effort across frames to overcome resting friction. Bound it
  -- against actual motion so a blocked car cannot store full pushing speed.
  if newCollision or direction~=state.previousDirection then state.commandedSpeed=forwardSpeed end
  state.previousDirection=direction
  state.commandedSpeed=math.max(forwardSpeed-0.5,math.min(forwardSpeed+0.5,state.commandedSpeed))
  if colliding then
   local ok,normal=pcall(GetCollisionNormalOfLastHitForEntity,vehicle)
   if ok and normal and type(normal.x)=='number' and type(normal.y)=='number' and type(normal.z)=='number' and math.abs(normal.z)<0.5 then
    local heading=math.rad(GetEntityHeading(vehicle))
    if (-math.sin(heading)*normal.x+math.cos(heading)*normal.y)*direction < -0.1 then
     state.commandedSpeed=forwardSpeed
     return true -- Keep contact physics; reversing away is still allowed.
    end
   end
  end
  state.commandedSpeed=state.commandedSpeed+math.max(-acceleration*frame,math.min(acceleration*frame,targetSpeed-state.commandedSpeed))
  state.commandedSpeed=math.max(forwardSpeed-0.5,math.min(forwardSpeed+0.5,state.commandedSpeed))
  if not colliding and math.abs(state.steering)>0.01 and GetEntitySpeed(vehicle)>0.1 then
   local turn=math.deg(forwardSpeed/state.wheelbase*math.tan(math.rad(state.steering*Vehicle.pushSteeringAngle)))*frame
   local maxTurn=Vehicle.pushTurnRate*frame
   local rotation=GetEntityRotation(vehicle,2)
   SetEntityRotation(vehicle,rotation.x,rotation.y,rotation.z+math.max(-maxTurn,math.min(maxTurn,turn)),2,true)
  end
  local velocity=GetEntityVelocity(vehicle)
  local heading=math.rad(GetEntityHeading(vehicle))
  local delta=state.commandedSpeed-forwardSpeed
  -- Add only the pushing impulse; preserve sideways motion from terrain/contact.
  SetEntityVelocity(vehicle,velocity.x-math.sin(heading)*delta,velocity.y+math.cos(heading)*delta,velocity.z)
 else state.commandedSpeed=GetEntitySpeedVector(vehicle,true).y;state.previousDirection=0 end
 return true
end
-- Play a gait in either direction using observed motion, with a held braced pose at rest.
function Physics.updatePose(pose,scope,vehicle,pushDirection,now)
 local elapsed=math.min(0.1,Volia.Clock.elapsed(pose.at,now)/1000)
 pose.at=now
 local speed=GetEntitySpeedVector(vehicle,true).y*pushDirection
 if math.abs(speed)>0.08 then
  -- Phase is measured in whole animation loops, not native playback speed.
  -- Keep the braced pushing gait below one loop per second even at sprint speed.
  local cadence=math.max(-0.65,math.min(0.65,speed/6.0))
  pose.phase=(pose.phase+cadence*elapsed)%1.0
 end
 scope:maintainAnimation()
 scope:setPlaybackRate(0.0)
 scope:setAnimationProgress(pose.phase)
end
local jobs={}
local stopped=false
local function owns(job)
 local vehicle=job.vehicle
 if not DoesEntityExist(vehicle) or GetEntityModel(vehicle)~=job.model or NetworkGetNetworkIdFromEntity(vehicle)~=job.networkId
  or not yes(NetworkHasControlOfEntity(vehicle)) then return false end
 return true
end
local function current(job)
 if stopped or not owns(job) then return false end
 local marker=Entity(job.vehicle).state['volia:vehicle:maneuver']
 return type(marker)=='table' and marker.id==job.id and marker.action=='push' and marker.player==job.player
end
local function reset(job)
 if not owns(job) or Physics.driverTakingOver(job.vehicle) then return end
 local marker=Entity(job.vehicle).state['volia:vehicle:maneuver']
 if marker and marker.id~=job.id then return end
 SetVehicleSteerBias(job.vehicle,0.0);SetVehicleSteeringAngle(job.vehicle,0.0)
end
RegisterNetEvent('volia:vehicle:maneuver:push-owner-input',function(data)
 if source~=65535 and source~='65535' or type(data)~='table' or type(data.networkId)~='number'
  or type(data.model)~='number' or type(data.id)~='string' or type(data.player)~='number'
  or (data.direction~=-1 and data.direction~=0 and data.direction~=1)
  or (data.steering~=-1 and data.steering~=0 and data.steering~=1)
  or type(data.sprinting)~='boolean' or type(data.reverse)~='boolean' then return end
 local vehicle=NetworkGetEntityFromNetworkId(data.networkId)
 local job={vehicle=vehicle,model=data.model,networkId=data.networkId,id=data.id,player=data.player}
 if not vehicle or vehicle==0 or not current(job) then return end
 local existing=jobs[vehicle]
 if existing and existing.id==job.id then existing.input=data;existing.at=GetGameTimer();return end
 if existing then jobs[vehicle]=nil end
 job.input=data;job.at=GetGameTimer();job.physics=Physics.new(vehicle);jobs[vehicle]=job
 CreateThread(function()
  while jobs[vehicle]==job and current(job) and Volia.Clock.elapsed(job.at)<500 do
   if GetEntityUprightValue(vehicle)<0.75 or yes(IsEntityInWater(vehicle)) or GetEntitySpeed(vehicle)>Vehicle.pushSprintSpeed+1.2
    or (yes(IsEntityInAir(vehicle)) and GetEntityHeightAboveGround(vehicle)>1.5) then break end
   if not Physics.step(job.physics,job.input,GetGameTimer()) then break end
   Wait(0)
  end
  if jobs[vehicle]==job then jobs[vehicle]=nil end
  reset(job)
 end)
end)
-- Only the actual driver's controls can signal takeover; the pusher's W is unrelated.
CreateThread(function()
 local lastId,lastSent,brakeId,brakeHeld,brakeSent
 while not stopped do
  local ped=PlayerPedId()
  local vehicle=GetVehiclePedIsIn(ped,false)
  local marker=vehicle~=0 and Entity(vehicle).state['volia:vehicle:maneuver'] or nil
  if type(marker)=='table' and marker.action=='push' and GetPedInVehicleSeat(vehicle,-1)==ped then
   local held=Physics.driverHandbrake(vehicle)
   if brakeId~=marker.id or brakeHeld~=held or not brakeSent or Volia.Clock.elapsed(brakeSent)>=500 then
    brakeId,brakeHeld,brakeSent=marker.id,held,GetGameTimer()
    TriggerServerEvent('volia:vehicle:maneuver:driver-handbrake',NetworkGetNetworkIdFromEntity(vehicle),marker.id,held)
   end
  else brakeId,brakeHeld,brakeSent=nil,nil,nil end
  if type(marker)=='table' and marker.action=='push' and GetPedInVehicleSeat(vehicle,-1)==ped and Physics.driverTakingOver(vehicle) then
   if marker.id~=lastId or not lastSent or Volia.Clock.elapsed(lastSent)>=500 then
    lastId,lastSent=marker.id,GetGameTimer()
    TriggerServerEvent('volia:vehicle:maneuver:driver-takeover',NetworkGetNetworkIdFromEntity(vehicle),marker.id)
   end
  else lastId,lastSent=nil,nil end
  Wait(type(marker)=='table' and marker.action=='push' and 0 or 100)
 end
end)
AddEventHandler('onClientResourceStop',function(resource)
 if resource~=GetCurrentResourceName() then return end
 stopped=true
 for _,job in pairs(jobs)do reset(job) end
 jobs={}
end)
