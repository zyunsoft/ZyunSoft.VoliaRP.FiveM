local Runtime=dofile('tests/lua/runtime.lua')
local r=Runtime.new();local e=r.env
local available=true
local calls={};local holdResponse
local noop=function()end
e.Volia.UI={bindingKey=function(command)return command end,isGameplayInputAvailable=function()return available end,
 requestServer=function(name,data,done)
  calls[#calls+1]={name=name,data=data}
  if name=='confirmation-hold' and data.held then holdResponse=done else done({ok=true}) end
 end}
r.load('client/core/ui/confirmation-requests.lua')
local function receive(id,remaining)
 r.emit('volia:confirmations:state',65535,{prompt={id=id,title='Test',message='Test',remainingMs=remaining or 30000,durationMs=30000,holdMs=1000},outgoing={}})
end
local function count(name)local n=0;for _,c in ipairs(calls)do if c.name==name then n=n+1 end end;return n end
r.emit('volia:confirmations:pressed',0);receive('one');r.advance(1200)
assert(count('confirmation-hold')==0,'Pre-held key must release before accepting')
r.emit('volia:confirmations:released',0);r.emit('volia:confirmations:pressed',0);assert(holdResponse);holdResponse({ok=true});r.advance(500)
r.emit('volia:confirmations:released',0);r.advance(700);assert(count('confirmation-answer')==0,'Release discards progress')
r.emit('volia:confirmations:pressed',0);local stale=holdResponse;r.emit('volia:confirmations:released',0);r.emit('volia:confirmations:pressed',0);stale({ok=true});r.advance(1200)
assert(count('confirmation-answer')==0,'Late ack cannot start a new hold')
holdResponse({ok=true});available=false;r.advance(100);available=true;r.advance(1200)
assert(count('confirmation-answer')==0,'Focus loss resets hold while deadline continues')
r.emit('volia:confirmations:released',0);r.emit('volia:confirmations:pressed',0);holdResponse({ok=true});r.advance(1100)
assert(count('confirmation-answer')==1,'Accept once after server ack and full hold')
r.emit('volia:confirmations:state',65535,{outgoing={}})
r.emit('volia:confirmations:released',0);receive('two',1000);r.advance(700);receive('two',30000);r.advance(400)
local last=r.sent[#r.sent]
assert(last.payload.prompt==nil,'Repeated delivery never extends original deadline')
print('PASS: client hold arming, release, stale ack, focus, single acceptance and original deadline')
