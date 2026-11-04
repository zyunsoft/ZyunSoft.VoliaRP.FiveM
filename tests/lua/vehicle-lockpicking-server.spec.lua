local Runtime=dofile('tests/lua/runtime.lua')
local function fixture()
 local r=Runtime.new();local e=r.env;local s={status=2,allowed=true,roll=true,bucket=0,position={x=1,y=0,z=0},rolls=0,alarms=0,messages={},handlers={},character={id='c1',gender=1}}
 s.connection={};r.load('shared/player/vehicle.lua');r.load('shared/player/vehicle-lockpicking.lua')
 e.Volia.Player.Context={getPlaying=function()if not s.disconnected then return s.character,s.connection end end}
 e.Volia.Player.State={getSelectedCharacterId=function()return s.character.id end}
 e.Volia.Player.Actions={allows=function()return s.allowed end}
 e.Volia.ServiceClient={Server={PlayerConnection={get=function()return s.connection end}}}
 e.Volia.UI={Screens={get=function()return{id='game'}end},Requests={register=function(name,fn)s.handlers[name]=fn end}}
 e.Volia.Cooldowns={try=function()return not s.cooldown end}
 local V=e.Volia.Vehicle
 V.resolve=function(entity)return{entity=entity,type='automobile',class=0}end
 V.checkPolicy=function(name)if name=='lockpick'then s.rolls=s.rolls+1;return s.roll end;return true end
 V.prepareRoleplay=function()end
 V.publishCompleted=function(_,action)s.messages[#s.messages+1]=action end
 V.publishAttempt=function(_,action,_,_,success,_,_,context)s.messages[#s.messages+1]={action=action,success=success,context=context}end
 V.publishCancelled=function()s.messages[#s.messages+1]='cancelled'end
 V.publishOutcome=function()s.messages[#s.messages+1]='unconfirmed'end
 V.Alarm.trigger=function()s.alarms=s.alarms+1;return true end
 e.GetPlayerPed=function(player)return player+10 end
 e.NetworkGetEntityFromNetworkId=function(id)return id==20 and(s.entity or 30)or 0 end
 e.DoesEntityExist=function()return not s.missing end
 e.GetEntityType=function()return 2 end;e.GetEntityModel=function()return s.model or 100 end
 e.GetVehicleType=function()return'automobile'end;e.GetEntityHealth=function()return 200 end
 e.GetVehiclePedIsIn=function()return s.occupied and 30 or 0 end
 e.GetPlayerRoutingBucket=function()return 0 end;e.GetEntityRoutingBucket=function()return s.bucket end
 e.GetEntityCoords=function(id)return id==30 and{x=0,y=0,z=0}or s.position end
 e.GetEntityVelocity=function()return{x=s.speed or 0,y=0,z=0}end
 e.GetVehicleDoorLockStatus=function()return s.status end
 e.SetVehicleDoorsLocked=function(_,value)if not s.deferLock then s.status=value end end
 dofile('tests/lua/vehicle-state-fixture.lua')(r,'server');r.load('server/features/vehicle/locks.lua');r.load('server/features/vehicle/lockpicking.lua')
 V.State.set(30,'condition',{doors={{index=0,broken=false}}},'physics')
 function s.request(name,data,player)
  local response;s.handlers['vehicle-lockpick-'..name](player or 1,data,function(result)response=result end);return response
 end
 function s.begin(player)return s.request('begin',{networkId=20,door=0},player)end
 return r,e,s
end
local r,e,s=fixture();local begin=s.begin();assert(begin.ok and e.Volia.Vehicle.Locks.isBusy(30))
assert(not s.begin(2).ok,'Vehicle reservation excludes another actor')
local toggle;s.handlers['vehicle-locks-toggle'](2,{networkId=20},function(value)toggle=value end)
assert(not toggle.ok and s.status==2,'L cannot race a reserved lock')
r.advance(6000);local result=s.request('finish',{sessionId=begin.sessionId})
assert(result.ok and result.success and s.status==1 and s.rolls==1 and s.alarms==0 and not e.Volia.Vehicle.Locks.isBusy(30))
assert(not s.request('finish',{sessionId=begin.sessionId}).ok and s.rolls==1,'Duplicate completion never rerolls')
r,e,s=fixture();s.roll=false;begin=s.begin();r.advance(6000);result=s.request('finish',{sessionId=begin.sessionId})
assert(result.ok and result.success==false and s.status==2 and s.alarms==1,'Failed roll is a completed action, not a duplicate UI error')
assert(s.messages[#s.messages].context.alarm and not e.Volia.Vehicle.Locks.isBusy(30))
r,e,s=fixture();begin=s.begin();result=s.request('finish',{sessionId=begin.sessionId})
assert(result.cancelled and s.rolls==0 and s.alarms==0,'Premature packets cannot complete the minigame')
r,e,s=fixture();begin=s.begin();s.request('cancel',{sessionId=begin.sessionId});s.request('cancel',{sessionId=begin.sessionId})
assert(s.messages[2]=='cancelled' and #s.messages==2 and s.alarms==0 and not e.Volia.Vehicle.Locks.isBusy(30))
for _,mutate in ipairs({function(s)s.position.x=5 end,function(s)s.allowed=false end,function(s)s.speed=1 end,function(s)s.bucket=1 end,
 function(s)s.character={id='c2'}end,function(s)s.connection={}end,function(s)s.model=200 end,function(s)s.entity=40 end})do
 r,e,s=fixture();begin=s.begin();mutate(s);r.advance(250)
 assert(not e.Volia.Vehicle.Locks.isBusy(30)and s.rolls==0 and s.alarms==0,'Context loss releases the reservation without a random failure')
end
r,e,s=fixture();begin=s.begin();assert(not s.request('finish',{sessionId=begin.sessionId},2).ok);assert(e.Volia.Vehicle.Locks.isBusy(30))
r.emit('playerDropped',1);assert(not e.Volia.Vehicle.Locks.isBusy(30)and #s.messages==1)
r,e,s=fixture();begin=s.begin();r.advance(e.Volia.Vehicle.Lockpicking.timeoutMs+250);assert(not e.Volia.Vehicle.Locks.isBusy(30)and s.rolls==0)
r,e,s=fixture();begin=s.begin();r.emit('onResourceStop',0,'volia');assert(not e.Volia.Vehicle.Locks.isBusy(30))
for _,mutate in ipairs({function(s)s.status=1 end,function(s)s.occupied=true end,function(s)s.allowed=false end,function(s)s.cooldown=true end})do
 r,e,s=fixture();mutate(s);assert(not s.begin().ok and not e.Volia.Vehicle.Locks.isBusy(30))
end
r,e,s=fixture();s.deferLock=true;begin=s.begin();r.advance(6000)
assert(s.request('finish',{sessionId=begin.sessionId})==nil)
s.request('cancel',{sessionId=begin.sessionId});assert(e.Volia.Vehicle.Locks.isBusy(30),'A committed unlock owns its confirmation')
s.status=1;r.advance(100);assert(not e.Volia.Vehicle.Locks.isBusy(30)and s.messages[#s.messages].success)
print('PASS: lockpick authorization, server result, reservations, duplicate completion, cancellation and lifecycle')

for _,doors in ipairs({{},{{index=0,broken=true}},{{index=1,broken=false}}})do
 r,e,s=fixture();e.Volia.Vehicle.State.set(30,'condition',{doors=doors},'physics')
 assert(not s.begin().ok,'Absent, broken or passenger-only doors cannot authorize driver lockpicking')
end
r,e,s=fixture();e.Volia.Vehicle.State.set(30,'condition',nil,'physics')
assert(not s.begin().ok,'Unknown door state is not proof of an intact driver door')
r,e,s=fixture();begin=s.begin()
e.Volia.Vehicle.State.set(30,'condition',{doors={{index=0,broken=true}}},'physics');r.advance(250)
assert(not e.Volia.Vehicle.Locks.isBusy(30) and s.rolls==0 and s.alarms==0,'Losing the driver door cancels and releases the lock')
r,e,s=fixture();s.position={x=-2,y=0,z=0};begin=s.begin();s.position={x=2,y=0,z=0};r.advance(250)
assert(e.Volia.Vehicle.Locks.isBusy(30),'Walking around the car may exceed the old 1.5 m leash')
print('PASS: authoritative driver-door existence, damage interruption and approach distance')

r,e,s=fixture();s.deferLock=true;begin=s.begin();r.advance(6000)
assert(s.request('finish',{sessionId=begin.sessionId})==nil)
s.allowed=false;r.advance(100)
assert(not e.Volia.Vehicle.Locks.isBusy(30),'Knock during lock confirmation releases the reservation')
assert(s.messages[#s.messages]=='cancelled','Knock cancellation is not a failed random attempt')
s.allowed=true;s.deferLock=false
assert(s.begin(2).ok,'Another player may start after the interrupted attempt is released')
print('PASS: action policy is rechecked during lock confirmation')
