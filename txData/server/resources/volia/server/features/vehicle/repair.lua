local V,S=Volia.Vehicle,Volia.Vehicle.State
local sessions,vehicles,sequence={},{},0
V.Repair={isBusy=function(vehicle)return vehicles[vehicle]~=nil end}
Volia.Player.Actions.register('vehicle-repair',function(action,context)
 -- Finishing/cancelling continues the owned session; only a new/competing action is blocked.
 return not sessions[context.player] or action=='vehicle:repair'
  or action=='operation:vehicle-repair-finish' or action=='operation:vehicle-repair-cancel'
end)
local function valid(player,networkId,session)
 local character,connection=Volia.Player.Context.getPlaying(player)
 if not character or not S.integer(networkId,1,65535) or not Volia.Player.Actions.allows('vehicle:repair',{player=player,character=character})then return end
 local ped,vehicle=GetPlayerPed(player),NetworkGetEntityFromNetworkId(math.floor(networkId))
 if ped==0 or vehicle==0 or not DoesEntityExist(ped) or not DoesEntityExist(vehicle) or GetEntityType(vehicle)~=2
  or GetEntityHealth(ped)<=0 or GetVehiclePedIsIn(ped,false)~=0 or GetPlayerRoutingBucket(player)~=GetEntityRoutingBucket(vehicle)then return end
 local a,b=GetEntityCoords(ped),GetEntityCoords(vehicle);local speed=GetEntityVelocity(vehicle)
 if (a.x-b.x)^2+(a.y-b.y)^2+(a.z-b.z)^2>36 or speed.x^2+speed.y^2+speed.z^2>0.25 then return end
 if S.get(vehicle,'doorMotion') or (V.ManeuversServer and V.ManeuversServer.isBusy(vehicle))then return end
 if session and (session.character.id~=character.id or session.connection~=connection or session.ped~=ped or session.vehicle~=vehicle
  or session.model~=GetEntityModel(vehicle) or session.identity~=S.ensureIdentity(vehicle))then return end
 return character,connection,ped,vehicle
end
local function close(session)
 if sessions[session.player]~=session then return end
 sessions[session.player]=nil;vehicles[session.vehicle]=nil
 for _,release in ipairs({session.releaseEngine,session.releaseLocks})do
  local ok,err=pcall(release)
  if not ok then Volia.Logger.error('Repair reservation cleanup failed: '..tostring(err))end
 end
 local sent,failure=pcall(TriggerClientEvent,'volia:vehicle:repair:ended',session.player,session.id)
 if not sent then Volia.Logger.error('Repair completion notification failed: '..tostring(failure))end
end
Volia.UI.Requests.register('vehicle-repair-begin',function(player,data,done)
 if sessions[player]then return done({ok=false,error='Ремонт уже триває.'})end
 local networkId=type(data)=='table' and data.networkId
 local character,connection,ped,vehicle=valid(player,networkId)
 if not character or vehicles[vehicle] or not S.get(vehicle,'condition')then return done({ok=false,error='Підійдіть до нерухомого транспорту.'})end
 if not Volia.Cooldowns.try('vehicle:repair',V.actionCooldownMilliseconds,player)then return done({ok=false,cooldown=true})end
 local token,releaseLocks=V.Locks.reserve(vehicle)
 if not token then return done({ok=false,error='З транспортом уже виконують іншу дію.'})end
 local engine,releaseEngine=V.Engine.reserve(vehicle)
 if not engine then releaseLocks();return done({ok=false,error='З двигуном уже виконують іншу дію.'})end
 sequence=sequence+1
 local session={id=('repair:%s:%s'):format(GetGameTimer(),sequence),player=player,character=character,connection=connection,ped=ped,
  vehicle=vehicle,networkId=networkId,model=GetEntityModel(vehicle),identity=S.ensureIdentity(vehicle),started=GetGameTimer(),releaseLocks=releaseLocks,releaseEngine=releaseEngine}
 sessions[player]=session;vehicles[vehicle]=session
 done({ok=true,sessionId=session.id,durationMs=4000})
end)
Volia.UI.Requests.register('vehicle-repair-finish',function(player,data,done)
 local session=sessions[player]
 if not session or type(data)~='table' or data.sessionId~=session.id then return done({ok=false,cancelled=true})end
 if Volia.Clock.elapsed(session.started)<4000 or Volia.Clock.elapsed(session.started)>12000 or not valid(player,session.networkId,session)then
  close(session);return done({ok=false,cancelled=true})
 end
 local ok,success=pcall(S.repair,session.vehicle)
 close(session)
 if not ok then Volia.Logger.error('Vehicle repair failed: '..tostring(success));success=false end
 if success then
  local published,failure=pcall(Volia.Player.Chat.publishAction,player,'me',(tonumber(session.character.gender)==2 and 'відремонтувала' or 'відремонтував')..' транспорт.',nil,
   {source='vehicle:repair',id=session.id,feedback={type='success',title='Транспорт',message='Транспорт відремонтовано.'}})
  if not published then Volia.Logger.error('Repair roleplay delivery failed: '..tostring(failure))end
 end
 done({ok=success,error=not success and 'Стан транспорту ще не завантажено.' or nil})
end)
Volia.UI.Requests.register('vehicle-repair-cancel',function(player,data,done)
 local session=sessions[player]
 if session and type(data)=='table' and data.sessionId==session.id then close(session)end
 done({ok=true})
end)
CreateThread(function()while true do
 for player,session in pairs(sessions)do
  if Volia.Clock.elapsed(session.started)>12000 or not valid(player,session.networkId,session)then close(session)end
 end
 Wait(next(sessions) and 100 or 500)
end end)
AddEventHandler('playerDropped',function()local session=sessions[tonumber(source)];if session then close(session)end end)
AddEventHandler('onResourceStop',function(resource)if resource==GetCurrentResourceName()then for _,session in pairs(sessions)do close(session)end end end)
