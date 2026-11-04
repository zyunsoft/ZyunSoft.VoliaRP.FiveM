local Runtime=dofile('tests/lua/runtime.lua')
local function fixture()
 local r=Runtime.new();local e=r.env
 local state={seats={[-1]=101,[0]=102},connections={},messages={},speed=0,blocked={},failStep=false,bucket=0,requests=0}
 for id=1,3 do state.connections[id]={characters={{id='char'..id,status=2,gender=1,firstName='Name',lastName='Test'}}};r.players[id]='P'..id end
 e.Volia.ServiceClient={Server={PlayerConnection={get=function(id)return state.connections[id]end}}}
 e.Volia.Player.State={getSelectedCharacterId=function(id)return 'char'..id end}
 e.Volia.Player.Chat={displayName=function()return 'Незнайомець' end}
 e.Volia.Player.Actions={allows=function(_,context)return context.player~=state.knocked end}
 e.Volia.UI={Screens={get=function()return {id='game'}end}}
 e.Volia.Vehicle={actionCooldownKey='vehicle:actions',actionCooldownMilliseconds=1000,
  SeatbeltServer={isFastened=function(id)return state.blocked[id] end},resolve=function()return {}end,
  publishAttempt=function(player,action,_,_,outcome,_,op)state.messages[#state.messages+1]={player=player,action=action,op=op,outcome=outcome};return true end,
  publishCompleted=function(player,action,_,_,op,context)state.messages[#state.messages+1]={player=player,action=action,op=op,seat=context and context.seat};return true end}
 e.GetPlayerPed=function(id)return id+100 end
 e.DoesEntityExist=function(entity)return entity==10 or entity>=101 and entity<=103 end
 e.GetEntityType=function()return 2 end
 e.GetEntityHealth=function()return 100 end
 e.GetPlayerRoutingBucket=function()return 0 end
 e.GetEntityRoutingBucket=function()return state.bucket end
 e.GetEntityModel=function()return 1000 end
 e.NetworkGetEntityFromNetworkId=function(id)return id==20 and 10 or 0 end
 e.GetVehiclePedIsIn=function(ped)for _,value in pairs(state.seats)do if ped==value then return 10 end end;return 0 end
 e.GetPedInVehicleSeat=function(_,seat)return state.seats[seat] or 0 end
 e.GetEntitySpeed=function()return state.speed end
 e.GetVehicleModelNumberOfSeats=function()return state.count or 4 end
 r.load('shared/core/cooldowns.lua');r.load('server/core/cooldowns.lua');r.load('server/core/ui/confirmation-requests.lua');r.load('server/core/player/action-feedback.lua');r.load('server/core/player/context.lua');r.load('server/features/vehicle/seat-transfers.lua')
 local handlers=e.Volia.UI.Requests.handlers
 local sequence=0
 function state.call(name,player,data)
  sequence=sequence+1;local result
  r.call(handlers[name],player,data,function(value)result=value end,{id='op-'..sequence})
  return result
 end
 local original=e.TriggerClientEvent
 e.TriggerClientEvent=function(event,player,data)
  original(event,player,data)
  assert(event~='volia:vehicle:seat-transfer:minigame','Transfers must not request a minigame')
  if event=='volia:vehicle:seat-transfer:progress' then
   state.progress=state.progress or {};state.progress[player]=data
   if not state.deferProgress then e.SetTimeout(2000,function()state.call('vehicle-seat-transfer-progress',player,{id=data.id,success=true})end)end
  end
  if event=='volia:vehicle:seat-transfer:step' then
   state.lastStep=data
   if state.expectPushStop and data.target==-1 then assert(state.pushStopped,'Push must stop before driver move is issued') end
   state.steps=(state.steps or 0)+1
   if state.onStep then state.onStep(data,state.steps) end
   if state.failStep or state.steps==state.failOnStep then return end
   local response=state.call('vehicle-seat-transfer-step',player,{id=data.id,sequence=data.sequence})
   if response.ok then
    assert((state.seats[data.target] or 0)==0,'Never evict another occupant')
    state.seats[data.from]=nil;state.seats[data.target]=player+100
   end
  end
 end
 function state.request(seat)return state.call('vehicle-seat-transfer-request',1,{networkId=20,seat=seat,seatLimit=2})end
 function state.accept()
  local prompt=state.call('confirmation-snapshot',2,{}).state.prompt;assert(prompt)
  state.call('confirmation-hold',2,{id=prompt.id,held=true});r.advance(1000)
  return state.call('confirmation-answer',2,{id=prompt.id,accepted=true})
 end
 return r,e,state
end
local r,e,s=fixture()
assert(s.request(1).ok);assert(not s.request(0).ok,'Central cooldown prevents immediate next action');r.advance(2100)
assert(s.seats[1]==101 and #s.messages==2 and s.messages[1].action=='seatTransferStart' and s.messages[2].seat==1,'Free move publishes only after observed result')
r,e,s=fixture();assert(s.request(0).ok)
assert(not s.call('vehicle-seat-transfer-request',2,{networkId=20,seat=-1}).ok,'Cross request rejected')
assert(#s.messages==0 and s.seats[-1]==101 and s.seats[0]==102,'Waiting does not move occupants')
assert(s.accept().ok);r.advance(2100)
assert(s.seats[-1]==102 and s.seats[0]==101 and #s.messages==2 and s.messages[1].action=='seatSwapStart' and s.messages[2].action=='seatSwap' and s.messages[2].outcome==true,'Consented staged swap observed for both actors')
r,e,s=fixture();s.count=2
local denied=s.request(0);assert(not denied.ok and denied.error:find('проміжне'),'Full two-seat swap safely rejected')
r,e,s=fixture();s.blocked[1]=true;assert(not s.request(1).ok,'Belt never silently removed')
r,e,s=fixture();s.speed=20;assert(s.request(1).ok);r.advance(2100);assert(s.seats[-1]==101 and #s.messages==0,'Unsafe speed does not move')
r,e,s=fixture();assert(s.request(0).ok);s.seats[0]=103;r.advance(1000)
assert(not s.call('confirmation-snapshot',2,{}).state.prompt,'Changed occupant invalidates consent')
r,e,s=fixture();s.failStep=true;assert(s.request(1).ok);r.advance(9000)
assert(s.seats[-1]==101 and #s.messages==2 and s.messages[1].action=='seatTransferStart' and s.messages[2].action=='seatTransfer' and not s.messages[2].outcome and e.Volia.Vehicle.SeatTransfers.canEnter(10,1),'Failed step releases reservation and never reports success')
r,e,s=fixture();s.failOnStep=2;assert(s.request(0).ok);assert(s.accept().ok);r.advance(10000)
assert(s.seats[-1]==101 and s.seats[0]==102 and #s.messages==2 and s.messages[2].outcome==false,'Partial swap rolls back through vacant original seat')
r,e,s=fixture();s.onStep=function(data,index)if index==2 then s.seats[-1]=103 end end
assert(s.request(0).ok);assert(s.accept().ok);r.advance(10000)
assert(s.seats[-1]==103 and #s.messages==2 and s.messages[2].outcome==false,'A new occupant is never evicted by rollback')
r,e,s=fixture();s.seats[1]=103;assert(s.request(0).ok)
assert(s.call('vehicle-seat-transfer-request',3,{networkId=20,seat=2}).ok);r.advance(2100)
assert(s.seats[2]==103,'Unrelated free-seat move remains possible during consent wait')
assert(s.accept().ok);r.advance(2100)
assert(s.seats[-1]==102 and s.seats[0]==101,'Independent operation cannot overwrite pending swap')
print('PASS: free transfer, consent swap, cross requests, full occupancy, belt, speed, context and timeout')
r,e,s=fixture();assert(s.request(0).ok)
local prompt=s.call('confirmation-snapshot',2,{}).state.prompt
assert(s.call('confirmation-answer',2,{id=prompt.id,accepted=false}).ok)
assert(#s.messages==1 and s.messages[1].outcome==false,'Decline reports the actual failed exchange once')
s.call('confirmation-answer',2,{id=prompt.id,accepted=false})
assert(#s.messages==1,'Repeated decline cannot duplicate chat')

assert(not e.Volia.UI.Requests.handlers['vehicle-seat-transfer-minigame'],'Removed minigame endpoint cannot authorize a transfer')
r,e,s=fixture();s.failStep=true;assert(s.request(1).ok);r.advance(2001)
assert(s.lastStep and s.seats[-1]==101,'Free transfer goes to the authorized step after its progress')
assert(not s.call('vehicle-seat-transfer-step',2,{id=s.lastStep.id,sequence=s.lastStep.sequence}).ok,'Only the selected actor may authorize a step')
e.Volia.Vehicle.SeatTransfers.cancelActor(1)
assert(not s.call('vehicle-seat-transfer-step',1,{id=s.lastStep.id,sequence=s.lastStep.sequence}).ok,'Late step cannot resurrect a cancelled operation')
r,e,s=fixture();assert(s.request(0).ok);s.blocked[2]=true;r.advance(1000)
assert(not e.Volia.Vehicle.SeatTransfers.isActorBusy(1) and not s.steps,'Passenger belt change cancels pending consent')
r,e,s=fixture();assert(s.request(1).ok);s.seats[1]=103;r.advance(2300)
assert(not s.steps and not e.Volia.Vehicle.SeatTransfers.isActorBusy(1),'New occupant before execution cannot be evicted')
r,e,s=fixture();s.failStep=true;assert(s.request(1).ok);r.advance(17000)
assert(not e.Volia.Vehicle.SeatTransfers.isActorBusy(1),'Silent client cannot hold actor forever')

r,e,s=fixture();s.seats[-1]=nil;s.seats[0]=101;s.seats[1]=102
 e.Volia.Vehicle.ManeuversServer={canEnter=function()return true end,onEntryAllowed=function(vehicle,seat)
 assert(vehicle==10);if seat==-1 then s.driverEntry=true end
 end}
assert(s.request(-1).ok);r.advance(2100)
assert(s.driverEntry and not s.pushStopped and s.seats[-1]==101,'Passenger taking driver seat only notifies the maneuver owner; no forced stop')

-- Permission is revalidated at the exact step, including changes after it was queued.
r,e,s=fixture();s.onStep=function()s.speed=20 end
assert(s.request(1).ok);r.advance(9000)
assert(s.seats[-1]==101 and not e.Volia.Vehicle.SeatTransfers.isActorBusy(1),'Acceleration before step authorization cancels safely')
r,e,s=fixture();s.onStep=function()e.GetEntitySpeed=function()error('injected native failure')end end
assert(s.request(1).ok);r.advance(2300)
assert(not e.Volia.Vehicle.SeatTransfers.isActorBusy(1) and e.Volia.Vehicle.SeatTransfers.canEnter(10,1),'Native failure releases actor and reservations')
r,e,s=fixture();s.failStep=true;assert(s.request(1).ok);r.advance(2001)
local original=e.TriggerClientEvent
e.TriggerClientEvent=function(event,...)if event=='volia:vehicle:seat-transfer:end' then error('delivery failure')end;return original(event,...)end
e.Volia.Vehicle.SeatTransfers.cancelActor(1)
assert(not e.Volia.Vehicle.SeatTransfers.isActorBusy(1) and e.Volia.Vehicle.SeatTransfers.canEnter(10,1),'Delivery failures cannot retain locks')
r,e,s=fixture();assert(s.request(1).ok);s.seats[-1]=nil;r.advance(2300)
assert(not e.Volia.Vehicle.SeatTransfers.isActorBusy(1) and not s.steps,'Forced driver removal cancels queued movement')
r,e,s=fixture();s.onStep=function()s.seats[-1]=nil end
assert(s.request(1).ok);r.advance(2300)
assert(not e.Volia.Vehicle.SeatTransfers.isActorBusy(1) and s.seats[1]==nil,'Forced removal before authorization never teleports driver back inside')
r,e,s=fixture();e.Volia.Vehicle.ManeuversServer={canEnter=function()return not s.flipping end,onEntryAllowed=function()end}
s.onStep=function()s.flipping=true end
assert(s.request(1).ok);r.advance(9000)
assert(s.seats[-1]==101 and not e.Volia.Vehicle.SeatTransfers.isActorBusy(1),'A conflicting maneuver before step authorization prevents the move')
r,e,s=fixture();s.failStep=true;assert(s.request(1).ok);r.advance(2001)
e.GetEntitySpeed=function()error('watch failure')end;r.advance(2300)
assert(not e.Volia.Vehicle.SeatTransfers.isActorBusy(1),'A failed asynchronous watcher releases the operation')
r,e,s=fixture()
e.Volia.Vehicle.publishCompleted=function()error('narration failure')end
assert(not s.request(1).ok and not e.Volia.Vehicle.SeatTransfers.isActorBusy(1),'Failed startup cannot retain actor ownership')

-- Exercise real vehicle narration and shared feedback together with transfer completion.
local function feedbackFixture(hidden)
 local r,e,s=fixture()
 for id,connection in pairs(s.connections)do connection.settings={chatServerRoleplayEnabled=not hidden} end
 r.load('shared/player/vehicle.lua');r.load('shared/player/vehicle-presentation.lua')
 local sequence=0
 e.Volia.Player.Chat.publishAction=function(player,kind,text,result,options)
  sequence=sequence+1
  if options and options.feedback then
   e.Volia.Player.ActionFeedback.publishIfHidden(player,'char'..player,'narration:'..sequence,options.feedback)
  end
  return true
 end
 r.load('server/features/vehicle/chat.lua')
 return r,e,s
end
local function feedbackFor(r,e,player)
 local found={}
 for _,event in ipairs(r.sent)do
  assert(event.event~='volia:vehicle:seat-transfer:feedback','Legacy feature feedback must no longer be emitted')
  if event.event==e.Volia.UI.Contracts.actionFeedback.event and event.player==player then found[#found+1]=event.args[1] end
 end
 return found
end
for _,hidden in ipairs({true,false})do
 r,e,s=feedbackFixture(hidden)
 s.failStep=true;assert(s.request(1).ok);r.advance(9000)
 local messages=feedbackFor(r,e,1)
 assert(#messages==1 and messages[1].title=='Пересадка','A failed transfer has one shared outcome regardless of RP visibility')
 assert(messages[1].message=='Не вдалося завершити пересадку. Місця перевірено повторно.','Keep the actual reason rather than a generic RP summary')
 assert(messages[1].characterId=='char1' and #feedbackFor(r,e,2)==0,'Only actual participants receive feedback')
 assert(not s.call('vehicle-seat-transfer-step',1,{id=s.lastStep.id,sequence=s.lastStep.sequence}).ok)
 assert(#feedbackFor(r,e,1)==1,'Late completion cannot repeat feedback')
end
r,e,s=feedbackFixture(true);assert(s.request(0).ok)
local prompt=s.call('confirmation-snapshot',2,{}).state.prompt
assert(s.call('confirmation-answer',2,{id=prompt.id,accepted=false}).ok)
for player=1,2 do
 local messages=feedbackFor(r,e,player)
 assert(#messages==1 and messages[1].message=='Обмін місцями відхилено.','Each participant receives the same single factual result')
end
assert(#feedbackFor(r,e,3)==0,'Nearby observers never receive private transfer feedback')
print('PASS: transfer outcomes use shared feedback once per participant, with hidden or visible RP')

r,e,s=fixture();s.deferProgress=true;assert(s.request(1).ok)
local id=s.progress[1].id
assert(not e.Volia.Vehicle.SeatTransfers.canEnter(10,1),'Target is reserved during progress')
assert(not s.call('vehicle-seat-transfer-progress',3,{id=id,success=true}).ok,'A third party cannot complete progress')
r.advance(1999);assert(not s.steps and s.seats[-1]==101)
assert(not s.call('vehicle-seat-transfer-progress',1,{id=id,success=true}).ok,'The server rejects premature completion')
assert(not e.Volia.Vehicle.SeatTransfers.isActorBusy(1),'Early completion releases reservations')
r,e,s=fixture();s.deferProgress=true;assert(s.request(0).ok);assert(not s.progress,'No timer before consent')
assert(s.accept().ok);assert(s.progress[1] and s.progress[2]);id=s.progress[1].id
r.advance(2000);assert(s.call('vehicle-seat-transfer-progress',1,{id=id,success=true}).ok and not s.steps,'Exchange waits for both participants')
assert(s.call('vehicle-seat-transfer-progress',2,{id=id,success=false}).ok)
assert(not s.steps and s.seats[-1]==101 and s.seats[0]==102 and not e.Volia.Vehicle.SeatTransfers.isActorBusy(1),'Either participant cancels the whole exchange before movement')
assert(not s.call('vehicle-seat-transfer-progress',1,{id=id,success=true}).ok,'Late completion cannot revive cancellation')
r,e,s=fixture();s.deferProgress=true;assert(s.request(1).ok);r.advance(10001)
assert(not e.Volia.Vehicle.SeatTransfers.isActorBusy(1) and e.Volia.Vehicle.SeatTransfers.canEnter(10,1),'Silent progress cannot retain seats indefinitely')
print('PASS: server timing, reservation during progress, consent ordering, both participants and cancellation')
r,e,s=fixture();s.deferProgress=true;assert(s.request(1).ok);s.knocked=1;r.advance(100)
assert(not s.steps and not e.Volia.Vehicle.SeatTransfers.isActorBusy(1),'Core incapacitation policy cancels progress even before the knock event arrives')
