local Runtime=dofile('tests/lua/runtime.lua')
local function boot(bag,fastCommands)
 local r=Runtime.new();local e=r.env;local s={active=true,owner=0,model=100,networkId=42,body=300,dent=0,applies=0,game=true}
 r.load('shared/player/vehicle.lua');r.load('shared/vehicle/state.lua');local S=e.Volia.Vehicle.State
 e.Volia.UI={isScreenActive=function()return s.game end}
 e.GetGamePool=function()return s.removed and {}or{20}end;e.DoesEntityExist=function()return not s.removed end
 e.NetworkGetEntityIsNetworked=function()return true end;e.NetworkHasControlOfEntity=function()return s.owner==0 end
 e.GetEntitySpeed=function()return s.active and 1 or 0 end
 e.NetworkGetEntityOwner=function()return s.owner end;e.PlayerId=function()return 0 end
 e.GetVehicleDoorLockStatus=function()return s.locked and 2 or 1 end
 e.GetVehicleDoorAngleRatio=function()return s.doorRatio or 0 end
 e.GetEntityModel=function()return s.model end;e.NetworkGetNetworkIdFromEntity=function()return s.networkId end
 e.NetworkGetEntityFromNetworkId=function(id)return id==s.networkId and 20 or 0 end
 e.Entity=function()return{state=bag}end
 S.Native={
  condition=function()s.captures=(s.captures or 0)+1;return{body=s.body,doors={{index=4,broken=false,ratio=s.doorRatio or 0}},deformation={{at={x=1,y=2,z=0},value={x=s.dent,y=0,z=0}}}}end,
  appearance=function()return{plate='TEST'}end,fuel=function()return{current=10,capacity=65}end,equipment=function()return{}end,
  applyAppearance=function()end,
  applyCondition=function(_,value,valid)
   assert(valid());s.applies=s.applies+1;s.dent=value.deformation[1].value.x+0.01;s.body=value.body
   if value.doors then s.doorRatio=value.doors[1].ratio end;return true
  end,
  applySimple=function(_,name,value)s[name]=value;if name=='doorMotion' and value and not value.task then if not s.delayedMotion then s.doorRatio=value.open and 1 or 0 end;s.doorCalls=(s.doorCalls or 0)+1 end end,
 }
 if fastCommands then
  e.AddStateBagChangeHandler=function(key,filter,fn)
   if key==nil then s.cacheChanged=fn;return 76 end
   assert(key==S.key('doorMotion'));s.bagChanged=function(...)s.cacheChanged(...);fn(...)end;return 77 end
  e.RemoveStateBagChangeHandler=function(id)assert(id==77 or id==76);s.removedHandler=true end
  e.GetEntityFromStateBagName=function()return 20 end
 end
 r.load('shared/core/cooldowns.lua');r.load('shared/vehicle/synchronization.lua')
 r.load('client/core/vehicle/registry.lua');r.load('client/core/vehicle/state-cache.lua');r.load('client/core/vehicle/state-queue.lua')
 r.load('client/core/vehicle/state.lua')
 function s.last(event)
  for i=#r.sent,1,-1 do if r.sent[i].event==event then return r.sent[i]end end
 end
 function s.baseline(identity,source)
  local begin=s.last('volia:vehicle:state:begin');assert(begin)
  local values={};for name,field in pairs(S.fields)do if field.persistent then values[name]=S.copy(S.get(20,name))end end
  r.emit('volia:vehicle:state:baseline',source or 65535,42,begin.args[2],'lease',identity,{version=1,model=100,values=values})
 end
 function s.ack()
  local request=s.last('volia:vehicle:state:observe');assert(request)
  for name,value in pairs(request.args[3])do bag[S.key(name)]=S.copy(value);S.Cache.invalidate(20,name)end
 end
 return r,e,s,S
end
local bag={['volia:vehicle:condition']={body=300,deformation={{at={x=1,y=2,z=0},value={x=0.2,y=0,z=0}}}},['volia:vehicle:appearance']={plate='TEST'},['volia:vehicle:engineRunning']=false}
local r,e,s,S=boot(bag);r.advance(1)
assert(s.last('volia:vehicle:state:begin') and not s.last('volia:vehicle:state:observe'),'Fresh clone cannot report zeros before server baseline')
s.baseline('entity:one',1);r.advance(1001);assert(s.applies==0,'Reject a forged baseline')
s.baseline('entity:one');r.advance(1001);assert(s.applies==0,'Wait for matching state-bag identity')
bag['volia:vehicle:identity']='entity:one';r.advance(1001)
assert(s.applies==1 and s.dent>0.2 and s.engineRunning==false)
s.ack();r.advance(2002)
assert(s.applies==1,'Bag acknowledgement never reapplies reconstructed damage')
local first=s.last('volia:vehicle:state:observe')
s.body=250;r.advance(1001)
local changed=s.last('volia:vehicle:state:observe')
assert(changed~=first and changed.args[3].condition.body==250)
assert(changed.args[3].condition.deformation[1].value.x==0.2,'Unchanged approximation is not saved as worse damage')
r.advance(2002);assert(s.body==250 and s.applies==1,'Delayed state-bag acknowledgement cannot replay old damage')
s.ack();r.advance(2002)
bag['volia:vehicle:engineRunning']=true;r.advance(1001);assert(s.engineRunning)
s.body=200;r.advance(1001);assert(s.last('volia:vehicle:state:observe').args[3].condition.body==200,'Control-only updates cannot swallow physical changes')
s.ack();r.advance(2002)
r.emit('onClientResourceStop',0,'volia');local old=#r.sent;r.advance(5000);assert(#r.sent==old)
-- Restart uses the server's saved condition, never the initial clean clone.
r,e,s,S=boot(bag);s.body=1000;s.dent=0;r.advance(1);s.baseline('entity:one');r.advance(1001)
assert(s.applies==1 and s.body==200 and s.dent>0.2)
s.owner=2;r.advance(1001);local count=#r.sent;r.advance(6000);assert(#r.sent==count,'Observers cannot report owner physics')
print('PASS: owner baseline handshake, delayed identity/ack, false engine state, restart replay, no approximation feedback, controls and ownership loss')

-- A streamed observer must never apply a condition assembled from mixed revisions.
local nextCondition=S.copy(S.get(20,'condition'));nextCondition.body=150
local parts=S.split('condition',nextCondition);local header={transport=1,versions={}}
for index,data in ipairs(parts)do
 header.versions[index]=1
 if index<#parts then bag[S.partKey('condition',index)]={revision=1,data=data}end
end
bag[S.key('condition')]=header
local applications=s.applies;r.advance(2002)
assert(s.applies==applications and s.body==200,'Incomplete physical state is deferred, not applied or cleared')
bag[S.partKey('condition',#parts)]={revision=1,data=parts[#parts]};r.advance(1001)
assert(s.applies==applications and s.body==200 and S.get(20,'condition').body==150,'Observer accepts the coherent record without replaying OneSync physics')
-- The owner also waits rather than uploading locally captured data over a partial restore.
s.owner=0;r.advance(1001);s.baseline('entity:one');r.advance(1001)
bag[S.key('condition')].versions[1]=2
local sent=#r.sent;s.body=140;r.advance(2002)
assert(#r.sent==sent,'Partial replication cannot trigger fresh owner observations')
bag[S.partKey('condition',1)]={revision=2,data=parts[1]};r.advance(1001)
assert(#r.sent>sent,'Owner observation resumes once the snapshot is coherent')
print('PASS: owners and observers wait for complete state-bag revisions')

bag={['volia:vehicle:identity']='door:entity',
 ['volia:vehicle:condition']={body=300,doors={{index=4,broken=false,ratio=0}},deformation={{at={x=1,y=2,z=0},value={x=0.2,y=0,z=0}}}},
 ['volia:vehicle:appearance']={plate='TEST'}}
r,e,s,S=boot(bag);r.advance(1);s.baseline('door:entity');r.advance(1001);s.ack();r.advance(2002)
bag[S.key('doorMotion')]={id='hood:1',index=4,open=true}
local before=s.applies;r.advance(2002)
assert(s.doorCalls==1 and s.doorRatio==1 and s.applies==before,'Door command does not replay body damage')
local observation=s.last('volia:vehicle:state:observe')
assert(observation.args[3].condition.doors[1].ratio==1,'Command result is captured for server confirmation and persistence')
s.ack();bag[S.key('doorMotion')]=nil;r.advance(3003)
assert(s.doorCalls==1 and s.doorRatio==1,'Clearing the completed command does not close the hood')
r.emit('onClientResourceStop',0,'volia')
r,e,s,S=boot(bag);r.advance(1);s.baseline('door:entity');r.advance(1001)
assert(s.doorRatio==1 and not s.doorCalls,'Restart restores the observed open state without replaying an old command')
print('PASS: core door motion, physical observation, no damage replay and restart restoration')

-- A condition replay may yield while the server cancels a queued door command.
r.advance(2002)
local originalApply=S.Native.applyCondition
S.Native.applyCondition=function(...)
 s.restoring=true;e.Wait(200)
 return originalApply(...)
end
bag[S.key('condition')].body=120;bag[S.key('condition')].repairRevision=1
bag[S.key('doorMotion')]={id='hood:cancelled',index=4,open=false}
r.advance(101);assert(s.restoring)
bag[S.key('doorMotion')]=nil
r.advance(1001)
assert(not s.doorCalls and s.doorRatio==1,'Cancelled command cannot execute after yielding damage replay')
print('PASS: cancelled door command is revalidated after damage replay')

bag={['volia:vehicle:identity']='fast:door',
 ['volia:vehicle:condition']={body=300,doors={{index=4,broken=false,ratio=0}},deformation={{at={x=1,y=2,z=0},value={x=0,y=0,z=0}}}},
 ['volia:vehicle:appearance']={plate='TEST'}}
r,e,s,S=boot(bag,true);r.advance(1);s.baseline('fast:door');r.advance(1001);s.ack();r.advance(2002)
local command={id='fast:1',index=4,open=true}
local previousObservation=s.last('volia:vehicle:state:observe')
s.delayedMotion=true
s.bagChanged('entity:42',S.key('doorMotion'),command)
bag[S.key('doorMotion')]=command
r.advance(1)
assert(s.doorCalls==1,'Owner applies an interactive command on the next tick, before sampling')
assert(s.last('volia:vehicle:state:observe')==previousObservation,'A command alone cannot confirm unfinished physical movement')
s.doorRatio=1
r.advance(100)
local immediate=s.last('volia:vehicle:state:observe')
assert(immediate~=previousObservation and immediate.args[3].condition.doors[1].ratio==1,'Completed motion is observed within 100 ms instead of waiting for the snapshot sampler')
s.ack();r.advance(2002)
assert(s.doorCalls==1,'Snapshot sampler cannot duplicate a command already applied by the event')
command={id='fast:cancelled',index=4,open=false}
bag[S.key('doorMotion')]=command;s.bagChanged('entity:42',S.key('doorMotion'),command)
bag[S.key('doorMotion')]=nil;r.advance(1)
assert(s.doorCalls==1,'A cancellation before the deferred tick prevents physical execution')
s.locked=true
command={id='fast:locked',index=4,open=true}
bag[S.key('doorMotion')]=command;s.bagChanged('entity:42',S.key('doorMotion'),command);r.advance(1)
assert(s.doorCalls==1,'Lock changes block opening at the final native boundary')
r.emit('onClientResourceStop',0,'volia');assert(s.removedHandler,'Resource stop removes command listener')
print('PASS: immediate owner door commands, deduplication, cancellation and lock races')

-- Quiet vehicles keep persistence observations without repeated empty heartbeats.
bag={['volia:vehicle:identity']='idle:one',['volia:vehicle:condition']={body=300,deformation={{at={x=1,y=2,z=0},value={x=0.2,y=0,z=0}}}},['volia:vehicle:appearance']={plate='TEST'}}
r,e,s,S=boot(bag);r.advance(1);s.baseline('idle:one');r.advance(1001);s.ack();r.advance(1001)
s.active=false;r.advance(1001)
local function countReports()local n=0;for _,item in ipairs(r.sent)do if item.event=='volia:vehicle:state:observe'then n=n+1 end end;return n end
local count,captures=countReports(),s.captures
r.advance(30000)
assert(countReports()==count,'Stable parked vehicle sends no empty heartbeat, including appearance checks')
assert(s.captures-captures<=7,'Parked physics is sampled once per five seconds')
s.body=190;r.emit('entityDamaged',0,20);r.advance(500)
assert(countReports()==count+1 and s.last('volia:vehicle:state:observe').args[3].condition.body==190,'Typed damage notification wakes an idle persistence observation')
print('PASS: parked sampling budget, zero idle traffic and damage-triggered wakeup')

local before=#r.sent
r.emit('volia:player:character:loading',0);r.advance(1000)
assert(#r.sent==before,'Loading stops fresh owner requests even before the screen leaves game')
r.emit('volia:player:character:spawned',0);r.advance(400)
assert(#r.sent>before,'The spawned character reacquires its own observation lease')
print('PASS: character loading fences queued and newly discovered vehicle observations')

bag={['volia:vehicle:identity']='task:entity', ['volia:vehicle:condition']={body=300,doors={{index=4,broken=false,ratio=0}},deformation={{at={x=1,y=2,z=0},value={x=0.2,y=0,z=0}}}},['volia:vehicle:appearance']={plate='TASK'}}
r,e,s,S=boot(bag,true);r.advance(1);s.baseline('task:entity');r.advance(1001);s.ack();s.active=false;r.advance(3000)
s.ack();r.advance(101)
local pendingBefore=s.last('volia:vehicle:state:observe')
local command={id='task:open',index=4,open=true,task=true};bag[S.key('doorMotion')]=command
s.bagChanged('entity:42',S.key('doorMotion'),command);r.advance(2)
assert(not s.doorCalls,'Observation-only task commands never move the door through a competing setter')
s.doorRatio=1;r.advance(250)
local taskObserved=s.last('volia:vehicle:state:observe')
assert(taskObserved~=pendingBefore and taskObserved.args[3].condition.doors[1].ratio==1,'Native ped tasks wake the owner observer instead of waiting five seconds for a parked-car sample')
print('PASS: native task door observation priority and immediate physical result reporting')
