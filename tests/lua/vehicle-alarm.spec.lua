local Runtime=dofile('tests/lua/runtime.lua')
local r=Runtime.new();local e=r.env;local bag={};local events=0
r.load('shared/player/vehicle.lua');r.load('shared/player/vehicle-lockpicking.lua')
e.DoesEntityExist=function()return true end;e.GetEntityType=function()return 2 end
e.Entity=function()return{state=setmetatable({set=function(_,key,value,replicate)assert(replicate);bag[key]=value end},{__index=bag})}end
e.AddEventHandler('volia:vehicle:alarm:triggered',function(_,context)assert(context.reason=='lockpick');events=events+1 end)
dofile('tests/lua/vehicle-state-fixture.lua')(r,'server');r.load('server/features/vehicle/alarm.lua')
local A=e.Volia.Vehicle.Alarm
assert(A.trigger(1,{reason='lockpick'}) and bag[A.stateKey])
local first=bag[A.stateKey];r.advance(1000);A.trigger(1,{reason='lockpick'});local second=bag[A.stateKey]
assert(first.id~=second.id and events==2)
r.advance(29000);assert(bag[A.stateKey]==second,'Earlier expiration cannot clear a newer alarm')
r.advance(1000);assert(bag[A.stateKey]==nil)
A.trigger(1,{reason='lockpick'});r.emit('onResourceStop',0,'volia');assert(bag[A.stateKey]~=nil,'Restart preserves the absolute alarm expiry')

r=Runtime.new();e=r.env;local s={owner=true,now=100,starts=0,times={},model=10,net=20}
r.load('shared/player/vehicle.lua');r.load('shared/player/vehicle-lockpicking.lua');A=e.Volia.Vehicle.Alarm
local cacheChange,bagReads=nil,0
local value={id='alarm:1',expiresAt=130}
e.DoesEntityExist=function()return true end;e.IsEntityAVehicle=function()return true end
 e.GetEntityModel=function()return s.model end;e.NetworkGetNetworkIdFromEntity=function()return s.net end
 e.GetCloudTimeAsInt=function()return s.now end;e.NetworkHasControlOfEntity=function()return s.owner end
 e.SetVehicleAlarm=function(_,enabled)assert(enabled)end;e.StartVehicleAlarm=function()s.starts=s.starts+1 end
 e.SetVehicleAlarmTimeLeft=function(_,time)s.times[#s.times+1]=time end
 e.AddStateBagChangeHandler=function(key,_,fn)if key==nil then cacheChange=fn;return 98 end;s.changed=fn;return 99 end
 e.RemoveStateBagChangeHandler=function(handle)assert(handle==99 or handle==98);s.removed=true end
 e.GetEntityFromStateBagName=function()return 1 end;e.GetGamePool=function()return{1}end
 e.NetworkGetEntityIsNetworked=function()return true end;e.Entity=function()return{state=setmetatable({},{__index=function(_,key)bagReads=bagReads+1;if key==A.stateKey then return value end end})}end
e.NetworkGetEntityOwner=function()return s.owner and 1 or 2 end
r.load('shared/vehicle/state.lua');r.load('shared/vehicle/synchronization.lua');r.load('client/core/vehicle/registry.lua')
r.load('client/core/vehicle/state-cache.lua');r.load('client/features/vehicle/alarm.lua');r.advance(1)
assert(s.starts==1 and s.times[1]==30000)
local initialReads=bagReads
r.advance(1000);assert(s.starts==1,'Polling never restarts an active alarm')
assert(bagReads==initialReads,'Alarm ownership/expiry checks never deserialize unchanged state again')
s.owner=false;r.advance(500);s.owner=true;s.now=110;r.advance(500)
assert(s.starts==2 and s.times[2]==20000,'Ownership migration resumes the remaining interval')
s.now=131;r.advance(500);assert(s.times[#s.times]==0)
s.changed('entity:1',nil,value);assert(s.starts==2,'An expired marker cannot restart the alarm')
local beforeStop=#s.times
s.changed('entity:1',nil,nil)
assert(#s.times==beforeStop+1 and s.times[#s.times]==0,'Explicit stop also silences a new owner that has not applied the active marker yet')
value={id='alarm:2',expiresAt=150};cacheChange('entity:1',A.stateKey,value);r.advance(500);assert(s.starts==3)
s.owner=false;value=nil;cacheChange('entity:1',A.stateKey,nil);s.changed('entity:1',nil,nil)
local deferredStop=#s.times
r.advance(500);assert(#s.times==deferredStop,'A non-owner must not mutate replicated alarm physics')
s.owner=true;r.advance(500)
assert(#s.times==deferredStop+1 and s.times[#s.times]==0,'Retain a stop received before ownership arrives')
r.advance(500);assert(#s.times==deferredStop+1,'A completed stop must not silence unrelated ambient alarms')
value={id='alarm:3',expiresAt=150};cacheChange('entity:1',A.stateKey,value);r.advance(500)
r.emit('onClientResourceStop',0,'volia');assert(s.removed and s.times[#s.times]==0)
print('PASS: alarm expiration, supersession, owner migration, late streaming and shutdown')
