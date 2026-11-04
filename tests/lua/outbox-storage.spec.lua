local Runtime=dofile('tests/lua/runtime.lua')
local function clone(v)if type(v)~='table'then return v end;local c={};for k,x in pairs(v)do c[k]=clone(x)end;return c end
local function fixture(seed)
 local r=Runtime.new();local e=r.env;local encoded,serial={},0
 -- Equal tables need equal encodings for immutable replay comparisons.
 local function canonical(v)
  if type(v)~='table'then return tostring(v)end
  local keys={};for k in pairs(v)do keys[#keys+1]=k end;table.sort(keys,function(a,b)return tostring(a)<tostring(b)end)
  local s='{';for _,k in ipairs(keys)do s=s..tostring(k)..'='..canonical(v[k])..';'end;return s..'}'
 end
 e.json={encode=function(v)local key=canonical(v);encoded[key]=clone(v);return key end,decode=function(v)return clone(assert(encoded[v]))end}
 local kvp=dofile('tests/lua/kvp-fixture.lua')(e,seed)
 e.os={time=function()return 1800000000+math.floor(r.now/1000)end}
 local requests={}
 e.Volia.ServiceClient={Core={Client={execute=function(op,done)requests[#requests+1]={op=op,done=done}end}}}
 r.load('server/core/service/outbox.lua')
 local function ack(index)
  local receipts={};for _,v in ipairs(requests[index].op.body.changes)do receipts[#receipts+1]={key=v.key,observedAtUnixMilliseconds=v.observedAtUnixMilliseconds}end
  requests[index].done({acknowledged=receipts})
 end
 return r,e,e.Volia.ServiceClient.Core.Outbox,kvp,requests,ack
end
local r,e,q,kvp,sent,ack=fixture()
local now=q.now()
for i=1,4300 do q.append('fact','fact:'..i,'one',{value=i},now-i)end
q.checkpoint()
assert(kvp.writes==4300 and kvp.flushes==1,'One flush persists a backlog without serializing one giant journal')
local writes,flushes=kvp.writes,kvp.flushes
q.checkpoint();assert(kvp.writes==writes and kvp.flushes==flushes,'Clean checkpoints do no disk work')
q.stage('vitals','vitals:one','one',{hp=90});q.checkpoint()
assert(kvp.writes==writes+1,'One update must not rewrite 4300 unchanged facts')
local reads=kvp.reads;assert(q.peek('fact:1').data.value==1 and kvp.reads==reads+1,'Checkpointed payloads are read from disk on demand')
r.advance(60000)
assert(#sent==1 and #sent[1].op.body.changes==4096)
for i,v in ipairs(sent[1].op.body.changes)do assert(v.data.value==4301-i,'Backlog must be delivered oldest first')end
ack(1)
assert(q.peek('fact:4300')==nil and q.peek('fact:204'))
r.advance(1000)
assert(#sent==2 and #sent[2].op.body.changes==205,'A backlog drains after ACK without another minute of waiting')
q.stage('vitals','vitals:one','one',{hp=70});q.checkpoint()
q.stage('vitals','vitals:one','one',{hp=100},now)
assert(q.peek('vitals:one').data.hp==70,'An older explicitly timestamped sample must not replace a newer queued state')
ack(2)
assert(q.peek('vitals:one').data.hp==70,'Late ACK cannot delete a newer checkpointed state')
local rr,ee,qq,restarted=fixture(kvp.snapshot())
assert(qq.peek('vitals:one').data.hp==70 and qq.peek('fact:1')==nil and restarted.handles()==0,'Restart restores only unacknowledged entries and closes enumeration')
print('PASS: incremental disk checkpoints, lazy payloads, oldest-first bounded batches, backlog drain and ACK race durability')

local fr,fe,fq,fkvp,requests=fixture()
fq.append('fact','fact:one','one',{value=1},fq.now());fq.checkpoint();fr.advance(60000)
requests[1].done(nil,{message='offline'})
local _,_,restored=fixture(fkvp.snapshot())
assert(restored.peek('fact:one').data.value==1,'Offline delivery retains durable facts')
local old={key='old:1',kind='fact',characterId='one',observedAtUnixMilliseconds=1800000000000,data={value=12},immutable=true}
local seed={['synchronization:outbox:v1']={changes={['old:1']=old},nextAttempt=1800000060000}}
local _,_,migrated,mkvp=fixture(seed)
assert(migrated.peek('old:1').data.value==12 and not mkvp.snapshot()['synchronization:outbox:v1'],'Upgrade removes the old journal only after copying all facts')
-- A crash after copying some entries but before removing v1 must be repeatable.
seed['synchronization:outbox:v2:entry:old:1']=clone(old)
local _,_,again,akvp=fixture(seed)
assert(again.peek('old:1').data.value==12 and akvp.handles()==0)
print('PASS: offline replay and restart-safe migration of the existing journal')
