local Runtime=dofile('tests/lua/runtime.lua')
local bags={}
local function boot()
 local r=Runtime.new();local e=r.env;local s={owner=1,model=100,bucket=0,character='char',connection={},engine=false,locks=2,writes=0}
 r.load('shared/player/vehicle.lua');r.load('shared/vehicle/state.lua');r.load('shared/core/cooldowns.lua')
 e.DoesEntityExist=function(v)return v==20 end;e.GetEntityType=function()return 2 end
 e.GetEntityModel=function()return s.model end;e.GetEntityCoords=function()return{x=10,y=20,z=30}end
 e.GetEntityRotation=function()return{x=0,y=0,z=45}end
 e.GetEntityRoutingBucket=function()return s.bucket end;e.GetPlayerRoutingBucket=function()return 0 end
 e.NetworkGetEntityOwner=function()return s.owner end;e.NetworkGetEntityFromNetworkId=function(id)return id==42 and 20 or 0 end
 e.GetIsVehicleEngineRunning=function()return s.engine end;e.GetVehicleDoorLockStatus=function()return s.locks end
 e.SetVehicleDoorsLocked=function(_,v)s.locks=v end
 e.SetEntityRoutingBucket=function(_,v)s.bucket=v end;e.SetEntityCoords=function()s.moved=true end;e.SetEntityRotation=function()end
 e.Entity=function(entity)
  bags[entity]=bags[entity] or {}
  return{state=setmetatable({set=function(_,key,value)s.writes=s.writes+1;bags[entity][key]=e.Volia.Vehicle.State.copy(value)end},{__index=bags[entity]})}
 end
 e.Volia.Player.Context={getPlaying=function()return {id=s.character},s.connection end}
 e.Volia.Player.Actions={allows=function()return true end}
 e.GetPlayerPed=function()return 11 end;e.GetEntityHealth=function()return 200 end;e.GetVehiclePedIsIn=function()return 20 end
 r.load('shared/vehicle/synchronization.lua');r.load('server/core/vehicle/state.lua')
 function s.begin(player)
  r.advance(1000);r.emit('volia:vehicle:state:begin',player or 1,42,9)
  return r.sent[#r.sent]
 end
 return r,e,s,e.Volia.Vehicle.State
end
local r,e,s,S=boot()
assert(S.snapshot(20)==nil,'Incomplete physics state cannot overwrite a saved service record')
local reply=s.begin();assert(reply.event=='volia:vehicle:state:baseline')
local token=reply.args[3]
assert(reply.args[5].values.engineRunning==false and reply.args[5].values.lockStatus==2)
local condition={body=300,engine=200,doors={{index=0,broken=true}},deformation={{at={x=1,y=2,z=0},value={x=-0.1,y=-0.2,z=0}}}}
r.emit('volia:vehicle:state:observe',1,42,token,{condition=condition,appearance={plate='TEST'},fuel={current=20,capacity=65}})
assert(S.get(20,'condition').body==300)
condition.body=999;assert(S.get(20,'condition').body==300,'Native payload is not retained by reference')
S.set(20,'signals','hazards');S.set(20,'alarm',{id='alarm',expiresAt=os.time()+30})
S.set(20,'maneuver',{id='move',player=1,action='push',handbrakeDriver={player=1,held=true}})
local snapshot=S.snapshot(20)
assert(snapshot.version==1 and snapshot.model==100 and snapshot.values.signals=='hazards' and snapshot.values.alarm)
assert(snapshot.values.placement.position.x==10 and snapshot.values.maneuver==nil and snapshot.networkId==nil)
snapshot.values.condition.body=888;assert(S.get(20,'condition').body==300)
local before=s.writes
r.emit('volia:vehicle:state:observe',1,42,token,{condition={body=500},lockStatus=1})
assert(s.writes==before,'Unknown authority fields reject the entire observation atomically')
r.emit('volia:vehicle:state:observe',1,42,token,{condition={body=0/0}})
r.emit('volia:vehicle:state:observe',2,42,token,{condition={body=500}})
assert(s.writes==before,'NaN and non-owner packets cannot mutate state')
s.connection={};r.emit('volia:vehicle:state:observe',1,42,token,{condition={body=500}});assert(s.writes==before)
s.character='new';local newReply=s.begin();local newToken=newReply.args[3];assert(newToken~=token)
r.emit('volia:vehicle:state:observe',1,42,token,{condition={body=500}});assert(S.get(20,'condition').body==300)
s.bucket=1;r.emit('volia:vehicle:state:observe',1,42,newToken,{condition={body=500}});assert(S.get(20,'condition').body==300);s.bucket=0
local saved=S.snapshot(20);saved.values.engineRunning=false;saved.values.signals='left'
assert(not S.restore(20,{version=99,model=100,values={}}))
assert(not S.restore(20,{version=1,model=999,values={}}))
assert(S.restore(20,saved) and S.get(20,'engineRunning')==false and S.get(20,'signals')=='left' and S.get(20,'maneuver')==nil)
r.emit('volia:vehicle:state:observe',1,42,newToken,{condition={body=500}});assert(S.get(20,'condition').body==300,'Restore invalidates prior physics leases')
-- Simulate restart while the external network entity survives.
r,e,s,S=boot();local restart=s.begin();assert(restart.args[5].values.condition.body==300 and restart.args[5].values.signals=='left')
assert(restart.args[5].values.engineRunning==false)
S.set(20,'alarm',{id='expired',expiresAt=os.time()-1});assert(S.snapshot(20).values.alarm==nil)
assert(S.valid('condition',{wheels={{index=0,broken=true,health=0}}}))
assert(not S.valid('appearance',{mods={{index=100,value=1}}}))
assert(not S.valid('fuel',{current=80,capacity=65}))
assert(not S.valid('equipment',{landingGear=2}))
print('PASS: centralized versioned snapshots, restart baselines, authoritative fields, owner/session/bucket validation, stale leases, false values and expiry')
local original=S.snapshot(20)
assert(S.repair(20))
local repaired=S.snapshot(20)
assert(repaired.values.condition.engine==1000 and repaired.values.condition.body==1000 and repaired.values.condition.repairRevision==1)
assert(S.equal(original.values.fuel,repaired.values.fuel) and original.values.engineRunning==repaired.values.engineRunning and original.values.signals==repaired.values.signals,'Repair preserves fuel and operational state')
local fresh=s.begin()
r.emit('volia:vehicle:state:observe',1,42,fresh.args[3],{condition={body=800,repairRevision=999}})
assert(S.get(20,'condition').repairRevision==1,'Physics observations cannot forge a repair revision')
print('PASS: authoritative physical repair, switch/fuel preservation and repair-revision protection')

-- Native control state is sampled without requiring empty client heartbeats.
s.engine=false;S.set(20,'engineRunning',false,'physics');s.begin();s.engine=true;r.advance(5100)
assert(S.get(20,'engineRunning')==true,'Server detects native changes while owner is silent')
s.engine=false;r.advance(1100);assert(S.get(20,'engineRunning')==false,'Running engine stalls are sampled more frequently')
print('PASS: server-native control reconciliation without client heartbeat packets')
