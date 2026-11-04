local V,UI=Volia.Vehicle,Volia.UI
local active,stopped
local control=V.Controls.cinematicSlowmo
local function yes(value)return value==true or value==1 end
local function valid(op,checkLocks)
 if active~=op or not UI.isScreenActive('game') or PlayerPedId()~=op.ped or yes(IsEntityDead(op.ped))
  or not Volia.Player.Actions.allows('vehicle') or not DoesEntityExist(op.vehicle)
  or GetEntityModel(op.vehicle)~=op.model or NetworkGetNetworkIdFromEntity(op.vehicle)~=op.networkId then return false end
 local occupied=GetVehiclePedIsIn(op.ped,false)
 if occupied~=op.occupied or (occupied~=0 and GetPedInVehicleSeat(occupied,-1)~=op.ped)then return false end
 local a,b=GetEntityCoords(op.ped),GetEntityCoords(op.vehicle)
 if (a.x-b.x)^2+(a.y-b.y)^2+(a.z-b.z)^2>64 then return false end
 return not checkLocks or (GetVehicleDoorLockStatus(op.vehicle)>=2)==op.locked
end
local function finish(op)
 if active~=op then return end
 active=nil
end
local function start(ped,vehicle)
 local networkId=NetworkGetNetworkIdFromEntity(vehicle)
 if not networkId or networkId==0 then return end
 local op={ped=ped,vehicle=vehicle,networkId=networkId,model=GetEntityModel(vehicle),
  occupied=GetVehiclePedIsIn(ped,false),locked=GetVehicleDoorLockStatus(vehicle)>=2}
 active=op
 if not valid(op,true)then return finish(op)end
 UI.requestServer('vehicle-locks-toggle',{networkId=networkId,expectedLocked=op.locked},function(result)
  if active~=op then return end
  local current=valid(op,false);finish(op)
  if not current then return end
  if type(result)=='table' and result.cooldown then Volia.Cooldowns.notifyBlocked();return end
  if type(result)~='table' or not result.ok then
   if type(result)=='table' and result.cancelled then return end
   return UI.send({type='ui:notification',payload={type='error',title='Транспорт',
    message=type(result)=='table' and result.error or 'Не вдалося змінити замки.'}})
  end
  if result.allowed==true and type(result.locked)=='boolean' then
   PlaySoundFromEntity(-1,result.locked and 'REMOTE_CONTROL_CLOSE' or 'REMOTE_CONTROL_OPEN',vehicle,'PI_MENU_SOUNDS',true,0)
  end
 end)
end
local function cancel()if active then finish(active)end end
AddEventHandler('volia:player:character:loading',cancel)
AddEventHandler('volia:ui:ready',cancel)
AddEventHandler('onClientResourceStop',function(resource)if resource==GetCurrentResourceName()then stopped=true;cancel()end end)
CreateThread(function()
 while not stopped do
  if active and not valid(active,false)then cancel()end
  if UI.isScreenActive('game') and UI.isGameplayInputAvailable()then
   local ped=PlayerPedId();local vehicle=GetVehiclePedIsIn(ped,false);local passenger=false
   if vehicle~=0 and GetPedInVehicleSeat(vehicle,-1)~=ped then
    DisableControlAction(0,control,true);vehicle,passenger=0,true
   elseif vehicle==0 then
    local target=Volia.Targeting.getTarget()
    vehicle=target and target.providerId=='vehicle' and target.entity or 0
   end
   if vehicle~=0 and DoesEntityExist(vehicle)then
    DisableControlAction(0,control,true)
    if yes(IsDisabledControlJustPressed(0,control))then
     if active then Volia.Cooldowns.checkAction(V.actionCooldownKey)
     elseif Volia.Cooldowns.tryAction(V.actionCooldownKey,V.actionCooldownMilliseconds)then start(ped,vehicle)end
    end
    Wait(0)
   else Wait(passenger and 0 or 100)end
  else Wait(active and 0 or 250)end
 end
end)
