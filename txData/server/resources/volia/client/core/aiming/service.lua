-- Camera traces are shared by the reticle and group pings. Call from a coroutine.
local Aiming={};Volia.Aiming=Aiming
local function yes(value)return value==true or value==1 end
function Aiming.isAiming()
 return yes(IsPedArmed(PlayerPedId(),6)) and (yes(IsPlayerFreeAiming(PlayerId())) or yes(IsAimCamActive()))
end
function Aiming.trace(range)
 if type(range)~='number' or range~=range or range<=0 or range>2000 then return end
 local ped=PlayerPedId()
 local origin,rotation=GetGameplayCamCoord(),GetGameplayCamRot(2)
 local pitch,yaw=math.rad(rotation.x),math.rad(rotation.z)
 local direction=vector3(-math.sin(yaw)*math.cos(pitch),math.cos(yaw)*math.cos(pitch),math.sin(pitch))
 local endpoint=origin+direction*range
 local probe=StartShapeTestLosProbe(origin.x,origin.y,origin.z,endpoint.x,endpoint.y,endpoint.z,511 & ~256,ped,4)
 local started=GetGameTimer()
 while Volia.Clock.elapsed(started)<250 do
  local status,hit,point,_,entity=GetShapeTestResult(probe)
  if status==0 then return end
  if status==2 then return {point=yes(hit) and point or endpoint,entity=yes(hit) and entity or 0,hit=yes(hit)} end
  Wait(0)
 end
end
function Aiming.livingTarget()
 local ped=PlayerPedId()
 local weapon=GetSelectedPedWeapon(ped)
 local range=GetMaxRangeOfCurrentPedWeapon(ped)
 if type(range)~='number' or range~=range or range<=0 then return false end
 local result=Aiming.trace(math.min(range+10,2000))
 if not result or ped~=PlayerPedId() or weapon~=GetSelectedPedWeapon(ped) or not Aiming.isAiming() then return false end
 local target=result.entity
 -- GTA's aiming query also detects distant peds that the shape probe may omit.
 if target==0 then
  local hit,entity=GetEntityPlayerIsFreeAimingAt(PlayerId())
  if yes(hit) then target=entity end
 end
 if target==0 or not yes(DoesEntityExist(target)) or not yes(IsEntityAPed(target)) or yes(IsEntityDead(target)) then return false end
 local position=GetEntityCoords(ped)
 local point=GetEntityCoords(target)
 if #(point-position)>range then return false end
 -- The weapon must have an unobstructed line, not only the third-person camera.
 if not yes(HasEntityClearLosToEntity(ped,target,17)) then return false end
 if result.hit and result.entity~=target and #(result.point-position)+0.5<#(point-position) then return false end
 return true
end
