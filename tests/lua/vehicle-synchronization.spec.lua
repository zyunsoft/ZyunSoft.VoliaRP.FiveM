local Runtime=dofile('tests/lua/runtime.lua')
local r=Runtime.new();local e=r.env
r.load('shared/player/vehicle.lua');r.load('shared/vehicle/state.lua');r.load('shared/vehicle/synchronization.lua');r.load('shared/core/cooldowns.lua')
local streamed,poolReads=100,0
local function yes()return true end
e.GetGamePool=function()poolReads=poolReads+1;local a={};for i=1,streamed do a[i]=i end;return a end
e.DoesEntityExist=yes;e.NetworkGetEntityIsNetworked=yes;e.GetEntityModel=function()return 123 end
e.NetworkGetNetworkIdFromEntity=function(id)return id end;e.NetworkGetEntityOwner=function()return 1 end
r.load('client/core/vehicle/registry.lua')
r.advance(8)
assert(#e.Volia.Vehicle.Registry.list()==100 and poolReads==1,'Discover 100 cars in bounded groups, rather than waiting 100 frames')
local removed=0;e.Volia.Vehicle.Registry.onRemoved('test',function()removed=removed+1 end)
streamed=0;r.advance(510);assert(removed==100 and #e.Volia.Vehicle.Registry.list()==0)
print('PASS: shared streamed registry, bounded discovery work and removal lifecycle')

-- Immutable complete views eliminate repeated deserialization; a partial commit stays unavailable.
local S=e.Volia.Vehicle.State
local reads,change=0
local bag={[S.key('condition')]={body=300},[S.key('engineRunning')]=false,['volia:vehicle:identity']='one'}
e.Entity=function()return {state=setmetatable({},{__index=function(_,key)reads=reads+1;return bag[key]end})}end
e.AddStateBagChangeHandler=function(key,_,fn)assert(key==nil);change=fn;return 1 end
e.RemoveStateBagChangeHandler=function()end;e.GetEntityFromStateBagName=function()return 1 end
r.load('client/core/vehicle/state-cache.lua')
local Cache=S.Cache;local view=Cache.values(1);assert(view.engineRunning==false)
local count=reads;for i=1,100 do assert(Cache.values(1)==view)end
assert(reads==count,'Cached identical revisions do not read state bags again')
local condition={body=200};local parts=S.split('condition',condition);local header={transport=1,versions={}}
for i,part in ipairs(parts)do header.versions[i]=1;if i<#parts then bag[S.partKey('condition',i)]={revision=1,data=part}end end
change('entity:1',S.key('condition'));bag[S.key('condition')]=header;r.advance(1)
assert(Cache.values(1)==nil,'Incomplete versions never become an empty or repaired state')
bag[S.partKey('condition',#parts)]={revision=1,data=parts[#parts]};change('entity:1',S.partKey('condition',#parts));r.advance(1)
assert(Cache.values(1).condition.body==200)
bag[S.key('condition')]=nil;change('entity:1',S.key('condition'));r.advance(1)
assert(Cache.values(1)==nil,'Chunks arriving before the first commit marker are not an absent section')
bag[S.key('condition')]=header;change('entity:1',S.key('condition'));r.advance(1)
assert(Cache.values(1).condition.body==200)
assert(Cache.identity(1)=='one');bag['volia:vehicle:identity']='two';change('entity:1','volia:vehicle:identity');r.advance(1)
assert(Cache.identity(1)=='two','Identity changes invalidate the full cached snapshot')
print('PASS: change-driven section cache, false values, partial revisions and identity invalidation')

r=Runtime.new();e=r.env
r.load('shared/player/vehicle.lua');r.load('shared/vehicle/state.lua');r.load('shared/vehicle/synchronization.lua');r.load('shared/core/cooldowns.lua')
r.load('client/core/vehicle/state-queue.lua')
local Q=e.Volia.Vehicle.State.Sync.Queue;local sent={}
for i=1,100 do local id=i;Q.enqueue(id,'volia:vehicle:state:observe',{id,'lease',{condition={body=200}}},yes,function()sent[id]=true end)end
r.advance(1000)
assert(#r.sent<=8 and #r.sent>=6,'One client cannot burst 100 observations past the shared traffic budget')
Q.enqueue(100,'volia:vehicle:state:observe',{100,'lease',{condition={body=100}}},yes,function()sent[100]=true end,true)
r.advance(400);assert(sent[100],'Interaction priority promotes a car already waiting at the tail')
for _,item in ipairs(r.sent)do if item.args[1]==100 then assert(item.args[3].condition.body==100,'Queued observations coalesce')end end
local before=#r.sent;Q.clear();r.advance(1000);assert(#r.sent==before,'Clearing a character cancels unsent packets')
Q.enqueue(200,'volia:vehicle:state:observe',{200},function()return false end,function()error('Invalid owner dispatched')end)
r.advance(300);assert(#r.sent==before,'Owner loss cancels unsent packets')
print('PASS: fair traffic budget, coalescing, interaction priority and stale packet cleanup')
