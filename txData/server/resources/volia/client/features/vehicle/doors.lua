local V,UI,Menus=Volia.Vehicle,Volia.UI,Volia.ContextMenus
local stopped,last,active=false,nil,nil
local function yes(v)return v==true or v==1 end
local function physical(vehicle,mode,openingTask)
 local ped=PlayerPedId()
 if stopped or not UI.isScreenActive('game') or yes(IsEntityDead(ped)) or not Volia.Player.Actions.allows('vehicle:doors')
  or not vehicle or vehicle==0 or not yes(DoesEntityExist(vehicle)) or not yes(NetworkGetEntityIsNetworked(vehicle))then return false end
 local occupied=GetVehiclePedIsIn(ped,false)
 if mode=='driver' then return occupied==vehicle and GetPedInVehicleSeat(vehicle,-1)==ped end
 if occupied~=0 or not Volia.Animations.isAvailable(ped,{requireGrounded=not openingTask,allowVehicleEntry=openingTask==true}) or not V.isUnlocked(vehicle) or GetEntitySpeed(vehicle)>0.5 then return false end
 local a,b=GetEntityCoords(ped),GetEntityCoords(vehicle)
 return (a.x-b.x)^2+(a.y-b.y)^2+(a.z-b.z)^2<=64
end
local function target()
 if Menus.canAct('vehicle-interior')then
  local vehicle=GetVehiclePedIsIn(PlayerPedId(),false)
  if physical(vehicle,'driver')then return vehicle,'driver' end
 elseif Menus.canAct('target-vehicle')then
  local vehicle=Menus.activeTarget('target-vehicle')
  if physical(vehicle,'outside')then return vehicle,'outside' end
 end
end
local function inReach(vehicle,mode,index)
 return mode=='driver' or V.Parts.inReach(PlayerPedId(),vehicle,index)
end
local function options()
 local vehicle,mode=target();local items={}
 if not vehicle then return {items=items}end
 for index=0,5 do
  if V.State.hasIntactDoor(vehicle,index) and inReach(vehicle,mode,index)then
   local ratio=GetVehicleDoorAngleRatio(vehicle,index)
   if type(ratio)=='number' and (ratio>0.01 or V.isUnlocked(vehicle))then
    items[#items+1]={index=index,label=V.State.doorNames[index],open=ratio>0.01}
   end
  end
 end
 return {networkId=NetworkGetNetworkIdFromEntity(vehicle),mode=mode,items=items}
end
local function update()
 local data=options()
 if not V.State.equal(last,data)then last=data;UI.send({type='ui:vehicle-door-options',payload=data})end
end
local function valid(op)
 return active==op and PlayerPedId()==op.ped and physical(op.vehicle,op.mode,op.openingTask)
  and GetEntityModel(op.vehicle)==op.model and NetworkGetNetworkIdFromEntity(op.vehicle)==op.networkId
  and (op.mode=='driver' or V.Parts.inReach(op.ped,op.vehicle,op.index,op.clearance))
  and V.State.hasIntactDoor(op.vehicle,op.index) and (not op.open or V.isUnlocked(op.vehicle))
end
local function cancel(id)UI.requestServer('vehicle-door-cancel',{sessionId=id},function()end)end
local function finish(op,abort,message)
 if active~=op then return end
 active=nil
 if op.deadline then ClearTimeout(op.deadline)end
 if op.scope then pcall(op.scope.release,op.scope);op.scope=nil end
 if op.turning and PlayerPedId()==op.ped then pcall(ClearPedTasks,op.ped)end
 if op.openingTask and PlayerPedId()==op.ped then pcall(ClearPedTasks,op.ped)end
 if op.releaseInput then pcall(op.releaseInput)end
 if abort and op.id then pcall(cancel,op.id)end
 if op.reply then op.reply({ok=false,cancelled=true})end
 if message then UI.send({type='ui:notification',payload={type='error',title='Транспорт',message=message}})end
end
local function pulse(op)
 if not valid(op) or not UI.isGameplayInputAvailable(op.input)then finish(op,true);return false end
 if op.executing then
  local ratio=GetVehicleDoorAngleRatio(op.vehicle,op.index)
  if type(ratio)=='number' and ((op.open and ratio>=0.9) or (not op.open and ratio<=0.01))then
   -- Server confirmation/persistence continues independently; physical completion must release local input now.
   finish(op,false);return false
  end
 end
 UI.blockGameplayControlsWithCamera()
 if yes(IsDisabledControlJustPressed(0,200)) or yes(IsDisabledControlJustPressed(0,322))then
  UI.consumePausePress();finish(op,true);return false
 end
 if op.animationStarted then V.Parts.maintainFacing(op.ped,op.vehicle,op.index)end
 return true
end
local function completed(op,response)
 if active~=op then return end
 -- Actual confirmed panel movement completes the interaction. Do not hold
 -- gameplay input for an idle tail in the animation clip.
 finish(op,not response.ok,response.error)
end
local function execute(op)
 if not pulse(op)then return end
 op.executing=true
 UI.requestServer('vehicle-door-execute',{sessionId=op.id},function(response)
  if active~=op then return end
  if response.ok and response.task then
   if not pulse(op)then return end
   op.openingTask=true
   if not V.Parts.openDoor(op.ped,op.vehicle,op.index)then finish(op,true)end
  else completed(op,response)end
 end)
end
local function animatePanel(op)
 local clip=V.Parts.interactionAnimation(op.index,op.open)
 if not clip then return true end
 op.scope=Volia.Animations.acquire(op.ped,'vehicle-doors',function()finish(op,true)end)
 if not op.scope or not op.scope:load('dict',clip.dictionary,function()return pulse(op)end)then
  finish(op,true,'Не вдалося завантажити анімацію.');return false
 end
 op.turning=true
 local heading=V.Parts.face(op.ped,op.vehicle,op.index,function()return pulse(op)end)
 if not heading then finish(op,true,'Не вдалося повернутися до деталі.');return false end
 ClearPedTasks(op.ped);op.turning=false
 SetEntityHeading(op.ped,heading)
 -- Upper-body secondary clip keeps feet outside the moving lid and leaves
 -- collision/damage and the shared physical interruption policy intact.
 op.animationDuration=op.scope:play(clip.dictionary,clip.name,nil,{flags=48,duration=3000})
 if not op.animationDuration then finish(op,true,'Анімація цієї дії недоступна.');return false end
 op.animationStarted=GetGameTimer()
 local contact=math.min(700,op.animationDuration*0.3)
 while Volia.Clock.elapsed(op.animationStarted)<contact do if not pulse(op)then return false end;Wait(0)end
 return true
end
local function clearPanel(op)
 local anchor=V.Parts.clearancePoint(op.vehicle,op.index)
 if not anchor then return finish(op,true)end
 op.clearance=anchor
 op.turning=true
 TaskFollowNavMeshToCoord(op.ped,anchor.x,anchor.y,anchor.z,1.0,3000,0.15,0,GetEntityHeading(op.ped))
 local started=GetGameTimer()
 while active==op do
  if not pulse(op)then return end
  local at=GetEntityCoords(op.ped)
  if (at.x-anchor.x)^2+(at.y-anchor.y)^2<=0.25^2 and math.abs(at.z-anchor.z)<=1.0 then
   ClearPedTasks(op.ped);op.turning=false
   if animatePanel(op)then execute(op)end
   return
  end
  if Volia.Clock.elapsed(started)>=3000 then return finish(op,true,'Не вдалося звільнити місце для руху деталі.')end
  Wait(0)
 end
end
local function run(op)
 local started=GetGameTimer()
 while active==op and not UI.isGameplayInputAvailable() and Volia.Clock.elapsed(started)<2000 do Wait(0)end
 if not valid(op) or not UI.isGameplayInputAvailable()then return finish(op,true)end
 op.input={};op.releaseInput=UI.acquireGameplayInput(op.input)
 if not op.releaseInput then return finish(op,true)end
 if op.mode=='outside' and (not op.open or op.index>=4)then clearPanel(op)else execute(op)end
 while active==op do
  if not pulse(op)then return end
  Wait(0)
 end
end
Volia.UI.callback('vehicle-door-toggle',function(data,done)
 local vehicle,mode=target()
 if active or not vehicle or type(data)~='table' or data.networkId~=NetworkGetNetworkIdFromEntity(vehicle)
  or not V.State.integer(data.index,0,5) or type(data.open)~='boolean' or not V.State.hasIntactDoor(vehicle,data.index)
  or not inReach(vehicle,mode,data.index) or (data.open and not V.isUnlocked(vehicle))then return done({ok=false,error='Дія з цією деталлю транспорту недоступна.'})end
 local op={vehicle=vehicle,mode=mode,ped=PlayerPedId(),model=GetEntityModel(vehicle),networkId=data.networkId,index=math.floor(data.index),open=data.open}
 local replied=false
 op.reply=function(value)if not replied then replied=true;done(value)end end
 active=op;op.deadline=SetTimeout(10000,function()finish(op,true,'Сервер не підтвердив дію.')end)
 UI.requestServer('vehicle-door-request',{networkId=op.networkId,index=op.index,open=op.open},function(response)
  if active~=op then if response.ok and response.sessionId then cancel(response.sessionId)end;return end
  ClearTimeout(op.deadline)
  if response.cooldown then Volia.Cooldowns.notifyBlocked();op.reply(response);return finish(op)end
  if not response.ok or type(response.sessionId)~='string' then op.reply(response);return finish(op)end
  op.id=response.sessionId;op.deadline=SetTimeout(V.Doors.timeoutMs+V.Doors.motionTimeoutMs,function()finish(op,true)end)
  Menus.close();op.reply({ok=true})
  CreateThread(function()
   local ok,err=xpcall(function()run(op)end,debug.traceback)
   if not ok then Volia.Logger.error('Vehicle door interaction failed: '..tostring(err));finish(op,true,'Дію перервано.')end
  end)
 end)
end)
RegisterNetEvent('volia:vehicle:door:ended',function(id,success)
 if source~=65535 and source~='65535' then return end
 if active and active.id==id then completed(active,{ok=true,success=success==true})end
end)
CreateThread(function()while not stopped do update();Wait(250)end end)
AddEventHandler('volia:player:character:loading',function()if active then finish(active,true)end end)
AddEventHandler('volia:ui:ready',function()last=nil;if active then finish(active,true)end end)
AddEventHandler('onClientResourceStop',function(resource)
 if resource==GetCurrentResourceName()then stopped=true;if active then finish(active,true)end end
end)
