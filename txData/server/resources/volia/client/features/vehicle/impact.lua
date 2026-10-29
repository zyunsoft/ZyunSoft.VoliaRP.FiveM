-- GTA owns collision detection, glass, ragdoll and momentum. The seatbelt module
-- owns each ped's FlyThroughWindscreen flag. No scripted teleport or impulse.
local Impact = {}
Volia.Vehicle.Impact = Impact
local config = Volia.Vehicle.Windscreen
local applied, warned = false, false
function Impact.configure()
 local ok, result = pcall(SetFlyThroughWindscreenParams, config.minimumSpeed,
  config.secondaryThreshold, config.modifier, config.minimumDamage)
 if ok and (result == true or result == 1) then
  applied = true
  return true
 end
 if not warned then
  warned = true
  Volia.Logger.warn('Не вдалося налаштувати штатний виліт через лобове скло; використовуються параметри гри.')
 end
 return false
end
function Impact.prepareOccupant(ped)
 -- A player ped can retain disabled ragdoll after preview/spawn/admin actions.
 -- Declare the gameplay requirement through the protection owner, so a live
 -- noRagdoll lease still wins and restores this requirement when released.
 Volia.Player.Protection.setCanRagdoll(ped,true)
 return Impact.configure()
end
-- Collision observations are read by damage attribution, not used to move or
-- eject anyone. Sample only the local occupant's vehicle, at most every 50 ms;
-- actual HP loss can request a fresh sample between these ticks.
local collisionSample,collision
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
Impact.configure()
-- Native tuning is global and can be reset by game/network initialization.
-- Reapply at vehicle/seatbelt lifecycle boundaries, never in a frame loop.
AddEventHandler('onClientResourceStop',function(resource)
 if resource ~= GetCurrentResourceName() or not applied then return end
 ResetFlyThroughWindscreenParams()
 applied = false
end)
