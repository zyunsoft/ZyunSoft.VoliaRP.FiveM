local Runtime=dofile('tests/lua/runtime.lua')
local function fixture()
 local r=Runtime.new();local e=r.env
 local s={handlers={},characters={{id='c1'},{id='c2',firstName='Ірина',lastName='Коваль',gender=2}},connections={{},{}},seat=12,owner=2,messages={}}
 r.players={[1]='actor',[2]='victim'}
 r.load('shared/player/vehicle.lua');r.load('shared/player/vehicle-extraction.lua')
 e.Volia.UI={Requests={register=function(name,fn)s.handlers[name]=fn end}}
 e.Volia.Player.Context={getPlaying=function(player)return s.characters[player],s.connections[player]end}
 e.Volia.Player.Actions={allows=function()return not s.blocked end}
 e.Volia.Player.ChatAcquaintanceResolver={isAcquainted=function(target,viewer)assert(target=='c2'and viewer=='c1');return s.known end}
 r.load('server/core/player/identity.lua')
 e.Volia.Cooldowns={try=function()return not s.cooldown end}
 local V=e.Volia.Vehicle
 V.SeatbeltServer={reset=function(player)assert(player==2);s.beltReset=true end}
 V.resolve=function(entity)return{entity=entity,type='automobile',class=0}end
 V.prepareRoleplay=function()end
 V.publishCompleted=function(_,action)s.messages[#s.messages+1]={action=action}end
 V.publishOutcome=function(_,action,_,success,_,context)s.messages[#s.messages+1]={action=action,success=success,cancelled=context.cancelled}end
 e.GetPlayerPed=function(player)return player+10 end
 e.NetworkGetEntityFromNetworkId=function(id)return id==20 and 30 or id==22 and 12 or 0 end
 e.NetworkGetNetworkIdFromEntity=function(ped)return ped==12 and 22 or 20 end
 e.NetworkGetEntityOwner=function()return s.owner end
 e.DoesEntityExist=function()return not s.missing end
 e.GetEntityType=function(entity)return entity==30 and 2 or 1 end
 e.GetEntityHealth=function()return s.dead and 0 or 200 end
 e.GetEntityModel=function(entity)return entity+(s.changedModel and 1 or 0) end
 e.GetVehiclePedIsIn=function(ped)return ped==11 and s.seated and 30 or ped==12 and not s.outside and 30 or 0 end
 e.GetPedInVehicleSeat=function(_,seat)return seat==-1 and s.driver and 11 or seat==0 and s.seat or 0 end
 e.GetVehicleDoorLockStatus=function()return s.locked and 2 or 1 end
 e.GetPlayerRoutingBucket=function()return 0 end;e.GetEntityRoutingBucket=function()return s.bucket or 0 end
 e.GetEntityCoords=function()return{x=0,y=0,z=0}end
 e.GetEntityVelocity=function()return{x=s.speed or 0,y=0,z=0}end
 dofile('tests/lua/vehicle-state-fixture.lua')(r,'server')
 r.load('server/features/vehicle/extraction.lua')
 function s.request(name,data,player)local result;s.handlers['vehicle-extract-'..name](player or 1,data,function(value)result=value end);return function()return result end end
 function s.begin()return s.request('begin',{networkId=20,targetId=22,seat=0})()end
 function s.execute(id)local result=s.request('execute',{sessionId=id});r.emit('volia:vehicle:extract:ready',s.owner,id,true);return result end
 return r,e,s
end
local r,e,s=fixture()
local options=s.request('options',{networkId=20})()
assert(options.occupants[1].label=='Незнайомка · #2' and options.occupants[1].seat==0)
s.characters[2].gender=1;assert(s.request('options',{networkId=20})().occupants[1].label=='Незнайомець · #2')
s.known=true;assert(s.request('options',{networkId=20})().occupants[1].label=='Ірина Коваль · #2')
r.players[2]=nil;assert(s.request('options',{networkId=20})().occupants[1].label=='NPC')
r,e,s=fixture();local start=s.begin();assert(start.ok and s.messages[1].action=='extractStart')
assert(not s.begin().ok,'Actor cannot overlap extraction sessions')
local execution=s.request('execute',{sessionId=start.sessionId})
r.emit('volia:vehicle:extract:ready',1,start.sessionId,true);assert(execution()==nil,'Only the target owner can acknowledge')
r.emit('volia:vehicle:extract:ready',2,start.sessionId,true);assert(execution().execute)
local result=s.request('confirm',{sessionId=start.sessionId});r.advance(100);assert(result()==nil,'A client report cannot substitute for physical extraction')
s.outside=true;r.advance(100);assert(result().success and s.messages[2].success)
local releases=0;for _,event in ipairs(r.sent)do if event.event=='volia:vehicle:extract:release'then releases=releases+1 end end
assert(releases==1 and #s.messages==2)
assert(not s.request('confirm',{sessionId=start.sessionId})().ok,'Confirmation is one-shot')
for _,mutate in ipairs({function(s)s.locked=true end,function(s)s.speed=1 end,function(s)s.seat=99 end,function(s)s.dead=true end,
 function(s)s.blocked=true end,function(s)s.bucket=1 end,function(s)s.changedModel=true end,
 function(s)s.characters[2]={id='replacement'}end,function(s)s.connections[2]={}end})do
 r,e,s=fixture();start=s.begin();mutate(s);r.advance(100)
 assert(s.messages[2].cancelled and not s.request('execute',{sessionId=start.sessionId})().ok,'Changed context must revoke extraction')
end
for _,mutate in ipairs({function(s)s.locked=true end,function(s)s.speed=1 end,function(s)s.seat=99 end,function(s)s.cooldown=true end})do
 r,e,s=fixture();mutate(s);assert(not s.begin().ok)
end
r,e,s=fixture();start=s.begin();execution=s.request('execute',{sessionId=start.sessionId});r.advance(2600)
assert(execution().success==false,'An unavailable owner cannot leave the request hanging')
r,e,s=fixture();start=s.begin();s.execute(start.sessionId);result=s.request('confirm',{sessionId=start.sessionId});r.advance(2200)
assert(result().success==false,'Remaining seated is a factual failure')
for _,event in ipairs({'playerDropped','onResourceStop'})do
 r,e,s=fixture();start=s.begin();s.execute(start.sessionId);r.emit(event,2,'volia')
 assert(s.messages[2].cancelled and not s.request('execute',{sessionId=start.sessionId})().ok)
end
print('PASS: extraction identity visibility, seat pinning, owner handshake, physical outcome and cleanup')
-- The server derives driver authority from the actual seat, never from NUI mode.
r,e,s=fixture();s.seated=true;s.driver=true;s.locked=true;s.speed=15
options=s.request('options',{networkId=20})()
assert(options.mode=='driver' and #options.occupants==1 and options.occupants[1].seat==0)
start=s.begin();assert(start.mode=='driver' and s.messages[1].action=='ejectStart')
execution=s.execute(start.sessionId);assert(execution().execute)
local ejected=0;for _,event in ipairs(r.sent)do if event.event=='volia:vehicle:extract:eject'then assert(event.player==2);ejected=ejected+1 end end
assert(ejected==1 and not s.beltReset,'Only the target owner executes; failed attempts retain the belt')
result=s.request('confirm',{sessionId=start.sessionId});r.advance(100);assert(result()==nil)
s.outside=true;r.advance(100);assert(result().success and s.beltReset)
r,e,s=fixture();s.seated=true
assert(not s.request('begin',{networkId=20,targetId=22,seat=0,mode='driver'})().ok,'Passengers cannot forge driver authority')
r,e,s=fixture();s.seated=true;s.driver=true;start=s.begin();s.driver=false;r.advance(100)
assert(s.messages[2].cancelled,'Changing the driver revokes the session')

-- Feedback and belt failures must not strand remote leases or pending requests.
for _,failure in ipairs({'feedback','belt','delivery'}) do
 r,e,s=fixture();start=s.begin();s.execute(start.sessionId)
 result=s.request('confirm',{sessionId=start.sessionId})
 if failure=='feedback' then e.Volia.Vehicle.publishOutcome=function()error('chat unavailable')end
 elseif failure=='belt' then e.Volia.Vehicle.SeatbeltServer.reset=function()error('belt unavailable')end
 else local send=e.TriggerClientEvent;e.TriggerClientEvent=function(event,...)
  if event=='volia:vehicle:extract:ended' then error('actor delivery unavailable') end
  return send(event,...)
 end end
 s.outside=true;r.advance(100)
 assert(result() and result().success,'Cleanup must complete the pending confirmation independently')
 local released=false
 for _,event in ipairs(r.sent) do if event.event=='volia:vehicle:extract:release' then released=true end end
 assert(released and #r.logs>0,'Release the owner lease and diagnose the failed side effect')
 s.outside=false;assert(s.begin().ok,'The reservation must be available after failed side effects')
end

r,e,s=fixture();s.locked=true
assert(not s.request('begin',{networkId=20,targetId=22,seat=0,missingDoor=true})().ok,'Client claims cannot bypass the authoritative door state')
e.Volia.Vehicle.State.set(30,'condition',{doors={{index=1,broken=true}}},'physics')
start=s.request('begin',{networkId=20,targetId=22,seat=0,missingDoor=true})();assert(start.ok)
execution=s.request('execute',{sessionId=start.sessionId});assert(execution()==nil)
r.emit('volia:vehicle:extract:ready',1,start.sessionId,true);assert(execution()==nil)
r.emit('volia:vehicle:extract:ready',2,start.sessionId,false);assert(execution().success==false,'Missing door claims require independent target-owner confirmation')
