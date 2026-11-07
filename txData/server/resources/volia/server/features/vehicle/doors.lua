local V=Volia.Vehicle
local S=V.State
local pending,actors,sequence={},{},0
local function protect(fn)
 local ok,err=xpcall(fn,debug.traceback)
 if not ok then Volia.Logger.error('Vehicle door operation failed: '..tostring(err))end
 return ok
end
local function authorized(player,vehicle,op)
 local character,connection=Volia.Player.Context.getPlaying(player)
 local ped=GetPlayerPed(player)
 if not character or not V.State.integer(vehicle,1,2147483647) or not DoesEntityExist(vehicle) or GetEntityType(vehicle)~=2
  or not ped or ped==0 or not DoesEntityExist(ped) or GetEntityHealth(ped)<=0
  or not Volia.Player.Actions.allows('vehicle:doors',{player=player,character=character})
  or GetPlayerRoutingBucket(player)~=GetEntityRoutingBucket(vehicle) then return end
 local occupied=GetVehiclePedIsIn(ped,false)
 local mode=occupied==vehicle and GetPedInVehicleSeat(vehicle,-1)==ped and 'driver' or 'outside'
 if op and op.open and not V.isUnlocked(vehicle)then return end
 if mode=='outside' then
  if occupied~=0 or not V.isUnlocked(vehicle)then return end
  local a,b=GetEntityCoords(ped),GetEntityCoords(vehicle);local speed=GetEntityVelocity(vehicle)
  if (a.x-b.x)^2+(a.y-b.y)^2+(a.z-b.z)^2>64 or speed.x^2+speed.y^2+speed.z^2>0.25 then return end
  -- The client resolves model-specific part anchors. Independently prevent an
  -- outside actor from walking away while its reserved interaction is running.
  if op and op.origin and (a.x-op.origin.x)^2+(a.y-op.origin.y)^2+(a.z-op.origin.z)^2>V.Doors.interactionMovement^2 then return end
 end
 if op and (op.character.id~=character.id or op.connection~=connection or op.ped~=ped or op.mode~=mode
  or op.model~=GetEntityModel(vehicle) or op.identity~=Entity(vehicle).state['volia:vehicle:identity']
  or NetworkGetEntityFromNetworkId(op.networkId)~=vehicle or NetworkGetEntityOwner(vehicle)~=op.owner)then return end
 return character,connection,ped,mode
end
local function finish(op,success,cancelled)
 if pending[op.vehicle]~=op then return end
 pending[op.vehicle]=nil
 if actors[op.player]==op then actors[op.player]=nil end
 protect(function()if DoesEntityExist(op.vehicle)then
  local motion=S.get(op.vehicle,'doorMotion')
  if motion and motion.id==op.id then S.set(op.vehicle,'doorMotion',nil)end
 end end)
 -- Resolve the request before optional roleplay delivery can fail.
 protect(function()if op.done then op.done({ok=true,success=success,cancelled=cancelled==true})end end)
 protect(function()TriggerClientEvent('volia:vehicle:door:ended',op.player,op.id,success==true)end)
 protect(function()
 local character,connection=Volia.Player.Context.getPlaying(op.player)
 if character and character.id==op.character.id and connection==op.connection then
  if success then V.publishCompleted(op.player,op.open and 'openDoor' or 'closeDoor',character,op.description,op.id,{door=op.index})
  elseif not cancelled then V.publishOutcome(op.player,'door',op.description,false,op.id,{door=op.index})end
 end
 end)
end
Volia.UI.Requests.register('vehicle-door-request',function(player,data,done)
 if type(data)~='table' or not S.integer(data.networkId,1,65535) or not S.integer(data.index,0,7) or type(data.open)~='boolean' then
  return done({ok=false,error='Некоректна дія з дверима.'})
 end
 local vehicle=NetworkGetEntityFromNetworkId(data.networkId)
 local character,connection,ped,mode=authorized(player,vehicle)
 local door=character and S.door(vehicle,data.index)
 if not S.doorBones[data.index] or not door or door.broken or type(door.ratio)~='number' then return done({ok=false,error='Ця деталь транспорту зараз недоступна.'})end
 if data.open and not V.isUnlocked(vehicle)then return done({ok=false,error='Спочатку відімкніть транспорт.'})end
 if actors[player] or pending[vehicle] or (V.Repair and V.Repair.isBusy(vehicle))then return done({ok=false,error='Зачекайте завершення руху дверей.'})end
 local owner=NetworkGetEntityOwner(vehicle)
 if not owner or owner<1 then return done({ok=false,error='Транспорт ще не готовий до взаємодії.'})end
 local description=V.resolve(vehicle)
 if not description then return done({ok=false,error='Транспорт недоступний.'})end
 if not Volia.Cooldowns.try(V.actionCooldownKey,V.actionCooldownMilliseconds,player)then return done({ok=true,cooldown=true})end
 if (data.open and door.ratio>=0.9) or (not data.open and door.ratio<=0.01)then return done({ok=true,success=true})end
 V.prepareRoleplay(player)
 sequence=sequence+1
 local op={player=player,vehicle=vehicle,networkId=data.networkId,index=data.index,open=data.open,owner=owner,
  model=GetEntityModel(vehicle),identity=S.ensureIdentity(vehicle),character=character,connection=connection,ped=ped,mode=mode,
  origin=mode=='outside' and GetEntityCoords(ped) or nil,description=description,id=('door:%s:%s:%s'):format(player,GetGameTimer(),sequence),started=GetGameTimer(),phase='preparing'}
 pending[vehicle]=op;actors[player]=op
 local function check()
  local ok=protect(function()
  if pending[vehicle]~=op then return end
  if not authorized(player,vehicle,op)then return finish(op,false,true)end
  local current=S.door(vehicle,op.index)
  if not current or current.broken then return finish(op,false,true)end
  if op.phase=='moving' and type(current.ratio)=='number' and ((op.open and current.ratio>=0.9)or(not op.open and current.ratio<=0.01))then return finish(op,true)end
  local timeout=op.phase=='moving' and V.Doors.motionTimeoutMs or V.Doors.timeoutMs
  if Volia.Clock.elapsed(op.started)>=timeout then return finish(op,false,op.phase~='moving')end
  SetTimeout(100,check)
  end)
  if not ok then finish(op,false,true)end
 end
 SetTimeout(100,check)
 done({ok=true,sessionId=op.id})
end)
Volia.UI.Requests.register('vehicle-door-execute',function(player,data,done)
 local op=actors[player]
 if not op or type(data)~='table' or data.sessionId~=op.id or op.phase~='preparing' then return done({ok=false,cancelled=true})end
 if not authorized(player,op.vehicle,op) or Volia.Clock.elapsed(op.started)>=V.Doors.timeoutMs then
  finish(op,false,true);return done({ok=false,cancelled=true})
 end
 local door=S.door(op.vehicle,op.index)
 if not door or door.broken then finish(op,false,true);return done({ok=false,cancelled=true})end
 op.phase,op.started,op.done='moving',GetGameTimer(),done
 if op.mode=='outside' and op.open and op.index<4 then
  op.done=nil
  if not protect(function()S.set(op.vehicle,'doorMotion',{id=op.id,index=op.index,open=true,task=true})end)then
   finish(op,false,true);return done({ok=false,cancelled=true})
  end
  return done({ok=true,task=true}) -- GTA ped task owns physical opening; observation confirms its result.
 end
 if not protect(function()S.set(op.vehicle,'doorMotion',{id=op.id,index=op.index,open=op.open})end)then finish(op,false,true)end
end)
Volia.UI.Requests.register('vehicle-door-cancel',function(player,data,done)
 local op=actors[player]
 if op and type(data)=='table' and data.sessionId==op.id then finish(op,false,true)end
 done({ok=true})
end)
AddEventHandler('playerDropped',function()
 for _,op in pairs(pending)do if op.player==tonumber(source) or op.owner==tonumber(source)then finish(op,false,true)end end
end)
AddEventHandler('onResourceStop',function(resource)
 if resource==GetCurrentResourceName()then for _,op in pairs(pending)do finish(op,false,true)end end
end)
if type(GetAllVehicles)=='function' then
 for _,vehicle in ipairs(GetAllVehicles())do if S.get(vehicle,'doorMotion')then S.set(vehicle,'doorMotion',nil)end end
end
