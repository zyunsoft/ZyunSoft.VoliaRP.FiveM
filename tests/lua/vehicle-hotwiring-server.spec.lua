local Runtime=dofile('tests/lua/runtime.lua')
local function fixture()
 local r=Runtime.new();local e=r.env
 local s={running=false,driver=11,allowed=true,roll=true,rolls=0,bucket=0,character={id='c1',gender=1},connection={},handlers={},messages={},bag={}}
 r.load('shared/player/vehicle.lua');r.load('shared/player/vehicle-lockpicking.lua');r.load('shared/player/vehicle-hotwiring.lua')
 e.Volia.UI={Screens={get=function()return{id='game'}end},Requests={register=function(name,fn)s.handlers[name]=fn end}}
 e.Volia.Player.Context={getPlaying=function()if not s.disconnected then return s.character,s.connection end end}
 e.Volia.Player.Actions={allows=function()return s.allowed end}
 e.Volia.ServiceClient={Server={PlayerConnection={get=function()return s.connection end}}}
 e.Volia.Cooldowns={try=function()return not s.cooldown end}
 local V=e.Volia.Vehicle
 V.resolve=function(entity)return{entity=entity,type='automobile',class=0}end
 V.checkPolicy=function(name)assert(name=='hotwire');s.rolls=s.rolls+1;return s.roll end
 V.prepareRoleplay=function()end
 V.publishCompleted=function(_,action)s.messages[#s.messages+1]=action end
 V.publishAttempt=function(_,action,_,_,success)s.messages[#s.messages+1]={action=action,success=success}end
 V.publishOutcome=function()s.messages[#s.messages+1]='unconfirmed'end
 V.publishCancelled=function()s.messages[#s.messages+1]='cancelled'end
 e.GetPlayerPed=function(player)return player+10 end
 e.NetworkGetEntityFromNetworkId=function(id)return id==20 and 30 or 0 end
 e.DoesEntityExist=function()return not s.missing end
 e.GetEntityHealth=function()return s.dead and 0 or 200 end
 e.GetEntityType=function()return 2 end;e.GetVehicleType=function()return'automobile'end
 e.GetEntityModel=function()return s.model or 100 end
 e.GetVehiclePedIsIn=function()return s.outside and 0 or 30 end
 e.GetPedInVehicleSeat=function()return s.driver end
 e.GetPlayerRoutingBucket=function()return 0 end;e.GetEntityRoutingBucket=function()return s.bucket end
 e.GetIsVehicleEngineRunning=function()return s.running end
 e.Entity=function()return{state=setmetatable({set=function(_,key,value)s.bag[key]=value end},{__index=s.bag})}end
 dofile('tests/lua/vehicle-state-fixture.lua')(r,'server');r.load('server/features/vehicle/engine.lua');dofile('tests/lua/vehicle-state-fixture.lua')(r,'server');r.load('server/features/vehicle/alarm.lua');r.load('server/features/vehicle/hotwiring.lua')
 function s.request(name,data,player)
  local result;s.handlers[name](player or 1,data,function(value)result=value end,{id='ordinary'})
  return function()return result end
 end
 function s.begin()return s.request('vehicle-hotwire-begin',{networkId=20})()end
 function s.finish(id)return s.request('vehicle-hotwire-finish',{sessionId=id})()end
 function s.alarm()return s.bag[V.Alarm.stateKey]end
 V.Alarm.trigger(30,{reason='lockpick'})
 return r,e,s
end
local r,e,s=fixture();local start=s.begin();assert(start.ok and e.Volia.Vehicle.Engine.isBusy(30))
assert(not s.request('vehicle-engine-request',{networkId=20,running=true})().ok,'Ordinary ignition cannot race the minigame')
r.advance(4000);local grant=s.finish(start.sessionId)
assert(grant.ok and grant.allowed and s.alarm() and s.rolls==1,'A grant does not silence the alarm or announce success')
assert(s.finish(start.sessionId).cancelled and s.rolls==1,'Finish cannot reroll or issue another grant')
local confirm=s.request('vehicle-engine-confirm',{token=grant.token});r.advance(100)
assert(confirm()==nil and s.alarm(),'Confirmation waits for the actual engine state')
s.running=true;r.advance(100)
assert(confirm().ok and not s.alarm() and s.messages[#s.messages].success and not e.Volia.Vehicle.Engine.isBusy(30))
r,e,s=fixture();s.roll=false;start=s.begin();r.advance(4000);grant=s.finish(start.sessionId)
assert(grant.ok and not grant.allowed and s.rolls==1 and s.alarm() and s.messages[#s.messages].success==false and not e.Volia.Vehicle.Engine.isBusy(30))
r,e,s=fixture();start=s.begin();assert(s.finish(start.sessionId).cancelled and s.rolls==0 and s.alarm())
for _,mutate in ipairs({function(s)s.driver=12 end,function(s)s.outside=true end,function(s)s.dead=true end,function(s)s.allowed=false end,
 function(s)s.bucket=1 end,function(s)s.character={id='c2'}end,function(s)s.connection={}end,function(s)s.model=101 end,function(s)s.running=true end})do
 r,e,s=fixture();start=s.begin();mutate(s);r.advance(250)
 assert(not e.Volia.Vehicle.Engine.isBusy(30)and s.rolls==0 and s.alarm(),'Context loss cancels without silencing the alarm')
end
r,e,s=fixture();start=s.begin();r.advance(4000);grant=s.finish(start.sessionId)
s.request('vehicle-hotwire-cancel',{sessionId=start.sessionId});assert(not e.Volia.Vehicle.Engine.isBusy(30))
assert(not s.request('vehicle-engine-confirm',{token=grant.token})().ok and s.alarm(),'Cancel revokes an unused grant')
r,e,s=fixture();start=s.begin();r.advance(4000);grant=s.finish(start.sessionId);confirm=s.request('vehicle-engine-confirm',{token=grant.token})
r.advance(5100);assert(not confirm().ok and s.alarm() and s.messages[#s.messages]=='unconfirmed' and not e.Volia.Vehicle.Engine.isBusy(30))
r,e,s=fixture();start=s.begin();r.advance(4000);grant=s.finish(start.sessionId);confirm=s.request('vehicle-engine-confirm',{token=grant.token})
s.running=true;e.Volia.Vehicle.Engine.flush(1);r.advance(100)
assert(confirm().ok and not s.alarm(),'Early RP flush cannot invalidate the pending ignition confirmation')
r,e,s=fixture();start=s.begin();r.emit('playerDropped',1);assert(not e.Volia.Vehicle.Engine.isBusy(30))
r,e,s=fixture();start=s.begin();r.emit('onResourceStop',0,'volia');assert(not e.Volia.Vehicle.Engine.isBusy(30))
for _,mutate in ipairs({function(s)s.running=true end,function(s)s.driver=12 end,function(s)s.allowed=false end,function(s)s.cooldown=true end})do
 r,e,s=fixture();mutate(s);assert(not s.begin().ok and not e.Volia.Vehicle.Engine.isBusy(30))
end
print('PASS: hotwire grants, driver-only policy, one roll, alarm stops only on confirmed ignition, lifecycle and reservations')
