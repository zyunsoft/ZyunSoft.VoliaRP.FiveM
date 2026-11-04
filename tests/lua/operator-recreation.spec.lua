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
local id,active='character',true
local serverCalls,closed=0,0
e.Volia.Player.CharacterSession={getId=function()return id end}
e.Volia.ContextMenus={registerContextProvider=function()end,close=function()closed=closed+1 end}
e.Volia.Cooldowns={tryAction=function()return true end}
e.Volia.UI.serverCallback=function()end
e.Volia.UI.isScreenActive=function()return active end
e.Volia.UI.requestServer=function(name,data,done,metadata)
 serverCalls=serverCalls+1;assert(name=='operator-action' and data.action=='recreate-character' and data.characterId=='character' and metadata.id=='operation');done({ok=true})
end
e.Volia.Minigames={start=function()error('Recreation uses the shared confirmation dialog, never a minigame')end}
r.load('client/features/admin/operator.lua')
local function confirm()
 local result
 r.call(r.callbacks['operator-recreate-confirm'],{},function(value)result=value end,{id='operation'})
 return result
end
assert(not confirm().ok and serverCalls==0,'An untrusted caller cannot bypass txAdmin access')
r.emit('volia:operator:access',65535,true)
assert(confirm().ok and serverCalls==1 and closed==1,'Confirmed UI actions use the central operation route directly')
active=false;assert(not confirm().ok and serverCalls==1);active=true
id=nil;assert(not confirm().ok and serverCalls==1);id='character'
r.emit('volia:operator:access',65535,false)
assert(not confirm().ok and serverCalls==1,'Revocation is rechecked after the UI dialog')
print('PASS: operator recreation service outcomes, ownership, stale callbacks, shared dialog dispatch and revocation')
