-- Each client owns its occupant, including passengers in remotely owned cars.
local Impact = {}
Volia.Vehicle.Impact = Impact
local config = Volia.Vehicle.Windscreen
local samples, identity, flight = {}, nil, nil
local collisionSample,collision
local function yes(value) return value == true or value == 1 end
function Impact.prepareOccupant(ped)
 Volia.Player.Protection.setCanRagdoll(ped, true)
end
function Impact.isEjecting() return flight~=nil end
function Impact.reset()
 samples, identity, flight = {}, nil, nil
 collisionSample,collision=nil,nil
end

local function advanceFlight()
 local ped=flight.ped
 -- Detaching and leaving the seated task can take another game frame. Never
 -- launch the ped until the engine actually reports an on-foot ragdoll.
 if flight.launched or GetVehiclePedIsIn(ped,false)~=0 then return end
 if not yes(IsPedRagdoll(ped)) then
  Impact.prepareOccupant(ped)
  SetPedToRagdoll(ped,1500,2500,0,false,false,false)
 end
 if yes(IsPedRagdoll(ped)) then
  SetEntityVelocity(ped,flight.vx,flight.vy,flight.vz)
  flight.launched=true
 end
end

local function eject(ped, vehicle, previous)
 if Volia.Player.Protection.isRagdollSuppressed() then return false end
 Impact.prepareOccupant(ped)
 -- Preserve the crash context before detaching so immediate HP loss remains attributable.
 collision={ped=ped,vehicle=vehicle,model=GetEntityModel(vehicle),at=GetGameTimer()}
 local position = GetEntityCoords(ped)
 -- Detach at the seat, never teleport beyond the bonnet/through an obstacle.
 -- ClearPedTasksImmediately may relocate the ped; restore the captured seat position.
 ClearPedTasksImmediately(ped)
 SetEntityCoordsNoOffset(ped, position.x, position.y, position.z + 0.2, false, false, false)
 PopOutVehicleWindscreen(vehicle)
 SetEntityNoCollisionEntity(ped, vehicle, true)
 local velocity = previous.velocity
 flight = {ped=ped, vehicle=vehicle, model=GetEntityModel(vehicle), networkId=NetworkGetNetworkIdFromEntity(vehicle), at=GetGameTimer(),
  vx=velocity.x*config.velocityRetention, vy=velocity.y*config.velocityRetention,
  vz=math.max(2.0, velocity.z*config.velocityRetention+2.0), launched=false}
 advanceFlight()
 return true
end

function Impact.update(ped, vehicle, buckled)
 if flight then
  if flight.ped~=ped or buckled==true or (vehicle~=0 and vehicle~=flight.vehicle) or not DoesEntityExist(flight.vehicle) or GetEntityModel(flight.vehicle)~=flight.model
   or NetworkGetNetworkIdFromEntity(flight.vehicle)~=flight.networkId
   or yes(IsEntityDead(ped)) or Volia.Player.Protection.isRagdollSuppressed()
   or Volia.Clock.elapsed(flight.at)>config.vehicleClearanceMilliseconds then flight=nil
  else
   -- Only the original car is ignored, for a bounded clearance interval.
   -- World collision stays enabled so walls and the road stop the ragdoll.
   SetEntityNoCollisionEntity(ped, flight.vehicle, true)
   -- Retry a rejected ragdoll only within the clearance window. Apply momentum
   -- once; repeating it would accelerate the ped again after hitting a wall.
   advanceFlight()
   return
  end
 end
 if vehicle==0 or buckled~=false or yes(IsEntityDead(ped)) then samples,identity={},nil;return end
 local model, networkId = GetEntityModel(vehicle), NetworkGetNetworkIdFromEntity(vehicle)
 if not identity or identity.ped~=ped or identity.vehicle~=vehicle or identity.model~=model or identity.networkId~=networkId then
  samples={};identity={ped=ped,vehicle=vehicle,model=model,networkId=networkId}
 end
 local now, velocity, forward = GetGameTimer(), GetEntityVelocity(vehicle), GetEntityForwardVector(vehicle)
 local body, hit = GetVehicleBodyHealth(vehicle), yes(HasEntityCollidedWithAnything(vehicle))
 local current={at=now,velocity=velocity,forward=forward,body=body,grounded=yes(IsVehicleOnAllWheels(vehicle))}
 local candidate, candidateSpeed
 for index=#samples,1,-1 do
  local previous=samples[index]
  if Volia.Clock.elapsed(previous.at,now)>config.sampleWindow then table.remove(samples,index)
  else
   local f=previous.forward
   local speed=previous.velocity.x*f.x+previous.velocity.y*f.y+previous.velocity.z*f.z
   local remaining=velocity.x*f.x+velocity.y*f.y+velocity.z*f.z
   -- Forward loss excludes side/rear impacts; previous wheel contact excludes landings.
   if previous.grounded and speed>=config.minimumSpeed and speed-remaining>=math.max(config.minimumSpeedLoss,speed*config.minimumLossRatio)
    and (hit or previous.body-body>=5.0) and (not candidateSpeed or speed>candidateSpeed) then
    candidate,candidateSpeed=previous,speed
   end
  end
 end
 if candidate and eject(ped,vehicle,candidate) then samples,identity={},nil;return end
 samples[#samples+1]=current
end
-- Independent observations for damage attribution. Sample only the local occupant's vehicle, at most every 50 ms;
-- actual HP loss can request a fresh sample between these ticks.
function Impact.collisionEvidence(ped,force)
 if type(GetVehiclePedIsIn)~='function'then return end
 local vehicle=GetVehiclePedIsIn(ped,false)
 local now=GetGameTimer()
 if collision and (collision.ped~=ped or Volia.Clock.elapsed(collision.at)>200
  or not DoesEntityExist(collision.vehicle)or GetEntityModel(collision.vehicle)~=collision.model
  or(vehicle~=0 and vehicle~=collision.vehicle))then collision=nil end
 if vehicle==0 then collisionSample=nil;return collision end
 local model=GetEntityModel(vehicle)
 local previous=collisionSample
 if previous and previous.ped==ped and previous.vehicle==vehicle and previous.model==model then
  if not force and Volia.Clock.elapsed(previous.at)<50 then return collision end
 else previous=nil;collision=nil end
 local body=GetVehicleBodyHealth(vehicle)
 local speed=GetEntitySpeed(vehicle)
 if previous and Volia.Clock.elapsed(previous.at)<=200 then
  local hit=HasEntityCollidedWithAnything(vehicle)
  if (hit==true or hit==1)and(body<previous.body or previous.speed-speed>0.5)then
   collision={ped=ped,vehicle=vehicle,model=model,at=now}
  end
 end
 collisionSample={ped=ped,vehicle=vehicle,model=model,at=now,body=body,speed=speed}
 return collision
end
AddEventHandler('volia:player:character:loading', Impact.reset)
AddEventHandler('volia:ui:screen:applied', function(screen)
 if not screen or screen.id~='game' then Impact.reset() end
end)
