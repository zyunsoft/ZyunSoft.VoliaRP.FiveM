local Runtime=dofile('tests/lua/runtime.lua')
local function fixture()
 local r=Runtime.new();local e=r.env;local s={character={id='c',gender=1},connection={},owner=1,driver=true,occupied=20,locked=false,messages={}}
 local handlers={}
 r.load('shared/player/vehicle.lua');r.load('shared/player/vehicle-presentation.lua')
 e.Volia.UI={Requests={register=function(name,fn)handlers[name]=fn end}}
 e.Volia.Player.Context={getPlaying=function()return s.character,s.connection end}
 e.Volia.Player.Actions={allows=function()return not s.blocked end}
 e.Volia.Player.Chat={publishAction=function(_,kind,text,_,options)s.messages[#s.messages+1]={kind=kind,text=text,options=options};return true end}
 e.Volia.Cooldowns={try=function()return not s.cooldown end}
 e.GetPlayerPed=function()return 10 end;e.GetEntityHealth=function()return s.dead and 0 or 100 end
 e.DoesEntityExist=function()return not s.deleted end;e.GetEntityType=function()return 2 end
 e.GetEntityModel=function()return s.model or 100 end
 e.GetVehiclePedIsIn=function()return s.occupied end;e.GetPedInVehicleSeat=function()return s.driver and 10 or 11 end
 e.GetVehicleDoorLockStatus=function()return s.locked and 2 or 1 end
 e.GetPlayerRoutingBucket=function()return 0 end;e.GetEntityRoutingBucket=function()return s.bucket or 0 end
 e.GetEntityCoords=function(entity)return{x=entity==10 and (s.distance or 0) or 0,y=0,z=0}end
 e.GetEntityVelocity=function()return{x=s.speed or 0,y=0,z=0}end
 e.NetworkGetEntityFromNetworkId=function(id)return id==42 and 20 or 0 end;e.NetworkGetEntityOwner=function()return s.owner end
 dofile('tests/lua/vehicle-state-fixture.lua')(r,'server')
 local V=e.Volia.Vehicle;V.resolve=function()return{class=0,type='automobile'}end
 r.load('server/features/vehicle/chat.lua');r.load('server/features/vehicle/doors.lua')
 function s.condition(index,ratio,broken)V.State.set(20,'condition',{body=800,doors={{index=index,ratio=ratio,broken=broken==true}}},'physics')end
 s.condition(4,0)
 function s.call(name,data,player)
  local result;handlers[name](player or 1,data,function(v)result=v end);return function()return result end
 end
 function s.begin(data,player)return s.call('vehicle-door-request',data or {networkId=42,index=4,open=true},player)end
 function s.execute(id)return s.call('vehicle-door-execute',{sessionId=id})end
 function s.request(data)
  local begin=s.begin(data);local value=begin()
  return value and value.sessionId and s.execute(value.sessionId) or begin
 end
 return r,e,s,V.State
end
local r,e,s,S=fixture();local result=s.request()
assert(not result() and S.get(20,'doorMotion').open,'Driver command runs after authorization')
r.advance(1000);assert(not result() and #s.messages==0,'No success before actual physics observation')
s.condition(4,1);r.advance(100)
assert(result().success and S.get(20,'doorMotion')==nil and #s.messages==2)
assert(s.messages[1].kind=='me' and s.messages[2].kind=='do','Core RP delivery owns chat settings and toast feedback')
S.set(20,'appearance',{},'physics');local dto=S.snapshot(20)
assert(dto.values.condition.doors[1].ratio==1 and dto.values.doorMotion==nil,'Only actual open state persists, never an in-flight command')
result=s.request({networkId=42,index=4,open=false});s.condition(4,0);r.advance(100);assert(result().success)
for _,mutate in ipairs({function(s)s.driver=false end,function(s)s.blocked=true end,function(s)s.dead=true end,function(s)s.bucket=1 end,
 function(s)s.owner=-1 end,function(s)s.locked=true end})do
 r,e,s,S=fixture();mutate(s);assert(not s.request()().ok and not S.get(20,'doorMotion'))
end
r,e,s,S=fixture();s.occupied=0;s.locked=false;result=s.request();s.condition(4,1);r.advance(100);assert(result().success,'Unlocked nearby vehicle is accessible outside')
for _,mutate in ipairs({function(s)s.distance=9 end,function(s)s.speed=1 end})do
 r,e,s,S=fixture();s.occupied=0;s.locked=false;mutate(s);assert(not s.request()().ok)
end
for _,data in ipairs({{networkId=42,index=8,open=true},{networkId=42,index=0,open=true},{networkId=42,index=4,open='yes'}})do
 r,e,s,S=fixture();assert(not s.request(data)().ok)
end
r,e,s,S=fixture();s.condition(4,0,true);assert(not s.request()().ok,'Detached hood cannot be opened')
for _,mutate in ipairs({function(s)s.driver=false end,function(s)s.connection={}end,function(s)s.owner=2 end,function(s)s.model=200 end})do
 r,e,s,S=fixture();result=s.request();mutate(s);r.advance(100)
 assert(result().cancelled and not S.get(20,'doorMotion'),'Context loss cancels the command')
end
r,e,s,S=fixture();result=s.request();assert(not s.request()().ok);r.advance(6100)
assert(result().success==false and not S.get(20,'doorMotion') and #s.messages==1,'Timeout reports factual failure and releases the vehicle')
r,e,s,S=fixture();result=s.request();r.emit('onResourceStop',0,'volia');assert(result().cancelled and not S.get(20,'doorMotion'))
print('PASS: door driver/outside authorization, lock/physical guards, confirmation, RP feedback, persistence, timeout and cancellation')

r,e,s,S=fixture()
local originalSet=S.set
S.set=function(entity,name,value,...)
 if name=='doorMotion' and value then error('injected publish failure')end
 return originalSet(entity,name,value,...)
end
result=s.request();assert(result().cancelled,'Publish failure resolves the request')
S.set=originalSet;result=s.request();assert(not result(),'Publish failure releases the vehicle reservation')
s.condition(4,1)
e.Volia.Vehicle.publishCompleted=function()error('injected RP failure')end
r.advance(100)
assert(result().success and not S.get(20,'doorMotion'),'RP failure cannot strand the request or command')
result=s.request({networkId=42,index=4,open=false});assert(not result(),'Vehicle remains usable after RP failure')
print('PASS: command publication and optional feedback failures release the operation')

r,e,s,S=fixture();s.condition(7,0)
assert(not s.request({networkId=42,index=7,open=true})().ok and not S.get(20,'doorMotion'),'Legacy snapshots cannot authorize an unmapped duplicate panel')


r,e,s,S=fixture()
local begin=s.begin()()
assert(begin.sessionId and not S.get(20,'doorMotion'),'Reservation alone never opens the part')
assert(not s.begin(nil,2)().ok,'Another actor cannot reserve the same vehicle during preparation')
s.locked=true;r.advance(100)
assert(s.execute(begin.sessionId)().cancelled and not S.get(20,'doorMotion'),'Locking the car revokes the opening attempt')
s.locked=false;begin=s.begin()();s.blocked=true;r.advance(100)
assert(s.execute(begin.sessionId)().cancelled,'Knock revokes the pending preparation')
s.blocked=false;begin=s.begin()();s.call('vehicle-door-cancel',{sessionId=begin.sessionId})
assert(s.execute(begin.sessionId)().cancelled and s.begin()().sessionId,'Cancellation releases the reservation')
r,e,s,S=fixture();s.locked=true
assert(not s.begin()().ok,'Locked car cannot be opened even by its driver')
s.condition(4,1)
assert(s.begin({networkId=42,index=4,open=false})().sessionId,'Driver may close an already open part when locked')
print('PASS: reserved interactions, lock/knock interruption, cancellation and driver lock guard')

r,e,s,S=fixture();s.occupied=0
local reserved=s.begin()();assert(reserved.sessionId)
s.distance=3;r.advance(100)
assert(s.execute(reserved.sessionId)().cancelled and not S.get(20,'doorMotion'),
 'Server cancels an outside actor leaving the reserved interaction even inside the general vehicle radius')
print('PASS: outside interaction movement is independently checked on the server')

r,e,s,S=fixture();s.occupied=0;s.condition(0,0)
local reserved=s.begin({networkId=42,index=0,open=true})()
local permission=s.execute(reserved.sessionId)()
assert(permission.ok and permission.task and S.get(20,'doorMotion').task==true,
 'Outside door opening grants the GTA ped task and an observation-only marker for its network owner')
assert(#s.messages==0,'Authorization cannot claim a completed opening')
s.condition(0,1);r.advance(100)
assert(#s.messages==2 and s.messages[1].kind=='me','Observed native task result produces the factual roleplay')
local ended
for _,event in ipairs(r.sent)do if event.event=='volia:vehicle:door:ended' then ended=event end end
assert(ended and ended.args[1]==reserved.sessionId and ended.args[2]==true,'Actor is released only after the requested door actually opens')
print('PASS: native ped opening authorization, no competing motion command and observed completion')
