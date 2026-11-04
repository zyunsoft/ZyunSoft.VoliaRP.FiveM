-- Integration coverage of the shared outbox and the character-owned providers.
local Runtime=dofile('tests/lua/runtime.lua')
local function clone(v)if type(v)~='table'then return v end;local c={};for k,x in pairs(v)do c[k]=clone(x)end;return c end
local function fixture(journal,offset)
 local r=Runtime.new();local e=r.env;local writes,requests={},{}
 local function canonical(v)
  if type(v)~='table'then return tostring(v)end
  local keys={};for k in pairs(v)do keys[#keys+1]=k end;table.sort(keys,function(a,b)return tostring(a)<tostring(b)end)
  local s='{';for _,k in ipairs(keys)do s=s..tostring(k)..'='..canonical(v[k])..';'end;return s..'}'
 end
 local encoded={};e.json={encode=function(v)local key=canonical(v);encoded[key]=clone(v);return key end,decode=function(v)return clone(assert(encoded[v]))end}
 local seed=journal and(journal.__kvp or{['synchronization:outbox:v1']=journal})or{}
 local kvp=dofile('tests/lua/kvp-fixture.lua')(e,seed)
 e.os={time=function()return 1800000000+math.floor(((offset or 0)+r.now)/1000)end}
 e.GetConvar=function(_,default)return default end
 local character={id='one',healthPercent=100};local connection={userId='user',characters={character}}
 local ped,bucket,selected,hp=1,0,'one',190
 e.Volia.ServiceClient={Core={Client={execute=function(op,done)requests[#requests+1]={op=clone(op),done=done}end}},Server={PlayerConnection={get=function()return connection end}}}
 e.Volia.Player.State={getSelectedCharacterId=function()return selected end}
 e.GetPlayerRoutingBucket=function()return bucket end;e.GetPlayerPed=function()return ped end
 e.DoesEntityExist=function(p)return p~=0 end;e.GetEntityCoords=function()return{x=10,y=20,z=30}end;e.GetEntityHeading=function()return 45 end
 e.GetEntityHealth=function()return hp end;e.GetEntityMaxHealth=function()return 200 end
 local record={history={},version=1,sequence=0}
 e.Volia.Player.Injuries={actor=function()return {character=character}end,record=function()return record end,Health={percent=function(raw)return raw-100 end}}
 r.load('server/core/service/outbox.lua');local q=e.Volia.ServiceClient.Core.Outbox
 r.load('server/core/persistence/snapshots.lua');r.load('shared/player/damage-history.lua');r.load('server/features/injuries/history.lua')
 r.load('server/features/synchronization/characters.lua')
 local function saved()
  local stored=kvp.snapshot();local result={changes={},__kvp=stored}
  for key,value in pairs(stored)do
   if key:sub(1,#'synchronization:outbox:v2:entry:')=='synchronization:outbox:v2:entry:'then result.changes[value.key]=value end
  end
  result.nextAttempt=stored['synchronization:outbox:v2:metadata']and stored['synchronization:outbox:v2:metadata'].nextAttempt
  return result
 end
 local function ack(index)
  local request=requests[index];local receipts={}
  for _,change in ipairs(request.op.body.changes)do receipts[#receipts+1]={key=change.key,observedAtUnixMilliseconds=change.observedAtUnixMilliseconds}end
  request.done({acknowledged=receipts})
 end
 return r,e,q,requests,saved,ack,record,character,function(value)hp=value end,function()connection={userId='user',characters={character}}end
end
local r,e,q,requests,saved,ack,record,character,setHp,refresh=fixture()
r.emit('volia:player:character:playing',0,1,'one');r.advance(1000)
assert(#requests==0,'No early write on startup')
assert(q.peek('character.vitals:one').data.healthPercent==90 and record.recoveredHealth==90)
refresh();setHp(180);r.advance(1000)
assert(q.peek('character.vitals:one').data.healthPercent==80,'Refreshing the service connection does not suspend active character sampling')
local joined={characters={{id='one',stateObservedAt=0}}};e.Volia.Player.CharacterStatePersistence.restoreConnection(joined)
assert(joined.characters[1].healthPercent==80,'Rejoining before the batch must use current server health')
record.episode={id='ep',phase='knocked',startedAt=q.now(),deadline=q.now()+120000,knockHealth=33,cause={category='vehicle'}}
r.emit('volia:injuries:changed',0)
assert(q.peek('character.vitals:one').data.injuryState.consciousness==33)
r.advance(58000);assert(#requests==1 and requests[1].op.path=='/api/fivem/server/synchronization')
assert(#requests[1].op.body.changes==3,'Position, vital state and session share one request')
local firstSession;for _,v in ipairs(requests[1].op.body.changes)do if v.kind=='character.session'then firstSession=v.data.sessionId end end
record.episode.knockHealth=22;r.emit('volia:injuries:changed',0)
ack(1)
assert(q.peek('character.vitals:one').data.injuryState.consciousness==22,'ACK must not clear changes made during HTTP')
r.advance(60000);assert(#requests==2)
requests[2].done(nil,{message='offline'});assert(q.peek('character.vitals:one'),'Failed delivery retains the packet')
r.emit('playerDropped',1)
local savedState=saved();local session=savedState.changes['character.session:'..firstSession]
assert(session and session.data.endedAt and session.data.lastSeenAt==session.data.endedAt,'One session key accumulates its interval and closes on exit')
local rr,ee,qq,replayed=fixture(savedState,120000)
local restored={characters={{id='one',stateObservedAt=0}}};ee.Volia.Player.CharacterStatePersistence.restoreConnection(restored)
assert(restored.characters[1].injuryState.consciousness==22 and restored.characters[1].injuryState.deadline==record.episode.deadline,'Restart keeps knock health and original deadline')
rr.advance(59000);assert(#replayed==0,'Restart cannot accelerate the send interval');rr.advance(1000);assert(#replayed==1)
local newer={characters={{id='one',stateObservedAt=qq.now()+1,positionObservedAt=qq.now()+1,healthPercent=7,positionX=99}}}
ee.Volia.Player.CharacterStatePersistence.restoreConnection(newer)
assert(newer.characters[1].healthPercent==7 and newer.characters[1].positionX==99,'Older queued snapshots cannot override a newer service snapshot')
print('PASS: unified durable batching, no reconnect healing, immutable knock deadline, in-flight changes, failed delivery, interval restart and one row per session')

local sr,se,sq,sent,savedStop,ackStop,stopRecord=fixture()
sr.emit('volia:player:character:playing',0,1,'one');sr.advance(60000)
stopRecord.episode={id='stop',phase='knocked',startedAt=sq.now(),deadline=sq.now()+120000,knockHealth=17,cause={category='vehicle'}}
sr.emit('volia:injuries:changed',0)
sr.emit('onResourceStop',0,'volia');ackStop(1)
local stopped=savedStop()
assert(stopped.changes['character.vitals:one'].data.injuryState.consciousness==17,'Late HTTP callbacks after stop must not clear the durable new state')
local intervals=0;for _,entry in pairs(stopped.changes)do if entry.kind=='character.session'then intervals=intervals+1;assert(entry.data.endedAt)end end
assert(intervals==1,'Shutdown closes the same session interval instead of creating another')
local old=sq.now()-10000
sq.stage('character.position','character.position:legacy','legacy',{x=1,y=2,z=3,heading=0},old)
assert(sq.peek('character.position:legacy').observedAtUnixMilliseconds==old,'Legacy recovery preserves observation time instead of making an old position appear new')
print('PASS: shutdown durability, stale callbacks, closed intervals and original legacy observation times')

local factTime=sq.now()
sq.append('character.damage','damage:1','one',{e={1}},factTime)
sq.append('character.damage','damage:2','other',{e={2}},factTime)
local facts={}
sq.forEach('character.damage','one',function(item)facts[#facts+1]=item;item.data.e[1]=99 end)
assert(#facts==1 and sq.peek('damage:1').data.e[1]==1,'Indexed fact reads are scoped to one character and cannot mutate delivery data')
assert(not pcall(sq.append,'character.damage','damage:1','one',{e={2}},factTime),'The same immutable event ID cannot overwrite another fact')
print('PASS: indexed immutable facts, independent character scopes and defensive copies')

local cr,ce,cq,_,_,ca=fixture()
local released=0
ce.Volia.Player.Injuries.releaseRecord=function(id,player)
 assert(id=='one'and player==1);released=released+1
end
cr.emit('volia:player:character:playing',0,1,'one')
cr.advance(60000);ca(1)
assert(cq.peek('character.vitals:one')==nil)
cr.emit('playerDropped',1)
assert(released==1,'An acknowledged vitals snapshot must not retain the disconnected character cache')
print('PASS: character cache is released after clean synchronization and disconnect')
local sampled=0
local dispose=cq.register('temporary',function()sampled=sampled+1 end)
dispose()
local replacement=cq.register('temporary',function()sampled=sampled+10 end)
dispose();cq.collect()
assert(sampled==10,'A stale disposer cannot remove a replacement outbox provider')
replacement();cq.collect();assert(sampled==10)
print('PASS: outbox registration cleanup cannot delete a newer provider')

local ar,ae,aq,_,persist=fixture()
aq.stage('character.session','session:open','one',{sessionId='open',lastSeenAt=100})
aq.stage('character.session','session:closed','other',{sessionId='closed',lastSeenAt=200,endedAt=200})
aq.checkpoint()
local _,_,recovered=fixture(persist())
assert(recovered.peek('session:open').data.endedAt==100,'Character synchronization closes interrupted sessions at their last observation')
assert(recovered.peek('session:closed').data.endedAt==200,'Already closed sessions are unchanged')
local visited=0
recovered.forEach('character.session',nil,function(item)
 visited=visited+1
 recovered.stage(item.kind,item.key,item.characterId,item.data)
end)
assert(visited==2,'Cross-character reads use a stable snapshot while callbacks stage replacements')
print('PASS: feature-owned interrupted session recovery and stable cross-character outbox traversal')
