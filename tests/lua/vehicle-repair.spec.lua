local Runtime=dofile('tests/lua/runtime.lua');local r=Runtime.new();local e=r.env
r.load('shared/core/cooldowns.lua');r.load('shared/player/actions.lua');r.load('shared/player/vehicle.lua');r.load('shared/vehicle/state.lua')
local positions={[1]={x=0,y=0,z=0},[2]={x=0,y=0,z=0},[10]={x=1,y=0,z=0}}
local chars={[1]={id='one',gender=1},[2]={id='two'}};local connections={[1]={userId='user-one'},[2]={userId='user-two'}}
e.os=setmetatable({time=function()return os.time()+0.0 end},{__index=os})
e.json={encode=function()return '{}'end};e.exports={volia={fingerprintUiRequest=function(_,value)return value end}}
e.Volia.ServiceClient={Server={PlayerConnection={get=function(player)return connections[player]end}}}
r.load('server/core/ui/requests.lua')
e.Volia.Player.Context={getPlaying=function(p)return chars[p],connections[p]end}
e.GetPlayerPed=function(p)return p end;e.NetworkGetEntityFromNetworkId=function(id)return id==44 and 10 or 0 end
e.DoesEntityExist=function(id)return positions[id]~=nil end;e.GetEntityType=function(id)return id==10 and 2 or 1 end
e.GetEntityHealth=function()return 200 end;e.GetVehiclePedIsIn=function()return 0 end
e.GetPlayerRoutingBucket=function()return 0 end;e.GetEntityRoutingBucket=function()return 0 end
e.GetEntityCoords=function(id)return positions[id]end;e.GetEntityVelocity=function()return {x=0,y=0,z=0}end
e.GetEntityModel=function()return 123 end
local bags={}
e.Entity=function(entity)
 bags[entity]=bags[entity] or {}
 return {state=setmetatable({set=function(_,key,value)bags[entity][key]=e.Volia.Vehicle.State.copy(value)end},{__index=bags[entity]})}
end
r.load('shared/vehicle/synchronization.lua');r.load('server/core/vehicle/state.lua')
local S=e.Volia.Vehicle.State
assert(S.set(10,'condition',{body=100,engine=150,tank=200,doors={{index=0,broken=true,ratio=1}},windows={{index=0,intact=false}},
 tyres={{index=0,burst=true,onRim=true}},wheels={{index=0,broken=true,health=0}},deformation={{at={x=1,y=1,z=0},value={x=0.2,y=0,z=0}}}}))
assert(S.set(10,'appearance',{plate='REPAIR'}));assert(S.set(10,'fuel',{current=10,capacity=65}))
assert(S.set(10,'engineRunning',false));assert(S.set(10,'signals','left'))
local repaired=0;local repairState=S.repair
local function applyRepair(entity)repaired=repaired+1;return repairState(entity)end
S.repair=applyRepair
local locks,engines={},{ }
local function lease(store)return function(entity)if store[entity]then return end;local token={};store[entity]=token;return token,function()store[entity]=nil end end end
e.Volia.Vehicle.Locks={reserve=lease(locks)};e.Volia.Vehicle.Engine={reserve=lease(engines)}
e.Volia.Player.Chat={publishAction=function()end}
r.load('server/features/vehicle/repair.lua')
local requestSequence=0
local function request(name,player,data)
 requestSequence=requestSequence+1;local id='repair-request:'..requestSequence
 r.emit(e.Volia.UI.Contracts.transport.requestEvent,player,{id=id,name='vehicle-repair-'..name,data=data,createdAt=e.os.time()*1000})
 for i=#r.sent,1,-1 do local packet=r.sent[i]
  if packet.event==e.Volia.UI.Contracts.transport.resultEvent and packet.player==player and packet.args[1]==id then return packet.args[2]end
 end
 error('No authoritative repair response')
end
local begin=request('begin',1,{networkId=44});assert(begin.ok and locks[10] and engines[10])
assert(not request('begin',2,{networkId=44}).ok,'Only one repair per vehicle')
assert(not request('finish',2,{sessionId=begin.sessionId}).ok,'Other player cannot finish the repair')
assert(not request('finish',1,{sessionId=begin.sessionId}).ok and repaired==0 and not locks[10],'No early completion')
r.advance(e.Volia.Vehicle.actionCooldownMilliseconds);begin=request('begin',1,{networkId=44});r.advance(4000)
assert(request('finish',1,{sessionId=begin.sessionId}).ok and repaired==1 and not engines[10])
assert(not request('finish',1,{sessionId=begin.sessionId}).ok and repaired==1,'No duplicate mutation')
local saved=S.snapshot(10).values
assert(saved.condition.body==1000 and saved.condition.engine==1000 and saved.condition.repairRevision==1,'The real transport reaches the centralized physical repair')
assert(not saved.condition.doors[1].broken and saved.condition.doors[1].ratio==0 and saved.condition.windows[1].intact)
assert(not saved.condition.tyres[1].burst and not saved.condition.wheels[1].broken and saved.condition.wheels[1].health==1000 and saved.condition.deformation[1].value.x==0)
assert(saved.fuel.current==10 and saved.engineRunning==false and saved.signals=='left','Repair preserves non-damage state')
r.advance(e.Volia.Vehicle.actionCooldownMilliseconds);begin=request('begin',1,{networkId=44});positions[1].x=20;r.advance(110)
assert(not locks[10] and not request('finish',1,{sessionId=begin.sessionId}).ok,'Walking away cancels and releases')
positions[1].x=0;r.advance(e.Volia.Vehicle.actionCooldownMilliseconds);begin=request('begin',1,{networkId=44})
local release=e.Volia.Player.Actions.register('knock',function()return false end);r.advance(510)
assert(not locks[10] and repaired==1,'Knock interrupts authoritative attempt');release()
r.advance(e.Volia.Vehicle.actionCooldownMilliseconds);begin=request('begin',1,{networkId=44});request('cancel',1,{sessionId=begin.sessionId});r.advance(4100)
assert(not request('finish',1,{sessionId=begin.sessionId}).ok and repaired==1,'Cancellation fences late finish')
print('PASS: four-second repair, shared reservations, knock, distance, cancellation, forged/duplicate completion')

r.advance(e.Volia.Vehicle.actionCooldownMilliseconds);begin=request('begin',1,{networkId=44})
assert(begin.ok and not e.Volia.Player.Actions.allows('vehicle:lockpick',{player=1}),'Repair excludes competing actor actions')
S.repair=function()error('Native/service failure')end
r.advance(4000)
assert(not request('finish',1,{sessionId=begin.sessionId}).ok)
assert(not locks[10] and not engines[10] and e.Volia.Player.Actions.allows('vehicle:lockpick',{player=1}),'Failed repair releases every reservation and actor policy')
print('PASS: repair actor exclusion and cleanup after failure')

r.advance(e.Volia.Vehicle.actionCooldownMilliseconds)
S.repair=applyRepair
begin=request('begin',1,{networkId=44});assert(begin.ok);r.advance(4000)
e.Volia.Player.Chat.publishAction=function()error('Chat unavailable')end
local send=e.TriggerClientEvent
e.TriggerClientEvent=function(event,...)if event=='volia:vehicle:repair:ended'then error('Delivery unavailable')end;return send(event,...)end
assert(request('finish',1,{sessionId=begin.sessionId}).ok and repaired==2,'Presentation errors cannot change an applied repair into a failure')
assert(not locks[10] and not engines[10] and e.Volia.Player.Actions.allows('vehicle:lockpick',{player=1}),'Presentation failure cannot prevent independent lease cleanup')
print('PASS: authoritative repair result and cleanup survive feedback delivery errors')
