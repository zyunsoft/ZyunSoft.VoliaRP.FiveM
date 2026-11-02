local Runtime=dofile('tests/lua/runtime.lua')
local r=Runtime.new();local e=r.env
e.GetPlayerPed=function(id)return id+100 end
e.DoesEntityExist=function()return true end
e.GetEntityHealth=function()return 100 end
e.GetPlayerRoutingBucket=function()return 0 end
local connections={[1]={},[2]={},[3]={}}
e.Volia.ServiceClient={Server={PlayerConnection={get=function(id)return connections[id] end}}}
e.Volia.Player.State={getSelectedCharacterId=function(id)return connections[id] and 'character-'..id end}
e.Volia.UI={Screens={get=function()return {id='game'}end}}
r.load('shared/core/cooldowns.lua');r.load('server/core/cooldowns.lua');r.load('server/core/ui/confirmation-requests.lua')
local requests=e.Volia.ConfirmationRequests
local results={};local allowed=true
requests.register('test',{validate=function()return allowed end,complete=function(request,result)results[#results+1]={id=request.id,result=result}end})
local function create(sender,recipient)
 return requests.create('test',{initiator=sender,recipient=recipient,operationId='op',title='Title',message='Message'})
end
local function call(name,player,data)
 local result;e.Volia.UI.Requests.handlers[name](player,data,function(value)result=value end);return result
end
local id=assert(create(1,2))
assert(not create(3,2),'Recipient busy is atomic')
assert(not call('confirmation-answer',2,{id=id,accepted=true}).ok,'Cannot bypass hold')
assert(not call('confirmation-answer',3,{id=id,accepted=false}).ok,'Wrong character cannot answer')
assert(call('confirmation-hold',2,{id=id,held=true}).ok)
r.advance(700)
assert(call('confirmation-hold',2,{id=id,held=true}).ok,'Duplicate start does not reset hold')
assert(not call('confirmation-answer',2,{id=id,accepted=true}).ok)
r.advance(300)
assert(call('confirmation-answer',2,{id=id,accepted=true}).ok)
assert(#results==1 and results[1].result=='accepted')
assert(not call('confirmation-answer',2,{id=id,accepted=true}).ok,'Accept exactly once')
local newer=assert(create(3,2))
assert(not call('confirmation-answer',2,{id=id,accepted=false}).ok,'Old answer cannot clear newer prompt')
assert(call('confirmation-snapshot',2,{}).state.prompt.id==newer)
assert(call('confirmation-hold',2,{id=newer,held=true}).ok)
r.advance(500);call('confirmation-hold',2,{id=newer,held=false});r.advance(600)
assert(not call('confirmation-answer',2,{id=newer,accepted=true}).ok,'Release resets hold')
r.advance(30000)
assert(results[2].result=='expired')
local cancelled=assert(create(1,2));allowed=false;r.advance(1000)
assert(results[3].result=='cancelled','Feature context invalidates request')
allowed=true;r.advance(3000)
local disconnected=assert(create(1,2));connections[2]={}
assert(not call('confirmation-snapshot',2,{}).state.prompt,'A reused source cannot read the previous connection prompt')
r.advance(1000)
assert(results[4].id==disconnected and results[4].result=='cancelled','Reused source cannot inherit request')
print('PASS: confirmation busy, authorization, hold, duplicate, release, expiry, context and session guards')

r.advance(3000)
local stale=assert(create(1,2));local before=#r.sent
e.GetEntityHealth=function(ped)return ped==102 and 0 or 100 end
r.advance(1000)
local cleared=false
for index=before+1,#r.sent do
 local event=r.sent[index]
 if event.event=='volia:confirmations:state' and event.player==2 then cleared=not event.args[1].prompt end
end
assert(not call('confirmation-snapshot',2,{}).state.prompt,'Dead recipient cannot retain pending request')
-- The same connection must receive the empty state even though it is no longer a valid actor.
assert(cleared,'Context loss must clear the delivered prompt immediately')

e.GetEntityHealth=function()return 100 end
r.advance(3000)
local actorRequest=assert(create(1,2))
requests.cancelForPlayer(3)
assert(call('confirmation-snapshot',2,{}).state.prompt.id==actorRequest,'An unrelated actor cannot cancel the active participant request')
requests.cancelForPlayer(2)
assert(not call('confirmation-snapshot',2,{}).state.prompt,'The domain can cancel all requests for its interrupted actor')
r.advance(3000)
local failureRequest=assert(create(1,2))
local completedBefore=#results
e.TriggerClientEvent=function()error('delivery failure')end
assert(requests.cancel(failureRequest))
assert(#results==completedBefore+1,'Delivery failure must not suppress domain completion')
