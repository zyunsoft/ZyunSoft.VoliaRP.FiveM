local Vehicle=Volia.Vehicle
local Config=Vehicle.Hotwiring
local sessions,sequence,stopped={},0,false
local function validate(player,data,session)
 if type(data)~='table' or type(data.networkId)~='number' or data.networkId<1 or data.networkId%1~=0 then return end
 local character,connection=Volia.Player.Context.getPlaying(player)
 if not character or not Volia.Player.Actions.allows('vehicle:hotwire',{player=player,character=character}) then return end
 local ped,entity=GetPlayerPed(player),NetworkGetEntityFromNetworkId(data.networkId)
 if ped==0 or entity==0 or not DoesEntityExist(ped) or not DoesEntityExist(entity) or GetEntityHealth(ped)<=0
  or GetEntityType(entity)~=2 or GetVehicleType(entity)~='automobile' or GetVehiclePedIsIn(ped,false)~=entity
  or GetPedInVehicleSeat(entity,-1)~=ped or GetPlayerRoutingBucket(player)~=GetEntityRoutingBucket(entity) then return end
 if session and (session.ped~=ped or session.entity~=entity or session.model~=GetEntityModel(entity)
  or session.character.id~=character.id or session.connection~=connection) then return end
 if not session or not session.finishing then
  local running=GetIsVehicleEngineRunning(entity)
  if running~=false and running~=0 then return end
 end
 local vehicle=Vehicle.resolve(entity)
 if not vehicle then return end
 return {player=player,ped=ped,entity=entity,networkId=data.networkId,model=GetEntityModel(entity),character=character,connection=connection,vehicle=vehicle}
end
local function close(session,cancelled,keepGrant)
 if sessions[session.player]~=session then return end
 sessions[session.player]=nil
 if not keepGrant then Vehicle.Engine.cancel(session.player,session.id) end
 session.release()
 if cancelled then
  local character,connection=Volia.Player.Context.getPlaying(session.player)
  if character and character.id==session.character.id and connection==session.connection then
   Vehicle.publishCancelled(session.player,'hotwire',session.character,session.vehicle,session.id)
  end
 end
end
Volia.UI.Requests.register('vehicle-hotwire-begin',function(player,data,done)
 if stopped or sessions[player] then return done({ok=false,error='Спочатку завершіть поточну дію.'}) end
 local session=validate(player,data)
 if not session then return done({ok=false,error='Злом запалювання доступний водію заглушеного автомобіля.'}) end
 if not Volia.Cooldowns.try('vehicle:hotwire',5000,player) then return done({ok=false,cooldown=true}) end
 local reservation,release=Vehicle.Engine.reserve(session.entity)
 if not reservation then return done({ok=false,error='З двигуном уже виконують іншу дію.'}) end
 sequence=sequence+1
 session.id=('hotwire:%s:%s:%s'):format(player,GetGameTimer(),sequence)
 session.reservation,session.release,session.started=reservation,release,GetGameTimer()
 sessions[player]=session
 Vehicle.prepareRoleplay(player)
 Vehicle.publishCompleted(player,'hotwireStart',session.character,session.vehicle,session.id)
 done({ok=true,sessionId=session.id})
end)
Volia.UI.Requests.register('vehicle-hotwire-finish',function(player,data,done)
 local session=sessions[player]
 if not session or type(data)~='table' or data.sessionId~=session.id or session.finishing then return done({ok=false,cancelled=true}) end
 local elapsed=Volia.Clock.elapsed(session.started)
 if elapsed<Config.minigame.holdDuration*1000 or elapsed>Config.timeoutMs or not validate(player,session,session) then
  close(session,true);return done({ok=false,cancelled=true})
 end
 session.finishing=true
 Vehicle.Engine.request(player,{networkId=session.networkId,running=true},{id=session.id},{reservation=session.reservation,
  authorize=function(character,vehicle)
   return sessions[player]==session and validate(player,session,session)~=nil and Vehicle.checkPolicy('hotwire',character,vehicle,{running=true})
  end,
  report=function(success,_,_,_,context)
   if sessions[player]~=session then return end
   local current=validate(player,session,session)
   close(session,nil,true)
   if not current then return end
   if context and context.unconfirmed then
    Vehicle.publishOutcome(player,'hotwire',session.vehicle,false,session.id,{unconfirmed=true,feedback=false})
   else Vehicle.publishAttempt(player,'hotwire',session.character,session.vehicle,success,nil,session.id) end
  end,
 },function(result)
  if not result.ok or not result.allowed then close(session,true) end
  done(result)
 end)
end)
Volia.UI.Requests.register('vehicle-hotwire-cancel',function(player,data,done)
 local session=sessions[player]
 if session and type(data)=='table' and data.sessionId==session.id then close(session,true) end
 done({ok=true})
end)
CreateThread(function()
 while not stopped do
  for player,session in pairs(sessions) do
   if Volia.Clock.elapsed(session.started)>Config.timeoutMs or not validate(player,session,session) then
    close(session,true);TriggerClientEvent('volia:vehicle:hotwire:cancelled',player,session.id)
   end
  end
  Wait(250)
 end
end)
AddEventHandler('playerDropped',function()local session=sessions[tonumber(source)];if session then close(session) end end)
AddEventHandler('onResourceStop',function(resource)
 if resource~=GetCurrentResourceName() then return end
 stopped=true
 for _,session in pairs(sessions) do close(session) end
end)
