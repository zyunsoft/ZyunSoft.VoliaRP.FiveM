local Runtime=dofile('tests/lua/runtime.lua')
local r=Runtime.new();local e=r.env
r.load('shared/core/cooldowns.lua')
local character={id='character',status=2,hasClothing=true}
local connection={userId='user',characters={character}}
local selected='character'
local callback,calls,opened,resumed= nil,0,0,0
e.Volia.ServiceClient={Server={PlayerConnection={get=function()return connection end,CharacterUpdatedEvent='character-updated',updateCharacter=function()end}},Core={Client={execute=function(request,done)
 calls=calls+1;callback=done
 assert(request.awaitOutcome and request.body.operationId=='operation' and request.path:match('/creation/reopen$'))
end}}}
e.Volia.Player.State={getSelectedCharacterId=function()return selected end}
e.Volia.UI.Screens={get=function()return {id='game'}end}
e.Volia.Player.CharacterStatePersistence={suspend=function()return {x=1,y=2,z=3}end}
e.Volia.Player.CharacterSelection={open=function()opened=opened+1;return true end}
e.Volia.Player.Chat={notice=function()end}
e.AddEventHandler('volia:player:character:playing',function()resumed=resumed+1 end)
r.load('shared/core/cooldowns.lua');r.load('server/features/admin/operator.lua');r.load('server/features/admin/character-recreation.lua')
local operationActive=true
local function run()
 local result
 r.call(e.Volia.UI.Requests.handlers['operator-action'],1,{action='recreate-character',characterId='character'},function(value)result=value end,{id='operation',isActive=function()return operationActive end})
 return function()return result end
end
assert(run()().ok==false and calls==0,'Unauthorized recreation cannot reach the service')
r.emit('txAdmin:events:adminAuth',0,{netid=1,isAdmin=true})
local result=run();assert(not result() and calls==1,'A change waits for the service result')
callback(nil,{message='offline'});assert(not result().ok and resumed==1 and opened==0,'A failure restores normal state persistence')
r.advance(1001);result=run();callback({id='character',status=1,hasClothing=true})
assert(result().ok and character.status==1 and character.hasClothing and opened==1,'Successful recreation retains clothing and opens selection')
character.status=2;r.advance(1001);result=run();selected='another';callback({id='character',status=1,hasClothing=true})
assert(result().cancelled and opened==1,'An old callback never changes a replacement character')
selected='character';r.advance(1001);result=run();operationActive=false
callback({id='character',status=1,hasClothing=true})
assert(result().cancelled and opened==1 and character.status==2,'A closed operation cannot affect a replacement connection using the same account and character')

r=Runtime.new();e=r.env
r.load('shared/core/cooldowns.lua')
local allowed,id=true,'character'
local completion, gameCalls, serverCalls, cancelled, closed= nil,0,0,0,0
e.Volia.Player.State={getPlayer=function()error('Selected character is server-only')end}
e.Volia.Player.CharacterSession={getId=function()return id end}
e.PlayerId=function()return 0 end;e.GetPlayerServerId=function()return 1 end;e.PlayerPedId=function()return 101 end
e.Volia.ContextMenus={registerContextProvider=function()end,close=function()closed=closed+1 end}
e.Volia.Cooldowns={tryAction=function()return true end}
e.Volia.UI.serverCallback=function()end
e.Volia.UI.isScreenActive=function()return true end;e.Volia.UI.isGameplayInputAvailable=function()return true end
e.Volia.UI.requestServer=function(name,data,done,metadata)
 serverCalls=serverCalls+1;assert(name=='operator-action' and data.characterId=='character' and metadata.id=='operation');done({ok=true})
end
e.Volia.Minigames={start=function(kind,config,done)
 gameCalls=gameCalls+1;completion=done;assert(kind=='button-mash' and config.minimumDurationMs>=1000);return 'game'
end,cancel=function()cancelled=cancelled+1;completion('cancelled')end}
r.load('client/features/admin/operator.lua')
r.emit('volia:operator:access',65535,true)
local function confirm()
 local result
 r.call(r.callbacks['operator-recreate-confirm'],{},function(value)result=value end,{id='operation'})
 r.advance(1)
 return function()return result end
end
result=confirm();completion('cancelled')
assert(result().cancelled and serverCalls==0,'Escape confirmation does not change character state')
result=confirm();completion('success')
assert(result().ok and serverCalls==1 and closed>=2,'Confirmed actions use the central operation route after releasing menu input')
result=confirm();r.emit('volia:operator:access',65535,false)
assert(result().cancelled and cancelled==1 and serverCalls==1,'Revocation cancels the live confirmation')
print('PASS: operator recreation service outcomes, ownership, stale callbacks, button-mash confirmation, cancellation and revocation')
