local Vehicle=Volia.Vehicle
local Lockpicking=Vehicle.Lockpicking
local sessions,sequence,stopped={},0,false
local function actorMatches(session)
 local character,connection=Volia.Player.Context.getPlaying(session.player)
 return character and character.id==session.character.id and connection==session.connection
  and GetPlayerPed(session.player)==session.ped
end
local function close(session,cancelled)
 if sessions[session.player]~=session then return end
 sessions[session.player]=nil
 session.release()
 if cancelled and actorMatches(session)then
  Vehicle.publishCancelled(session.player,'lockpick',session.character,session.vehicle,session.id)
 end
end
local function validate(player,data,session)
 if type(data)~='table' or type(data.networkId)~='number' or data.networkId%1~=0 or data.networkId<1
  or type(data.door)~='number' or not Lockpicking.doors[data.door]then return end
 local character,connection=Volia.Player.Context.getPlaying(player)
 if not character or not Volia.Player.Actions.allows('vehicle:lockpick',{player=player,character=character})then return end
 local ped,entity=GetPlayerPed(player),NetworkGetEntityFromNetworkId(data.networkId)
 if not ped or ped==0 or entity==0 or not DoesEntityExist(ped)or not DoesEntityExist(entity)
  or GetEntityType(entity)~=2 or GetVehicleType(entity)~='automobile' or GetEntityHealth(ped)<=0
  or GetVehiclePedIsIn(ped,false)~=0 or GetPlayerRoutingBucket(player)~=GetEntityRoutingBucket(entity)then return end
 if session and (not actorMatches(session)or entity~=session.entity or GetEntityModel(entity)~=session.model)then return end
 local status=GetVehicleDoorLockStatus(entity)
 if type(status)~='number' or status<2 then return end
 if not Vehicle.State.hasIntactDoor(entity,data.door) then return end
 local a,b=GetEntityCoords(ped),GetEntityCoords(entity)
 if (a.x-b.x)^2+(a.y-b.y)^2+(a.z-b.z)^2>Lockpicking.maximumDistance^2 then return end
 local velocity=GetEntityVelocity(entity)
 if velocity.x^2+velocity.y^2+velocity.z^2>0.25 then return end
 if Vehicle.ManeuversServer and Vehicle.ManeuversServer.isBusy(entity)then return end
 if session then
  local origin=session.position
  -- The native entry point can be farther from the door bone than menu range.
  -- Let the ped navigate there; do not cancel at 1.5 m from its starting point.
  if (a.x-origin.x)^2+(a.y-origin.y)^2+(a.z-origin.z)^2>Lockpicking.approachRange^2 then return end
 end
 local vehicle=Vehicle.resolve(entity)
 if not vehicle then return end
 return {player=player,ped=ped,entity=entity,character=character,connection=connection,vehicle=vehicle,
  networkId=data.networkId,door=data.door,model=GetEntityModel(entity),position=a}
end
Volia.UI.Requests.register('vehicle-lockpick-begin',function(player,data,done)
 if stopped or sessions[player]then return done({ok=false,error='Спочатку завершіть поточну спробу.'})end
 local session=validate(player,data)
 if not session then return done({ok=false,error='Злом замка зараз недоступний.'})end
 if not Volia.Cooldowns.try('vehicle:lockpick',10000,player)then return done({ok=false,cooldown=true})end
 local reservation,release=Vehicle.Locks.reserve(session.entity)
 if not reservation then return done({ok=false,error='Із замком уже виконують іншу дію.'})end
 sequence=sequence+1
 session.id=('lockpick:%s:%s:%s'):format(player,GetGameTimer(),sequence)
 session.reservation,session.release,session.started=reservation,release,GetGameTimer()
 sessions[player]=session
 Vehicle.prepareRoleplay(player)
 Vehicle.publishCompleted(player,'lockpickStart',session.character,session.vehicle,session.id)
 done({ok=true,sessionId=session.id,durationMs=Lockpicking.minigame.holdDuration*1000})
end)
Volia.UI.Requests.register('vehicle-lockpick-finish',function(player,data,done)
 local session=sessions[player]
 if not session or type(data)~='table' or data.sessionId~=session.id or session.finishing then
  return done({ok=false,error='Спробу злому вже завершено.'})
 end
 local elapsed=Volia.Clock.elapsed(session.started)
 if elapsed<Lockpicking.minigame.holdDuration*1000 or elapsed>Lockpicking.timeoutMs or not validate(player,session,session)then
  close(session,true);return done({ok=false,cancelled=true})
 end
 session.finishing=true
 local ok,success=pcall(Vehicle.checkPolicy,'lockpick',session.character,session.vehicle,{door=session.door})
 if not ok then close(session,true);return done({ok=false,error='Не вдалося перевірити результат злому.'})end
 if not success then
  local alarm=Vehicle.Alarm.trigger(session.entity,{reason='lockpick',player=player,characterId=session.character.id})
  close(session)
  Vehicle.publishAttempt(player,'lockpick',session.character,session.vehicle,false,nil,session.id,{alarm=alarm})
  return done({ok=true,success=false})
 end
 Vehicle.Locks.change(player,{networkId=session.networkId},{targetLocked=false,reservation=session.reservation,
  authorize=function()return sessions[player]==session and validate(player,session,session)~=nil end},function(result)
  if result.cancelled then close(session,true);return done({ok=false,cancelled=true})end
  local current=sessions[player]==session and actorMatches(session)
  close(session)
  if not current then return done({ok=false,cancelled=true})end
  if result.ok and result.allowed then
   Vehicle.publishAttempt(player,'lockpick',session.character,session.vehicle,true,nil,session.id)
   return done({ok=true,success=true})
  end
  Vehicle.publishOutcome(player,'lockpick',session.vehicle,false,session.id,{unconfirmed=true,feedback=false})
  done({ok=false,error=result.error or 'Не вдалося підтвердити відімкнення замка.'})
 end)
end)
Volia.UI.Requests.register('vehicle-lockpick-cancel',function(player,data,done)
 local session=sessions[player]
 if session and type(data)=='table'and data.sessionId==session.id and not session.finishing then close(session,true)end
 done({ok=true})
end)
AddEventHandler('playerDropped',function()local session=sessions[tonumber(source)];if session then close(session)end end)
CreateThread(function()
 while not stopped do
  for player,session in pairs(sessions)do
   if not session.finishing and (Volia.Clock.elapsed(session.started)>Lockpicking.timeoutMs or not validate(player,session,session))then
    close(session,true);TriggerClientEvent('volia:vehicle:lockpick:cancelled',player,session.id)
   end
  end
  Wait(250)
 end
end)
AddEventHandler('onResourceStop',function(resource)
 if resource~=GetCurrentResourceName()then return end
 stopped=true
 for _,session in pairs(sessions)do close(session)end
end)
