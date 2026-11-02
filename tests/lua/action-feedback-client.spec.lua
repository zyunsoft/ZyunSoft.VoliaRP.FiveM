local Runtime=dofile('tests/lua/runtime.lua')
local r=Runtime.new();local e=r.env
local character='char-1'
local playing=true
e.Volia.Player.CharacterSession={getId=function()return character end}
e.Volia.UI={isScreenActive=function()return playing end}
r.load('client/core/ui/action-feedback.lua')
local event=e.Volia.UI.Contracts.actionFeedback.event
local payload={characterId=character,id='server:1',type='error',title='Транспорт',message='Двері замкнені.'}
r.emit(event,1,payload);assert(#r.sent==0,'Local network spoof is rejected')
payload.characterId='old-character';r.emit(event,65535,payload);assert(#r.sent==0,'Previous character cannot receive a private outcome')
payload.characterId=character
playing=false;r.emit(event,65535,payload);assert(#r.sent==0,'Selection/creation screen ignores gameplay outcomes')
playing=true;r.emit(event,65535,payload)
assert(#r.sent==1 and r.sent[1].type=='ui:notification' and r.sent[1].payload.message==payload.message)
r.emit(event,65535,payload);assert(#r.sent==1,'Duplicate server delivery does not repeat a toast')
payload.id='server:2';payload.type='invalid';r.emit(event,65535,payload);assert(#r.sent==1)
payload.type='error';payload.message=string.rep('x',2001);r.emit(event,65535,payload);assert(#r.sent==1)
r.emit('volia:player:character:loading',0)
character='char-2';payload.characterId='char-1';payload.message='Delayed old result';payload.id='server:3'
r.emit(event,65535,payload);assert(#r.sent==1,'Switching identity invalidates delayed outcomes')
payload.characterId=character;payload.id='server:1';r.emit(event,65535,payload);assert(#r.sent==1,'Loading identity cannot display a gameplay outcome')
r.emit('volia:player:character:spawned',0);r.emit(event,65535,payload);assert(#r.sent==2,'New character has an independent bounded deduplication context')
print('PASS: private feedback source, identity, screen, payload bounds and deduplication')
