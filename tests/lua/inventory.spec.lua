local Runtime = dofile('tests/lua/runtime.lua')
local r = Runtime.new()
local e = r.env
local handlers = {}
local screen, selected, allowed = {id='game'}, 'one', true
local own = {id='one',status=2,firstName='Ігор',lastName='Буревій',outfit={name='Міський'},inventory={weightGrams=10}}
local connection = {characters={own,{id='other',status=2,inventory={secret=true},outfit={}}},secret='never send'}
e.Volia.UI = {Requests={register=function(name,handler)handlers[name]=handler end},Screens={get=function()return screen end}}
e.Volia.Player = {State={getSelectedCharacterId=function()return selected end},Actions={allows=function(action,context)assert(action=='inventory'and context.player==1);return allowed end}}
e.Volia.ServiceClient = {Server={PlayerConnection={get=function(player)assert(player==1);return connection end}}}
r.load('server/core/player/context.lua');r.load('server/features/player/inventory.lua')
local function read(data)
 local result
 handlers['inventory-state'](1,data or{},function(value)assert(not result);result=value end)
 assert(result);return result
end
local result=read({characterId='other'})
assert(result.ok and result.state.characterId=='one' and result.state.inventory==own.inventory)
assert(not result.state.secret and not result.state.characters and not result.secret)
screen={id='character-selection'};assert(not read().ok)
screen={id='game'};allowed=false;assert(not read().ok)
allowed=true;selected='missing';assert(not read().ok)
selected='one';own.status=1;assert(not read().ok)
own.status=2;own.inventory=nil;assert(not read().ok)
own.inventory={};connection=nil;assert(not read().ok)
print('PASS: inventory reads selected owner only, respects screen/action policy and rejects missing state')

local c=Runtime.new();local ce=c.env
local callback,guard,pending
local id,active='one',true
ce.Volia.Player={CharacterSession={getId=function()return id end},Actions={allows=function()return allowed end}}
local previewCallback,rotateCallback,rotationCount
rotationCount=0
ce.PlayerPedId=function()return 101 end
ce.Volia.Presentation={Portrait={stop=function()end,start=function()return true end,isActive=function()return true end,
 rotate=function(owner,delta)assert(owner=='inventory' and delta==80);rotationCount=rotationCount+1;return true end}}
ce.Volia.UI={callback=function(name,run)if name=='inventory-state' then callback=run elseif name=='inventory-preview' then previewCallback=run else assert(name=='inventory-preview-rotate');rotateCallback=run end end,
 registerOverlayGuard=function(name,run)assert(name=='inventory');guard=run end,
 isScreenActive=function(name)return active and name=='game' end,
 requestServer=function(name,data,done,metadata)assert(name=='inventory-state'and metadata=='operation');pending=done end}
c.load('client/features/player/inventory.lua')
local response
callback({},function(value)response=value end,'operation')
id='two';pending({ok=true,state={characterId='one'}});assert(response.cancelled)
callback({},function(value)response=value end,'operation')
pending({ok=true,state={characterId='one'}});assert(not response.ok and response.error)
pending=nil;callback({},function(value)response=value end,'operation')
pending({ok=true,state={characterId='two'}});assert(response.ok)
assert(guard());active=false;assert(not guard())
response=nil;callback({},function(value)response=value end,'operation');assert(response.cancelled)
active=true;id=nil;assert(not guard())
print('PASS: inventory rejects stale character responses and uses shared overlay lifecycle guard')
id='two'
local function rotate(view)
 rotateCallback({viewId=view,deltaX=80},function(value)response=value end)
 return response.ok
end
assert(not rotate('first'))
c.emit('volia:ui:interaction-state',0,{overlayId='inventory'})
previewCallback({viewId='first',enabled=true,bounds={}},function(value)response=value end)
assert(response.ok and rotate('first') and rotationCount==1)
assert(not rotate('stale') and rotationCount==1)
allowed=false;assert(not rotate('first'));allowed=true
active=false;assert(not rotate('first'));active=true
c.emit('volia:ui:interaction-state',0,{overlayId='game-menu'})
assert(not rotate('first') and rotationCount==1)
print('PASS: model rotation accepts only the active inventory view and action policy')

-- Exercise the real transport: frequent completed rotations must not fill its
-- retained operation journal or require a server-clock roundtrip.
local live=Runtime.new()
local le=live.env
live.load('client/core/ui/transport.lua')
local rotated=0
le.PlayerPedId=function()return 101 end
le.Volia.Player={CharacterSession={getId=function()return 'one' end},Actions={allows=function()return true end}}
le.Volia.UI.registerOverlayGuard=function()end
le.Volia.UI.isScreenActive=function(name)return name=='game' end
le.Volia.UI.isScreenContextCurrent=function(page)return page.revision==1 end
le.Volia.Presentation={Portrait={start=function()return true end,stop=function()end,isActive=function()return true end,
 rotate=function(_,delta)assert(delta==1);rotated=rotated+1;return true end}}
le.TriggerServerEvent=function()error('Local preview must not contact the server')end
live.load('client/features/player/inventory.lua')
live.emit('volia:ui:interaction-state',0,{overlayId='inventory'})
local function localPreview(name,data)
 local answer
 live.callbacks[name](data,function(value)assert(not answer);answer=value end)
 assert(answer,'Preview must reply immediately')
 return answer
end
assert(localPreview('inventory-preview',{viewId='stress',enabled=true,bounds={}}).ok)
for _=1,le.Volia.UI.Contracts.transport.maximumRequests*3 do
 assert(localPreview('inventory-preview-rotate',{viewId='stress',deltaX=1}).ok)
end
assert(rotated==le.Volia.UI.Contracts.transport.maximumRequests*3)
assert(localPreview('inventory-preview-rotate',{viewId='stress',deltaX=1,__page={revision=0}}).cancelled)
assert(not localPreview('inventory-preview-rotate',{viewId='stale',deltaX=1}).ok)
assert(localPreview('inventory-preview',{viewId='stress',enabled=false}).ok)
assert(not localPreview('inventory-preview-rotate',{viewId='stress',deltaX=1}).ok)
print('PASS: real preview transport supports sustained rotation without operation retention, clock sync or server traffic')
