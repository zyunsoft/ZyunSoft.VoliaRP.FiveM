local Runtime=dofile('tests/lua/runtime.lua')
local r=Runtime.new()
local e=r.env
local handlers,events,attempts,starts={},{},{},{}
local currentType,rotation,driver,vehicleExists,distance,velocity='automobile',{x=0,y=180,z=30},0,true,1,0
local vertical,fallingPlacement=0,false
local lockStatus=1
e.GetVehicleDoorLockStatus=function()return lockStatus end
local connections={[1]={characters={{id='a',status=2,gender=1}}},[2]={characters={{id='b',status=2,gender=2}}}}
e.Volia.ServiceClient={Server={PlayerConnection={get=function(player) return connections[player] end}}}
e.Volia.Player.State={getSelectedCharacterId=function(player) return player==1 and 'a' or 'b' end}
e.Volia.UI={Screens={get=function() return {id='game'} end},Requests={register=function(name,fn) handlers[name]=fn end}}
e.Volia.Cooldowns={try=function() return true end}
e.GetPlayerPed=function(player) return player end
e.NetworkGetEntityFromNetworkId=function(id) return id==10 and 20 or 0 end
e.DoesEntityExist=function(entity) return entity==1 or entity==2 or (entity==20 and vehicleExists) end
e.GetEntityType=function() return 2 end
e.GetEntityRoutingBucket=function() return 0 end
e.GetPlayerRoutingBucket=function() return 0 end
e.GetVehiclePedIsIn=function() return 0 end
e.GetEntityModel=function() return 123 end
e.GetEntityCoords=function(entity) return {x=entity==20 and distance or 0,y=0,z=0} end
e.GetEntityRotation=function() return rotation end
e.GetEntityVelocity=function() return {x=velocity,y=0,z=vertical} end
e.GetPedInVehicleSeat=function() return driver end
e.GetVehicleType=function() return currentType end
e.NetworkGetEntityOwner=function() return 1 end
e.SetEntityRotation=function(_,x,y,z) rotation={x=x,y=y,z=z} end
local state={['volia:vehicle:maneuver']={id='stale'}}
function state:set(key,value) self[key]=value end
e.Entity=function() return {state=state} end
e.GetAllVehicles=function() return {20} end
r.load('shared/player/vehicle.lua')
e.Volia.Vehicle.resolve=function(entity) return {entity=entity,class=0,source='external'} end
e.Volia.Vehicle.publishCompleted=function(player,action,character,vehicle,id)
 assert(action~='flip','Flip completion must not emit another ME')
 starts[#starts+1]={action=action,id=id}
 return true
end
e.Volia.Vehicle.publishAttempt=function(player,action,character,vehicle,outcome,_,id)
 assert(action~='flip','Flipping must never publish TRY')
 attempts[#attempts+1]={action=action,outcome=outcome}
 if outcome then events[#events+1]={player=player,kind=action,character=character,vehicle=vehicle,id=id} end
 return true
end
e.Volia.Vehicle.publishReason=function()return true end
local flipFailures=0
e.Volia.Vehicle.publishOutcome=function(player,action,vehicle,success,id)
 assert(action=='flip','Recovery publishes a factual DO')
 if success then events[#events+1]={player=player,kind=action,vehicle=vehicle,id=id,messageType='do'}
 else flipFailures=flipFailures+1 end
 return true
end
e.Volia.Vehicle.publishCancelled=function()return true end
r.load('server/core/player/context.lua');dofile('tests/lua/vehicle-state-fixture.lua')(r,'server');r.load('server/features/vehicle/maneuvers.lua')
local send=e.TriggerClientEvent
local placementCalls=0
local dropNext=false
local denyPlacement=false
local relocateTo
local placementPitch=0
e.TriggerClientEvent=function(event,owner,networkId,model,id,anchor)
 send(event,owner,networkId,model,id,anchor)
 if event=='volia:vehicle:maneuver:place-on-ground' then
  assert(type(anchor)=='table' and type(anchor.x)=='number','Placement uses a server-owned origin')
  placementCalls=placementCalls+1
  if dropNext then dropNext=false;return end
  if denyPlacement then r.emit('volia:vehicle:maneuver:placed',owner,networkId,id,false);return end
  rotation={x=placementPitch,y=0,z=rotation.z}
  if relocateTo then distance=relocateTo end
  if fallingPlacement then vertical=-5 end
  r.emit('volia:vehicle:maneuver:placed',owner,networkId,id,true)
 end
end
-- Exercise the default success policy before testing explicit overrides below.
assert(state['volia:vehicle:maneuver']==nil, 'Resource startup clears stale maneuver markers')
local function request(player,name,data)
	local result
	handlers['vehicle-maneuver-'..name](player,data,function(value) result=value end)
	return result
end
driver=8
local start=request(1,'begin',{networkId=10,action='flip'})
assert(start.ok and start.sessionId and e.Volia.Vehicle.ManeuversServer.isBusy(20))
assert(state['volia:vehicle:maneuver'].id==start.sessionId,'Busy state is replicated while an operation is active')
assert(not request(2,'begin',{networkId=10,action='flip'}).ok,'Concurrent players cannot manipulate the same vehicle')
assert(not request(2,'flip',{sessionId=start.sessionId}).ok,'Another player cannot commit the session')
local complete
handlers['vehicle-maneuver-flip'](1,{sessionId=start.sessionId},function(result) complete=result end)
assert(complete==nil and rotation.y==180,'An early successful minigame waits for the minimum duration')
assert(not request(1,'flip',{sessionId=start.sessionId}).ok,'A duplicate cannot commit the waiting session')
r.advance(2999);assert(complete==nil and rotation.y==180)
r.advance(301)
assert(complete.ok and rotation.x==0 and rotation.y==0 and rotation.z==30)
local placement
for _,message in ipairs(r.sent) do if message.event=='volia:vehicle:maneuver:place-on-ground' then placement=message end end
assert(placement and placement.player==1 and placement.args[1]==10 and placement.args[2]==123,'Only the network owner receives the confirmed placement')
driver=0
assert(state['volia:vehicle:maneuver']==nil,'The replicated busy state is removed on completion')
assert(#events==1 and events[1].kind=='flip' and events[1].id==start.sessionId and events[1].messageType=='do')
assert(not request(1,'flip',{sessionId=start.sessionId}).ok and #events==1,'Completion is single use')
local reposition=request(1,'begin',{networkId=10,action='flip'})
assert(reposition.ok,'A level vehicle without wheel contact can be repositioned')
assert(request(1,'end',{sessionId=reposition.sessionId}).ok)
rotation={x=0,y=180,z=30}
local cancelled=request(1,'begin',{networkId=10,action='flip'});assert(cancelled.ok)
local cancelledResult
handlers['vehicle-maneuver-flip'](1,{sessionId=cancelled.sessionId},function(result) cancelledResult=result end)
request(1,'end',{sessionId=cancelled.sessionId});r.advance(3000)
assert(cancelledResult and not cancelledResult.ok and rotation.y==180,'Cancellation during the wait prevents rotation')
rotation={x=0,y=0,z=30}
currentType='boat';assert(not request(1,'begin',{networkId=10,action='push'}).ok)
currentType='automobile';driver=8;local occupiedPush=request(1,'begin',{networkId=10,action='push'});assert(occupiedPush.ok);request(1,'end',{sessionId=occupiedPush.sessionId});driver=0
local pushing=request(1,'begin',{networkId=10,action='push'})
assert(pushing.ok)
assert(request(1,'push-ready',{sessionId=pushing.sessionId}).ok and #events==1 and starts[#starts].action=='push','ME begins effort without claiming movement')
distance=distance+0.8;r.advance(100)
assert(#events==2 and events[2].kind=='push','TRY success follows actual replicated movement')
r.advance(100);assert(#events==2,'Movement is narrated once')
assert(not request(1,'push-ready',{sessionId=pushing.sessionId}).ok and #events==2,'Repeated push start cannot duplicate ME')
assert(request(1,'check',{sessionId=pushing.sessionId}).ok)
velocity=7.2;assert(request(1,'check',{sessionId=pushing.sessionId}).ok,'The sprint pushing speed retains the session');velocity=0
driver=8;assert(request(1,'check',{sessionId=pushing.sessionId}).ok and e.Volia.Vehicle.ManeuversServer.isBusy(20));request(1,'end',{sessionId=pushing.sessionId})
driver=0;distance=20;assert(not request(1,'begin',{networkId=10,action='push'}).ok)
distance=1;velocity=2;assert(not request(1,'begin',{networkId=10,action='push'}).ok)
velocity=0;e.Volia.Vehicle.setManeuverPolicy(function() return false end)
assert(not request(1,'begin',{networkId=10,action='push'}).ok,'Server policy can deny a maneuver')
e.Volia.Vehicle.setManeuverPolicy(function() return true end)
local expiring=request(1,'begin',{networkId=10,action='push'});assert(expiring.ok)
r.advance(60000);assert(not e.Volia.Vehicle.ManeuversServer.isBusy(20),'Expired leases release the vehicle')
local renewing=request(1,'begin',{networkId=10,action='push'});assert(renewing.ok)
assert(request(1,'push-ready',{sessionId=renewing.sessionId}).ok)
for _=1,6 do r.advance(5000);assert(request(1,'check',{sessionId=renewing.sessionId}).ok) end
assert(e.Volia.Vehicle.ManeuversServer.isBusy(20),'Heartbeats keep a legitimate push alive')
assert(request(1,'end',{sessionId=renewing.sessionId}).ok and state['volia:vehicle:maneuver']==nil)
local stopping=request(1,'begin',{networkId=10,action='push'});assert(stopping.ok)
r.emit('onResourceStop',nil,'volia')
assert(state['volia:vehicle:maneuver']==nil and not e.Volia.Vehicle.ManeuversServer.isBusy(20),'Resource shutdown releases active maneuver markers')
-- One outcome evaluation, retry of an undelivered RPC, and cleanup on denial.
velocity=0;distance=1;driver=0;rotation={x=0,y=180,z=30}
local rolls=0
e.Volia.Vehicle.setManeuverOutcomePolicy(function() rolls=rolls+1;return true end)
local lost=request(1,'begin',{networkId=10,action='flip'});assert(lost.ok)
local callsBefore=placementCalls
dropNext=true
local retried
handlers['vehicle-maneuver-flip'](1,{sessionId=lost.sessionId},function(value) retried=value end)
r.advance(3900)
assert(retried and retried.ok and placementCalls==callsBefore+2 and rolls==0,'Flipping and RPC retries never roll an outcome')
e.Volia.Vehicle.setManeuverOutcomePolicy(function() rolls=rolls+1;return false end)
local denied=request(1,'begin',{networkId=10,action='push'});assert(denied.ok)
local beforeEvents=#events
local deniedResult=request(1,'push-ready',{sessionId=denied.sessionId})
assert(deniedResult.ok and deniedResult.allowed==false and deniedResult.error==nil, 'A reported TRY failure is a completed outcome, not a transport error')
assert(not attempts[#attempts].outcome and #events==beforeEvents and not e.Volia.Vehicle.ManeuversServer.isBusy(20),'Failed push emits try only and releases the lease')
local deniedFlip=request(1,'begin',{networkId=10,action='flip'});assert(deniedFlip.ok)
local deniedResult
handlers['vehicle-maneuver-flip'](1,{sessionId=deniedFlip.sessionId},function(value) deniedResult=value end)
r.advance(3400)
assert(deniedResult and deniedResult.ok and placementCalls==callsBefore+3 and #events==beforeEvents+1
 and events[#events].messageType=='do','Flipping succeeds and emits one DO even when the pushing outcome policy denies')
print('PASS: server maneuver validation, exclusivity, one-time flip, chat and lease cleanup')

e.Volia.Vehicle.setManeuverOutcomePolicy(function() return true end)
rotation={x=0,y=0,z=0}
local joining=request(1,'begin',{networkId=10,action='push'});assert(joining.ok)
assert(e.Volia.Vehicle.ManeuversServer.getPusher(20)==nil,'Beginning a push does not yet establish a pusher')
assert(request(1,'push-ready',{sessionId=joining.sessionId}).ok)
local pusher,pusherCharacter=e.Volia.Vehicle.ManeuversServer.getPusher(20)
assert(pusher==1 and pusherCharacter.id=='a','Damage attribution uses the validated active pushing character')
assert(e.Volia.Vehicle.ManeuversServer.getPusher(99)==nil,'Another vehicle does not inherit the active pusher')
assert(e.Volia.Vehicle.ManeuversServer.canEnter(20),'Passengers and drivers may request entry during pushing')
e.Volia.Vehicle.ManeuversServer.onEntryAllowed(20,0)
assert(e.Volia.Vehicle.ManeuversServer.isBusy(20),'A passenger does not cancel pushing')
e.Volia.Vehicle.ManeuversServer.onEntryAllowed(20,-1)
assert(e.Volia.Vehicle.ManeuversServer.isBusy(20),'Authorized driver entry preserves pushing');request(1,'end',{sessionId=joining.sessionId})
assert(e.Volia.Vehicle.ManeuversServer.getPusher(20)==nil,'Ending the lease removes the attribution source')
local flipping=request(1,'begin',{networkId=10,action='flip'});assert(flipping.ok)
assert(not e.Volia.Vehicle.ManeuversServer.canEnter(20),'Entry cannot race with flip placement')
request(1,'end',{sessionId=flipping.sessionId})

-- Wheel contact is confirmed by the physics owner, never inferred from a missing server native.
rotation={x=0,y=0,z=0};denyPlacement=true
local candidate=request(1,'begin',{networkId=10,action='flip'});assert(candidate.ok)
local beforeSuccess=#events
local rejected
handlers['vehicle-maneuver-flip'](1,{sessionId=candidate.sessionId},function(value) rejected=value end)
r.advance(3400)
assert(rejected and not rejected.ok and #events==beforeSuccess and not e.Volia.Vehicle.ManeuversServer.isBusy(20),
 'An owner rejection cannot become a successful flip or leave a busy marker')
assert(flipFailures>0,'Rejected recovery has a DO result without TRY')
currentType='bike'
assert(not request(1,'begin',{networkId=10,action='flip'}).ok,'An upright non-automobile is rejected by replicated orientation')

currentType='automobile';rotation={x=50,y=0,z=0};denyPlacement=false;placementPitch=50
local slope=request(1,'begin',{networkId=10,action='flip'});assert(slope.ok)
local slopeResult
handlers['vehicle-maneuver-flip'](1,{sessionId=slope.sessionId},function(value)slopeResult=value end)
r.advance(3400)
assert(slopeResult and slopeResult.ok,'Owner-confirmed wheel contact on a slope succeeds without increasing uprightness')
placementPitch=0
currentType='automobile';rotation={x=0,y=180,z=0};denyPlacement=false;fallingPlacement=true
local lifted=request(1,'begin',{networkId=10,action='flip'});assert(lifted.ok)
local settled
handlers['vehicle-maneuver-flip'](1,{sessionId=lifted.sessionId},function(value) settled=value end)
r.advance(3400)
assert(settled and settled.ok,'Gravity after an elevated placement must not invalidate its acknowledgement')

rotation={x=0,y=0,z=0};velocity=0;driver=0;distance=1
 e.Volia.Vehicle.SeatTransfers={canEnter=function(_,seat)assert(seat==-1);return false end}
assert(not request(1,'begin',{networkId=10,action='push'}).ok,'A reserved driver seat prevents a new push session')

e.Volia.Vehicle.SeatTransfers=nil
rotation={x=0,y=180,z=0};velocity=0;vertical=0;driver=0;distance=1;fallingPlacement=false;denyPlacement=false;relocateTo=10
local relocation=request(1,'begin',{networkId=10,action='flip'});assert(relocation.ok)
local result
handlers['vehicle-maneuver-flip'](1,{sessionId=relocation.sessionId},function(value)result=value end)
r.advance(3400)
assert(result and result.ok and result.relocated==true,'Authorized relocation may move the vehicle beyond interaction range, while the initiator stays near the original point')
rotation={x=0,y=180,z=0};distance=1;relocateTo=80
local excessive=request(1,'begin',{networkId=10,action='flip'});assert(excessive.ok)
result=nil
handlers['vehicle-maneuver-flip'](1,{sessionId=excessive.sessionId},function(value)result=value end)
r.advance(3400)
assert(result and not result.ok and not e.Volia.Vehicle.ManeuversServer.isBusy(20),'A relocation outside the permitted radius is not accepted')


-- Only the actual driver, with a running engine, can end a push via takeover.
rotation={x=0,y=0,z=0};velocity=0;vertical=0;driver=0;distance=1
local takeover=request(1,'begin',{networkId=10,action='push'});assert(takeover.ok)
local running=false
e.GetIsVehicleEngineRunning=function()return running end
driver=2
r.emit('volia:vehicle:maneuver:driver-takeover',1,10,takeover.sessionId)
assert(e.Volia.Vehicle.ManeuversServer.isBusy(20),'A non-driver cannot cancel via the driver signal')
r.emit('volia:vehicle:maneuver:driver-takeover',2,10,takeover.sessionId)
assert(e.Volia.Vehicle.ManeuversServer.isBusy(20),'Driver gas with the engine off preserves the push')
running=true
r.emit('volia:vehicle:maneuver:driver-takeover',2,10,'old-session')
assert(e.Volia.Vehicle.ManeuversServer.isBusy(20),'An old driver signal cannot cancel a new lease')
r.emit('volia:vehicle:maneuver:driver-takeover',2,10,takeover.sessionId)
assert(not e.Volia.Vehicle.ManeuversServer.isBusy(20),'Running-engine driver takeover cancels the push')

running=false;driver=0
local relay=request(1,'begin',{networkId=10,action='push'});assert(relay.ok)
assert(request(1,'push-ready',{sessionId=relay.sessionId}).ok)
e.NetworkGetEntityOwner=function()return 2 end
local before=#r.sent
local input={direction=1,steering=0,sprinting=false,reverse=false}
r.emit('volia:vehicle:maneuver:push-input',2,relay.sessionId,input)
assert(#r.sent==before,'A different player cannot inject pushing controls')
r.emit('volia:vehicle:maneuver:push-input',1,relay.sessionId,{direction=100,steering=0,sprinting=false,reverse=false})
assert(#r.sent==before,'Invalid movement is not forwarded')
r.emit('volia:vehicle:maneuver:push-input',1,relay.sessionId,input)
assert(#r.sent==before+1 and r.sent[#r.sent].player==2 and r.sent[#r.sent].args[1].id==relay.sessionId,
 'Bounded input from the active pusher goes only to the current owner')
r.emit('volia:vehicle:maneuver:push-input',1,relay.sessionId,input)
assert(#r.sent==before+1,'Input relay is rate limited')
request(1,'end',{sessionId=relay.sessionId});r.advance(60)
r.emit('volia:vehicle:maneuver:push-input',1,relay.sessionId,input)
assert(#r.sent==before+1,'Closed leases cannot send more pushing controls')
print('PASS: occupied pushing, authenticated driver takeover, engine gate and bounded owner input relay')


driver=2
local braking=request(1,'begin',{networkId=10,action='push'});assert(braking.ok)
r.emit('volia:vehicle:maneuver:driver-handbrake',1,10,braking.sessionId,true)
assert(state['volia:vehicle:maneuver'].handbrakeDriver==nil,'The pusher cannot impersonate the driver handbrake')
r.emit('volia:vehicle:maneuver:driver-handbrake',2,10,braking.sessionId,true)
assert(state['volia:vehicle:maneuver'].handbrakeDriver.held and e.Volia.Vehicle.ManeuversServer.isBusy(20),
 'Handbrake holds the vehicle without terminating the push and needs no running engine')
r.emit('volia:vehicle:maneuver:driver-handbrake',2,10,braking.sessionId,false)
assert(not state['volia:vehicle:maneuver'].handbrakeDriver.held,'Driver handbrake release is replicated')
r.emit('volia:vehicle:maneuver:driver-handbrake',2,10,'stale',true)
assert(not state['volia:vehicle:maneuver'].handbrakeDriver.held,'Old handbrake packets cannot change the current push')
request(1,'end',{sessionId=braking.sessionId})
assert(state['volia:vehicle:maneuver']==nil,'Closing the push also releases its handbrake report')

-- Locks are checked both before authorization and throughout the same lease.
driver=0;rotation={x=0,y=0,z=0};velocity=0;distance=1
for _,status in ipairs({2,3,4,7,10})do
 lockStatus=status
 assert(not request(1,'begin',{networkId=10,action='push'}).ok,'Locked vehicles cannot begin pushing')
end
lockStatus=nil;assert(not request(1,'begin',{networkId=10,action='push'}).ok,'Unknown lock state is not permission')
lockStatus=1
local locking=request(1,'begin',{networkId=10,action='push'});assert(locking.ok)
lockStatus=2;assert(not request(1,'push-ready',{sessionId=locking.sessionId}).ok)
assert(not e.Volia.Vehicle.ManeuversServer.isBusy(20),'Locking during preparation releases the lease')
lockStatus=1;locking=request(1,'begin',{networkId=10,action='push'});assert(locking.ok)
assert(request(1,'push-ready',{sessionId=locking.sessionId}).ok)
lockStatus=2;assert(not request(1,'check',{sessionId=locking.sessionId}).ok)
assert(not e.Volia.Vehicle.ManeuversServer.isBusy(20),'Locking during movement releases the lease')
lockStatus=0;locking=request(1,'begin',{networkId=10,action='push'});assert(locking.ok)
request(1,'end',{sessionId=locking.sessionId})
print('PASS: lock denial, unknown lock state, locking during preparation/movement and unlocking')
