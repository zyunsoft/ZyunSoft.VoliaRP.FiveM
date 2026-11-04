local V=Volia.Vehicle
local C=V.Extraction
local sessions,targets,sequence,stopped={},{},0,false
local function cleanup(callback,...)
 local ok,failure=pcall(callback,...)
 if not ok then Volia.Logger.error('Vehicle extraction cleanup failed: '..tostring(failure)) end
end
local function playerFor(ped)
 for _,id in ipairs(GetPlayers()) do local player=tonumber(id);if GetPlayerPed(player)==ped then return player end end
end
local function identity(player,ped)
 local character,connection=Volia.Player.Context.getPlaying(player)
 if character and GetPlayerPed(player)==ped then return {player=player,ped=ped,character=character,connection=connection} end
end
local function current(actor)
 if not actor then return true end
 local value=identity(actor.player,actor.ped)
 return value and value.character.id==actor.character.id and value.connection==actor.connection
end
local function validate(player,data,op)
 if type(data)~='table' or type(data.networkId)~='number' or data.networkId<1 or data.networkId%1~=0
  or type(data.targetId)~='number' or data.targetId<1 or data.targetId%1~=0
  or type(data.seat)~='number' or data.seat%1~=0 or data.seat< -1 or data.seat>15 then return end
 local ped,vehicle,target=GetPlayerPed(player),NetworkGetEntityFromNetworkId(data.networkId),NetworkGetEntityFromNetworkId(data.targetId)
 local actor=identity(player,ped)
 if not actor or not Volia.Player.Actions.allows('vehicle:extract',{player=player,character=actor.character})
  or ped==0 or vehicle==0 or target==0 or target==ped or not DoesEntityExist(ped) or not DoesEntityExist(vehicle) or not DoesEntityExist(target)
  or GetEntityType(vehicle)~=2 or GetEntityType(target)~=1 or GetEntityHealth(ped)<=0 or GetEntityHealth(target)<=0
  or GetPlayerRoutingBucket(player)~=GetEntityRoutingBucket(vehicle)
  or GetEntityRoutingBucket(target)~=GetEntityRoutingBucket(vehicle) then return end
 local occupiedByActor=GetVehiclePedIsIn(ped,false)
 local driver=occupiedByActor==vehicle and GetPedInVehicleSeat(vehicle,-1)==ped
 local mode=driver and 'driver' or 'outside'
 if driver then
  if data.seat<0 then return end
 elseif occupiedByActor~=0 or not V.State.canAccessSeat(vehicle,data.seat) then return end
 if op and op.mode~=mode then return end
 local a,b=GetEntityCoords(ped),GetEntityCoords(vehicle)
 if (a.x-b.x)^2+(a.y-b.y)^2+(a.z-b.z)^2>C.maximumDistance^2 then return end
 local velocity=GetEntityVelocity(vehicle)
 if not driver and velocity.x^2+velocity.y^2+velocity.z^2>C.maximumSpeed^2 then return end
 if op then
  if vehicle~=op.vehicle or target~=op.target or GetEntityModel(vehicle)~=op.model or GetEntityModel(target)~=op.targetModel
   or not current(op.actor) or not current(op.victim) then return end
 end
 local occupied=GetVehiclePedIsIn(target,false)
 if not op or (op.phase~='executing' and op.phase~='confirming') then
  if occupied~=vehicle or GetPedInVehicleSeat(vehicle,data.seat)~=target then return end
 elseif occupied~=0 and (occupied~=vehicle or GetPedInVehicleSeat(vehicle,data.seat)~=target) then return end
 local targetPlayer=playerFor(target)
 local victim=targetPlayer and identity(targetPlayer,target) or nil
 if targetPlayer and not victim then return end
 if op and targetPlayer~=(op.victim and op.victim.player or nil) then return end
 if V.SeatTransfers and (V.SeatTransfers.isActorBusy(player) or targetPlayer and V.SeatTransfers.isActorBusy(targetPlayer)) then return end
 return {mode=mode,actor=actor,victim=victim,vehicle=vehicle,target=target,networkId=data.networkId,targetId=data.targetId,seat=data.seat,
  missingDoor=V.State.isDoorMissing(vehicle,data.seat),model=GetEntityModel(vehicle),targetModel=GetEntityModel(target),description=V.resolve(vehicle)}
end
local function finish(op,success,cancelled)
 if sessions[op.actor.player]~=op then return end
 sessions[op.actor.player]=nil
 if targets[op.target]==op then targets[op.target]=nil end
 -- Release each participant independently; feedback must never strand an owner
 -- lease or leave a pending UI request unresolved.
 if success and op.victim and current(op.victim) then cleanup(V.SeatbeltServer.reset,op.victim.player) end
 local actorCurrent=current(op.actor)
 if actorCurrent then
  cleanup(TriggerClientEvent,'volia:vehicle:extract:ended',op.actor.player,op.id)
 end
 if op.owner then cleanup(TriggerClientEvent,'volia:vehicle:extract:release',op.owner,op.id) end
 if op.pending then local done=op.pending;op.pending=nil;cleanup(done,{ok=true,success=success,cancelled=cancelled==true}) end
 if actorCurrent then cleanup(V.publishOutcome,op.actor.player,'extract',op.description,success,op.id,{seat=op.seat,cancelled=cancelled}) end
end
Volia.UI.Requests.register('vehicle-extract-options',function(player,data,done)
 local occupants={}
 local mode='outside'
 if type(data)~='table' or type(data.networkId)~='number' or data.networkId<1 or data.networkId%1~=0 then return done({ok=false}) end
 local vehicle=NetworkGetEntityFromNetworkId(data.networkId)
 if vehicle==0 or not DoesEntityExist(vehicle) or GetEntityType(vehicle)~=2 then return done({ok=false}) end
 for seat=-1,15 do
  local target=GetPedInVehicleSeat(vehicle,seat)
  if target~=0 and DoesEntityExist(target) then
   local targetId=NetworkGetNetworkIdFromEntity(target)
   local missing=V.State.isDoorMissing(vehicle,seat)
   -- Use the core snapshot; the target owner also checks current native damage
   -- in the prepare handshake before any extraction task is authorized.
   local op=validate(player,{networkId=data.networkId,targetId=targetId,seat=seat,missingDoor=missing})
   if op then
    mode=op.mode
    local label='NPC'
    if op.victim then
     local visible=Volia.Player.Identity.visible(Volia.Player.Identity.capture(op.victim.player,op.victim.character),op.actor.character.id)
     label=visible.label..' · #'..visible.publicId
    end
    occupants[#occupants+1]={seat=seat,targetId=targetId,label=label}
   end
  end
 end
 done({ok=true,networkId=data.networkId,mode=mode,occupants=occupants})
end)
Volia.UI.Requests.register('vehicle-extract-begin',function(player,data,done)
 if stopped or sessions[player] then return done({ok=false,error='Спочатку завершіть поточну дію.'}) end
 local op=validate(player,data)
 if not op or not op.description then return done({ok=false,error='Вибране місце або відкритий транспорт більше недоступні.'}) end
 if targets[op.target] then return done({ok=false,error='Цю людину вже висаджують.'}) end
 if not Volia.Cooldowns.try('vehicle:extract',5000,player) then return done({ok=false,cooldown=true}) end
 sequence=sequence+1
 op.id=('extract:%s:%s:%s'):format(player,GetGameTimer(),sequence);op.started=GetGameTimer();op.phase='reserved'
 sessions[player]=op;targets[op.target]=op
 V.prepareRoleplay(player)
 V.publishCompleted(player,op.mode=='driver' and 'ejectStart' or 'extractStart',op.actor.character,op.description,op.id,{seat=op.seat})
 done({ok=true,sessionId=op.id,mode=op.mode})
end)
local function owned(player,data)
 local op=sessions[player]
 if op and type(data)=='table' and data.sessionId==op.id then return op end
end
Volia.UI.Requests.register('vehicle-extract-execute',function(player,data,done)
 local op=owned(player,data)
 if not op or op.phase~='reserved' then return done({ok=false,cancelled=true}) end
 if not validate(player,op,op) or Volia.Clock.elapsed(op.started)>C.timeoutMs then finish(op,false,true);return done({ok=false,cancelled=true}) end
 local owner=NetworkGetEntityOwner(op.target)
 if type(owner)~='number' or owner<=0 or (op.victim and owner~=op.victim.player) then
  finish(op,false);return done({ok=true,success=false})
 end
 op.owner,op.phase,op.pending,op.stageAt=owner,'preparing',done,GetGameTimer()
 TriggerClientEvent('volia:vehicle:extract:prepare',owner,{id=op.id,networkId=op.networkId,targetId=op.targetId,model=op.model,targetModel=op.targetModel,seat=op.seat,mode=op.mode})
end)
RegisterNetEvent('volia:vehicle:extract:ready',function(id,ready)
 local owner=tonumber(source)
 for player,op in pairs(sessions) do
  if op.id==id and op.phase=='preparing' and owner==op.owner then
   if ready~=true or NetworkGetEntityOwner(op.target)~=owner or not validate(player,op,op) then return finish(op,false) end
   op.phase,op.stageAt='executing',GetGameTimer()
   if op.mode=='driver' then TriggerClientEvent('volia:vehicle:extract:eject',op.owner,op.id) end
   local done=op.pending;op.pending=nil;done({ok=true,execute=true})
   return
  end
 end
end)
Volia.UI.Requests.register('vehicle-extract-confirm',function(player,data,done)
 local op=owned(player,data)
 if not op or op.phase~='executing' then return done({ok=false,cancelled=true}) end
 op.phase,op.pending,op.confirmAt='confirming',done,GetGameTimer()
end)
Volia.UI.Requests.register('vehicle-extract-cancel',function(player,data,done)
 local op=owned(player,data)
 if op then finish(op,false,true) end
 done({ok=true})
end)
-- Only the synchronized seat/vehicle state can confirm the physical outcome.
CreateThread(function()
 while not stopped do
  for player,op in pairs(sessions) do
   if not validate(player,op,op) or Volia.Clock.elapsed(op.started)>C.timeoutMs then finish(op,false,true)
   elseif op.phase=='preparing' and Volia.Clock.elapsed(op.stageAt)>C.prepareTimeoutMs then finish(op,false)
   elseif op.phase=='confirming' and GetVehiclePedIsIn(op.target,false)==0 then finish(op,true)
   elseif op.phase=='confirming' and Volia.Clock.elapsed(op.confirmAt)>2000 then finish(op,false)
   elseif op.phase=='executing' and Volia.Clock.elapsed(op.stageAt)>C.taskTimeoutMs then finish(op,false) end
  end
  Wait(100)
 end
end)
AddEventHandler('playerDropped',function()
 local player=tonumber(source)
 for _,op in pairs(sessions) do if op.actor.player==player or op.owner==player or op.victim and op.victim.player==player then finish(op,false,true) end end
end)
AddEventHandler('onResourceStop',function(resource)
 if resource~=GetCurrentResourceName() then return end
 stopped=true
 for _,op in pairs(sessions) do finish(op,false,true) end
end)
