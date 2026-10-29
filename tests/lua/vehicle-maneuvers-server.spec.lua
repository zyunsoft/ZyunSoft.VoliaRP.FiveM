local Runtime=dofile('tests/lua/runtime.lua')
local r=Runtime.new()
local e=r.env
local handlers,events,attempts={},{},{}
local currentType,rotation,driver,vehicleExists,distance,velocity='automobile',{x=0,y=180,z=30},0,true,1,0
local vertical,fallingPlacement=0,false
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
 assert(action=='flip','Only completed flipping emits ME')
 events[#events+1]={player=player,kind=action,character=character,vehicle=vehicle,id=id,messageType='me'}
 return true
end
e.Volia.Vehicle.publishAttempt=function(player,action,character,vehicle,outcome,_,id)
 assert(action~='flip','Flipping never emits TRY')
 attempts[#attempts+1]={action=action,outcome=outcome}
 if outcome then events[#events+1]={player=player,kind=action,character=character,vehicle=vehicle,id=id} end
 return true
end
r.load('server/features/vehicle/maneuvers.lua')
local send=e.TriggerClientEvent
local placementCalls=0
local dropNext=false
local denyPlacement=false
local relocateTo
e.TriggerClientEvent=function(event,owner,networkId,model,id,anchor)
 send(event,owner,networkId,model,id,anchor)
 if event=='volia:vehicle:maneuver:place-on-ground' then
  assert(type(anchor)=='table' and type(anchor.x)=='number','Placement uses a server-owned origin')
  placementCalls=placementCalls+1
  if dropNext then dropNext=false;return end
  if denyPlacement then r.emit('volia:vehicle:maneuver:placed',owner,networkId,id,false);return end
  rotation={x=0,y=0,z=rotation.z}
  if relocateTo then distance=relocateTo end
  if fallingPlacement then vertical=-5 end
  r.emit('volia:vehicle:maneuver:placed',owner,networkId,id,true)
 end
end
e.Volia.Vehicle.setManeuverOutcomePolicy(function() return true end)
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
assert(#events==1 and events[1].kind=='flip' and events[1].id==start.sessionId and events[1].messageType=='me')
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
currentType='automobile';driver=8;assert(not request(1,'begin',{networkId=10,action='push'}).ok);driver=0
local pushing=request(1,'begin',{networkId=10,action='push'})
assert(pushing.ok)
assert(request(1,'push-ready',{sessionId=pushing.sessionId}).ok and #events==2 and events[2].kind=='push')
assert(not request(1,'push-ready',{sessionId=pushing.sessionId}).ok and #events==2,'Repeated push start cannot duplicate ME')
assert(request(1,'check',{sessionId=pushing.sessionId}).ok)
velocity=7.2;assert(request(1,'check',{sessionId=pushing.sessionId}).ok,'The sprint pushing speed retains the session');velocity=0
driver=8;assert(not request(1,'check',{sessionId=pushing.sessionId}).ok and not e.Volia.Vehicle.ManeuversServer.isBusy(20))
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
 and events[#events].messageType=='me','Flipping succeeds and emits one ME even when the pushing outcome policy denies')
print('PASS: server maneuver validation, exclusivity, one-time flip, chat and lease cleanup')

e.Volia.Vehicle.setManeuverOutcomePolicy(function() return true end)
rotation={x=0,y=0,z=0}
local joining=request(1,'begin',{networkId=10,action='push'});assert(joining.ok)
assert(e.Volia.Vehicle.ManeuversServer.canEnter(20),'Passengers and drivers may request entry during pushing')
e.Volia.Vehicle.ManeuversServer.onEntryAllowed(20,0)
assert(e.Volia.Vehicle.ManeuversServer.isBusy(20),'A passenger does not cancel pushing')
e.Volia.Vehicle.ManeuversServer.onEntryAllowed(20,-1)
assert(not e.Volia.Vehicle.ManeuversServer.isBusy(20),'Authorized driver entry releases the push lease immediately')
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
currentType='bike'
assert(not request(1,'begin',{networkId=10,action='flip'}).ok,'An upright non-automobile is rejected by replicated orientation')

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
