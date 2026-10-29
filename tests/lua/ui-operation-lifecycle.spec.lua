local Runtime=dofile('tests/lua/runtime.lua');local r=Runtime.new();local e=r.env
local connection={userId='one'}
e.Volia.ServiceClient={Server={PlayerConnection={get=function()return connection end}}}
e.json={encode=function()return '{}'end};e.exports={volia={fingerprintUiRequest=function(_,value)return value end}}
r.load('shared/core/cooldowns.lua');r.load('server/core/ui/requests.lua')
local ui=e.Volia.UI;local calls,late=0,nil
local function request(id,name)
 r.emit(ui.Contracts.transport.requestEvent,1,{id=id,name=name,data={},createdAt=os.time()*1000})
 return r.sent[#r.sent].args[2]
end
ui.Requests.register('character-selection-play',function(_,_,done)calls=calls+1;late=done end,{timeoutMs=10})
request('uncertain','character-selection-play');r.advance(10)
local progress=request('uncertain','character-selection-play')
assert(progress.pending and progress.unknown and calls==1,'Uncertain operations remain observable without re-execution')
assert(not request('other','character-selection-play').ok,'Uncertain mutation retains serialization ownership')
late({ok=true});assert(request('uncertain','character-selection-play').ok and calls==1,'Late actual outcome replaces uncertainty')
local active,lateCancel
ui.Requests.register('confirmation-cancel',function(_,_,done,context)active=context.isActive;lateCancel=done end,{timeoutMs=10,cancel=function()return true end})
request('cancel','confirmation-cancel');r.advance(10)
assert(not active() and request('cancel','confirmation-cancel').cancelled,'Proven cancellation releases the operation')
lateCancel({ok=true});assert(request('cancel','confirmation-cancel').cancelled,'Cancelled operation ignores late completion')
request('disconnect','character-selection-play');r.emit('playerDropped',1);r.advance(10)
assert(next(r.timers)==nil,'Disconnect clears lifecycle timers')
local actual
ui.Requests.register('two-factor-status',function(_,_,done)actual=done end,{timeoutMs=10,cancel=function()error('unsafe cancellation')end})
request('cancel-error','two-factor-status');r.advance(10)
assert(request('cancel-error','two-factor-status').unknown,'A failed cancellation must not manufacture failure or release uncertain work')
actual({ok=true});assert(request('cancel-error','two-factor-status').ok)
print('PASS: explicit cancellation, uncertain writes, late actual result, serialization, deduplication and disconnect')
