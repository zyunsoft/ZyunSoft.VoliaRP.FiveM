local V,UI,Menus=Volia.Vehicle,Volia.UI,Volia.ContextMenus
local C=V.Extraction
local active,prepared,stopped,lastOptions,pendingOptions,optionsAt=nil,nil,false,'',false,0
local function yes(value)return value==true or value==1 end
local function actorMode(vehicle)
 local ped=PlayerPedId()
 local occupied=GetVehiclePedIsIn(ped,false)
 if occupied==0 then return 'outside' end
 if occupied==vehicle and GetPedInVehicleSeat(vehicle,-1)==ped then return 'driver' end
end
local function menuVehicle()
 if Menus.canAct('vehicle-interior') then return GetVehiclePedIsIn(PlayerPedId(),false) end
 return Menus.activeTarget('target-vehicle')
end
-- Only the corresponding destroyed door opens access; an absent model door is not proof.
local function missingDoor(vehicle,seat)
 return V.State.isDoorMissing(vehicle,seat)
end
local function seatAccessible(vehicle,seat)
 return actorMode(vehicle)=='driver' or V.isUnlocked(vehicle) or missingDoor(vehicle,seat)
end
local function physical(vehicle,executing)
 local mode=actorMode(vehicle)
 return not stopped and UI.isScreenActive('game') and vehicle~=0 and yes(DoesEntityExist(vehicle))
  and yes(IsEntityAVehicle(vehicle)) and mode~=nil
  and (mode=='driver' or GetEntitySpeed(vehicle)<=C.maximumSpeed)
  and Volia.Animations.isAvailable(PlayerPedId(),{allowVehicle=mode=='driver' or executing,allowVehicleEntry=executing})
  and Volia.Player.Actions.allows('vehicle:extract')
  and Menus.isTargetInRange(vehicle,C.maximumDistance,'bounds',PlayerPedId())
end
local function candidates(vehicle)
 if not vehicle or active or not physical(vehicle,false) then return nil end
 local networkId=NetworkGetNetworkIdFromEntity(vehicle)
 if networkId<=0 then return nil end
 local signature={tostring(networkId),actorMode(vehicle),tostring(V.isUnlocked(vehicle))}
 local missing={}
 for seat=-1,V.Seats.limit(vehicle) do
  local ped=GetPedInVehicleSeat(vehicle,seat)
  if ped~=0 and yes(DoesEntityExist(ped)) and not yes(IsEntityDead(ped)) and seatAccessible(vehicle,seat) then
   if missingDoor(vehicle,seat) then missing[#missing+1]=seat end
   signature[#signature+1]=seat..':'..NetworkGetNetworkIdFromEntity(ped)
  end
 end
 return table.concat(signature,','),networkId,missing
end
-- Names and acquaintance visibility come from the authoritative identity service.
function C.updateOptions(vehicle,force)
 local signature,networkId,missing=candidates(vehicle)
 if not signature then
  if lastOptions~='' then UI.send({type='ui:vehicle-extract-options',payload={occupants={}}}) end
  lastOptions='';return
 end
 if pendingOptions or not force and signature==lastOptions and Volia.Clock.elapsed(optionsAt)<5000 then return end
 if signature~=lastOptions then UI.send({type='ui:vehicle-extract-options',payload={networkId=networkId,occupants={}}}) end
 lastOptions,optionsAt,pendingOptions=signature,GetGameTimer(),true
 UI.requestServer('vehicle-extract-options',{networkId=networkId,missingDoorSeats=missing},function(result)
  pendingOptions=false
  if stopped then return end
  local target=menuVehicle()
  local current=candidates(target)
  if current~=signature then return end
  if result.ok then
   local accessible={}
   for _,occupant in ipairs(result.occupants or {}) do
    if seatAccessible(target,occupant.seat) then accessible[#accessible+1]=occupant end
   end
   result.occupants=accessible
  end
  UI.send({type='ui:vehicle-extract-options',payload=result.ok and result or {networkId=networkId,occupants={}}})
 end)
end
local function valid(op)
 if active~=op or PlayerPedId()~=op.ped or actorMode(op.vehicle)~=op.mode or not physical(op.vehicle,op.executing)
  or GetEntityModel(op.vehicle)~=op.model or NetworkGetNetworkIdFromEntity(op.vehicle)~=op.networkId
  or not yes(DoesEntityExist(op.target)) or GetEntityModel(op.target)~=op.targetModel
  or NetworkGetNetworkIdFromEntity(op.target)~=op.targetId or yes(IsEntityDead(op.target)) then return false end
 local vehicle=GetVehiclePedIsIn(op.target,false)
 if not seatAccessible(op.vehicle,op.seat) then return false end
 return op.executing and vehicle==0 or vehicle==op.vehicle and GetPedInVehicleSeat(vehicle,op.seat)==op.target
end
local function sendCancel(id)UI.requestServer('vehicle-extract-cancel',{sessionId=id},function()end)end
local function finish(op,cancel,message)
 if active~=op then return end
 active=nil
 if op.deadline then ClearTimeout(op.deadline) end
 -- Only the task this feature issued belongs to us. The victim's native task is never cleared here.
 if op.task and PlayerPedId()==op.ped and yes(DoesEntityExist(op.ped)) then pcall(ClearPedTasks,op.ped) end
 if op.releaseInput then pcall(op.releaseInput) end
 pcall(UI.consumeGameplayControl,V.entryControl)
 if cancel and op.id then pcall(sendCancel,op.id) end
 if op.reply then op.reply({ok=false,cancelled=true}) end
 if message then UI.send({type='ui:notification',payload={type='error',title='Транспорт',message=message}}) end
end
local function run(op)
 local started=GetGameTimer()
 while active==op and not UI.isGameplayInputAvailable() and Volia.Clock.elapsed(started)<2000 do Wait(0) end
 if not valid(op) or not UI.isGameplayInputAvailable() then return finish(op,true) end
 op.input={};op.releaseInput=UI.acquireGameplayInput(op.input)
 if not op.releaseInput then return finish(op,true) end
 -- The target owner's bailout may replicate before the driver's grant reply arrives.
 if op.mode=='driver' then op.executing=true end
 UI.requestServer('vehicle-extract-execute',{sessionId=op.id},function(response)
  if active~=op then return end
  if not response.ok or not response.execute then return finish(op,not response.ok,response.error) end
  if not valid(op) then return finish(op,true) end
  op.executing,op.authorized,op.taskAt=true,true,GetGameTimer()
  if op.mode=='driver' then return end
  op.task=true
  -- GTA chooses the path, door and paired animations for the specific model/seat.
  -- -1 disables timeout warping; JUST_PULL_PED_OUT prevents subsequent entry.
  TaskEnterVehicle(op.ped,op.vehicle,-1,op.seat,1.0,C.taskFlags,0)
 end)
 while active==op do
  if not valid(op) or not UI.isGameplayInputAvailable(op.input) then return finish(op,true) end
  UI.blockGameplayControlsWithCamera()
  if yes(IsDisabledControlJustPressed(0,200)) or yes(IsDisabledControlJustPressed(0,322)) then UI.consumePausePress();return finish(op,true) end
  if yes(IsDisabledControlJustPressed(0,V.entryControl)) then return finish(op,true) end
  if op.authorized and not op.confirming and GetVehiclePedIsIn(op.target,false)==0
   and not yes(IsPedJacking(op.ped)) and not yes(IsPedBeingJacked(op.target)) then
   op.confirming=true
   UI.requestServer('vehicle-extract-confirm',{sessionId=op.id},function(response)
    if active==op then finish(op,not response.ok,response.error) end
   end)
  end
  Wait(0)
 end
end
Volia.UI.callback('vehicle-extract-start',function(data,done)
 local vehicle=menuVehicle()
 if active or type(data)~='table' or not vehicle or not physical(vehicle,false)
  or data.networkId~=NetworkGetNetworkIdFromEntity(vehicle) or type(data.seat)~='number' or data.seat%1~=0
  or data.seat< -1 or data.seat>V.Seats.limit(vehicle) or not seatAccessible(vehicle,data.seat) then return done({ok=false,error='Транспорт або вибране місце недоступні.'}) end
 local target=GetPedInVehicleSeat(vehicle,data.seat)
 if actorMode(vehicle)=='driver' and data.seat<0 or target==0 or not yes(DoesEntityExist(target)) or NetworkGetNetworkIdFromEntity(target)~=data.targetId
  or yes(IsEntityDead(target)) then return done({ok=false,error='На вибраному місці вже інша людина.'}) end
 local op={mode=actorMode(vehicle),ped=PlayerPedId(),vehicle=vehicle,model=GetEntityModel(vehicle),networkId=data.networkId,
  target=target,targetId=data.targetId,targetModel=GetEntityModel(target),seat=data.seat}
 local replied=false
 op.reply=function(value)if not replied then replied=true;done(value) end end
 active=op
 op.deadline=SetTimeout(10000,function()finish(op,true,'Сервер не підтвердив дію.')end)
 UI.requestServer('vehicle-extract-begin',{networkId=op.networkId,targetId=op.targetId,seat=op.seat,missingDoor=missingDoor(vehicle,op.seat)},function(response)
  if active~=op then if response.ok and response.sessionId then sendCancel(response.sessionId) end;return end
  ClearTimeout(op.deadline)
  if response.cooldown then Volia.Cooldowns.notifyBlocked();op.reply({ok=true,cooldown=true});return finish(op) end
  if not response.ok or type(response.sessionId)~='string' then op.reply(response);return finish(op) end
  op.id=response.sessionId;op.deadline=SetTimeout(C.timeoutMs,function()finish(op,true)end)
  Menus.close();op.reply({ok=true})
  CreateThread(function()
   local ok,error=xpcall(function()run(op)end,debug.traceback)
   if not ok then Volia.Logger.error('Vehicle extraction failed: '..tostring(error));finish(op,true,'Висадку перервано.') end
  end)
 end)
end)
local function restoreTarget()
 local lease=prepared;prepared=nil
 if not lease then return end
 if DoesEntityExist(lease.ped) and GetEntityModel(lease.ped)==lease.model and NetworkGetNetworkIdFromEntity(lease.ped)==lease.targetId then
  if lease.ejecting and GetVehiclePedIsIn(lease.ped,false)==lease.vehicle then pcall(ClearPedTasks,lease.ped) end
  if lease.ped==PlayerPedId() and GetVehiclePedIsIn(lease.ped,false)==0 then
   local ok,failure=pcall(V.Seatbelt.reset)
   if not ok then Volia.Logger.error('Vehicle extraction belt cleanup failed: '..tostring(failure)) end
  end
  pcall(SetPedCanBeDraggedOut,lease.ped,not lease.dontDrag)
  pcall(SetPedConfigFlag,lease.ped,27,lease.stayInCar)
 end
end
Volia.Player.Actions.register('vehicle-extraction',function(action)
 if not prepared or prepared.ped~=PlayerPedId() then return true end
 return action~='gameplay' and action~='vehicle' and not action:match('^vehicle:') and not action:match('^operation:vehicle%-')
end)
RegisterNetEvent('volia:vehicle:extract:prepare',function(data)
 if source~=65535 and source~='65535' then return end
 if type(data)~='table' or type(data.id)~='string' or (data.mode~='driver' and data.mode~='outside') then return end
 local vehicle,ped=NetworkGetEntityFromNetworkId(data.networkId),NetworkGetEntityFromNetworkId(data.targetId)
 local ok=not stopped and not prepared and vehicle~=0 and ped~=0 and yes(DoesEntityExist(vehicle)) and yes(DoesEntityExist(ped))
  and GetEntityModel(vehicle)==data.model and GetEntityModel(ped)==data.targetModel
  and GetPedInVehicleSeat(vehicle,data.seat)==ped and not yes(IsEntityDead(ped))
  and (data.mode=='driver' and data.seat>=0 or data.mode=='outside' and (V.isUnlocked(vehicle) or missingDoor(vehicle,data.seat)))
  and yes(NetworkHasControlOfEntity(ped)) and (not yes(IsPedAPlayer(ped)) or ped==PlayerPedId())
 if ok then
  prepared={id=data.id,mode=data.mode,vehicle=vehicle,networkId=data.networkId,vehicleModel=data.model,seat=data.seat,ped=ped,targetId=data.targetId,model=data.targetModel,started=GetGameTimer(),
   dontDrag=yes(GetPedConfigFlag(ped,26,true)),stayInCar=yes(GetPedConfigFlag(ped,27,true))}
  ok=pcall(function()SetPedCanBeDraggedOut(ped,true);SetPedConfigFlag(ped,27,false)end)
  if not ok then restoreTarget() end
 end
 TriggerServerEvent('volia:vehicle:extract:ready',data.id,ok==true)
end)
-- Only the server may order a seated passenger's native bailout on its owner.
RegisterNetEvent('volia:vehicle:extract:eject',function(id)
 if source~=65535 and source~='65535' then return end
 local lease=prepared
 if not lease or lease.id~=id or lease.mode~='driver' or lease.executed then return end
 if not yes(DoesEntityExist(lease.ped)) or not yes(DoesEntityExist(lease.vehicle))
  or GetEntityModel(lease.ped)~=lease.model or NetworkGetNetworkIdFromEntity(lease.ped)~=lease.targetId
  or GetEntityModel(lease.vehicle)~=lease.vehicleModel or NetworkGetNetworkIdFromEntity(lease.vehicle)~=lease.networkId or GetPedInVehicleSeat(lease.vehicle,lease.seat)~=lease.ped
  or not yes(NetworkHasControlOfEntity(lease.ped)) then return restoreTarget() end
 lease.ejecting,lease.executed=true,true
 -- Animated bailout (including a stationary vehicle), never teleport flag 16.
 TaskLeaveVehicle(lease.ped,lease.vehicle,4160)
end)
RegisterNetEvent('volia:vehicle:extract:release',function(id)
 if (source==65535 or source=='65535') and prepared and prepared.id==id then restoreTarget() end
end)
RegisterNetEvent('volia:vehicle:extract:ended',function(id)
 if (source==65535 or source=='65535') and active and active.id==id then finish(active) end
end)
CreateThread(function()
 while not stopped do
  C.updateOptions(menuVehicle())
  if prepared and prepared.ejecting and prepared.ped==PlayerPedId() and GetVehiclePedIsIn(prepared.ped,false)==0 then
   V.Seatbelt.reset()
   prepared.ejecting=false
  end
  if prepared and (Volia.Clock.elapsed(prepared.started)>C.taskTimeoutMs+C.prepareTimeoutMs+3000
   or not yes(DoesEntityExist(prepared.ped))) then restoreTarget() end
  Wait(250)
 end
end)
AddEventHandler('volia:player:character:loading',function()if active then finish(active,true) end;restoreTarget()end)
AddEventHandler('volia:ui:ready',function()if active then finish(active,true) end end)
AddEventHandler('onClientResourceStop',function(resource)
 if resource~=GetCurrentResourceName() then return end
 stopped=true
 if active then finish(active,true) end
 restoreTarget()
end)
