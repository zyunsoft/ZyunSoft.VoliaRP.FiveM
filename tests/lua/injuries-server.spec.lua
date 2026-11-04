local Runtime=dofile('tests/lua/runtime.lua')
local function clone(value,stack)
 if type(value)~='table'then return value end
 stack=stack or{};assert(not stack[value],'Circular injury journal');stack[value]=true
 local copy={};for k,v in pairs(value)do copy[k]=clone(v,stack)end;stack[value]=nil;return copy
end
local function fixture(saved,wall)
 local r=Runtime.new();local e=r.env;local s={health={[101]=200,[102]=200,[103]=200},coords={[101]={x=0,y=0,z=10},[102]={x=1,y=0,z=10},[103]={x=2,y=0,z=10}},connections={},buckets={},chat={},journal=saved,rng=0}
 e.os=setmetatable({time=function()return(wall or 1800000000)+math.floor(r.now/1000)end},{__index=os})
 e.Volia.ServiceClient={Server={PlayerConnection={get=function(player)return s.connections[player]end}}}
 e.Volia.ConfirmationRequests={cancelForPlayer=function(player)s.cancelledConfirmations=player end}
 e.Volia.Player.State={getSelectedCharacterId=function(player)local c=s.connections[player];return c and c.characters[1].id end}
 e.Volia.Player.ChatAcquaintanceResolver={isAcquainted=function()return false end}
 e.Volia.UI={Screens={get=function(player)return {id=s.screen and s.screen[player]or'game'}end,onChange=function()end}}
 e.Volia.Player.Chat={publishAction=function(player,kind,text,result,options)s.chat[#s.chat+1]={player=player,kind=kind,text=text,result=result,id=options.id,feedback=options.feedback};return true end}
 r.load('server/core/player/spawn-position.lua')
 e.GlobalState={};e.GetResourceKvpString=function()return nil end
 local encoded,serial={},0
 e.json={encode=function(value)serial=serial+1;local key=tostring(serial);encoded[key]=clone(value);return key end,decode=function(key)return clone(encoded[key])end}
 local snapshots=clone(saved and saved.__snapshots or{})
 e.GetResourceKvpString=function(key)return snapshots[key]and e.json.encode(snapshots[key])end
 e.SetResourceKvp=function(key,value)s.snapshotWrites=s.snapshotWrites or{};s.snapshotWrites[key]=(s.snapshotWrites[key]or 0)+1;snapshots[key]=e.json.decode(value)end
 e.DeleteResourceKvp=function(key)snapshots[key]=nil end
 r.load('server/core/persistence/snapshots.lua')
 e.GetPlayerPed=function(player)return player+100 end
 e.DoesEntityExist=function(ped)return s.health[ped]~=nil end
 e.GetEntityMaxHealth=function()return 200 end
 e.GetEntityHealth=function(ped)return s.health[ped]end;e.GetPedArmour=function()return 0 end
 e.GetEntityCoords=function(ped)return s.coords[ped]end
 e.GetPlayerRoutingBucket=function(player)return s.buckets[player]or 0 end
 e.GetVehiclePedIsIn=function()return s.vehicle and 10 or 0 end
 e.NetworkGetEntityFromNetworkId=function(id)return id end
 e.GetHashKey=function(name)return #name end;e.CancelEvent=function()s.cancelled=true end
 e.math=setmetatable({random=function(a,b)if a then return math.random(a,b)end;s.rng=s.rng+1;return .5 end},{__index=math})
 for player=1,3 do r.players[player]='P'..player;s.connections[player]={userId='user'..player,characters={{id='char'..player,status=2,gender=player==1 and 2 or 1,firstName='Secret',lastName='Name',creationPosition={x=50,y=60,z=10,heading=20}}}}end
 r.load('shared/core/cooldowns.lua');r.load('shared/player/actions.lua');r.load('shared/player/damage-sources.lua');r.load('shared/player/injuries.lua');r.load('shared/player/damage-history.lua');r.load('shared/world/zones.lua')
 e.Volia.World.Zones.get=function(player)return{type=s.green and player==1 and'green'or'normal'}end
 for player=1,3 do local character=s.connections[player].characters[1];character.injuryState=saved and saved[character.id]end
 local historyQueue=clone(saved and saved.__damageEvents or{})
 e.json.null=false
 e.Volia.ServiceClient.Core={Outbox={checkpoint=function()end,now=function()return e.os.time()*1000+r.now%1000 end,
  append=function(kind,key,id,data,at)historyQueue[key]={kind=kind,key=key,characterId=id,data=clone(data),observedAtUnixMilliseconds=at}end,
  forEach=function(kind,id,callback)for _,entry in pairs(historyQueue)do if entry.kind==kind and entry.characterId==id then callback(entry)end end end},
  Client={execute=function(query,done)
   s.historyReads=(s.historyReads or 0)+1;s.lastHistoryQuery=query.body
   if s.historyError then done(nil,{code='unavailable'})else done({})end
  end}}
 r.load('server/features/injuries/history.lua')
 e.AddEventHandler('volia:injuries:changed',function()
  s.journal={};e.Volia.Player.Injuries.forEachRecord(function(id,record)s.journal[id]=e.Volia.Player.Injuries.History.export(record)end);s.journal.__damageEvents=clone(historyQueue);s.journal.__snapshots=clone(snapshots)
 end)
 r.load('server/core/player/identity.lua');r.load('server/core/player/context.lua');r.load('server/features/injuries/state.lua');r.load('server/features/injuries/interactions.lua');r.load('server/features/injuries/damage.lua')
 s.I=e.Volia.Player.Injuries
 function s.surface()for player=1,3 do s.I.contexts[player]={ped=player+100,ground=not s.water,at=r.now}end end
 function s.advance(ms)for _=1,math.ceil(ms/100)do s.surface();r.advance(math.min(100,ms));ms=ms-100 end end
 function s.call(name,player,data)local result;r.call(e.Volia.UI.Requests.handlers[name],player,data,function(value)result=value end);return result end
 function s.knock(player)
  local actor=s.I.actor(player or 1)
  s.health[actor.ped]=200
  return s.I.knock(actor,s.I.addDamage(actor,{category='vehicle',healthDelta=100,confidence='server-observed',attacker=e.Volia.Player.Identity.capture(3)}))
 end
 function s.start(action,player)
  s.surface();return s.call('injury-interaction-start',player or 2,{target=1,episodeId=s.I.snapshot(1).episodeId,action=action or'firstAid',clearLos=true})
 end
 return r,e,s
end
local r,e,s=fixture();local I=s.I;local episode=s.knock();local deadline=episode.deadline;local health=s.health[101]
local started=s.start();assert(started.ok)
assert(not s.start('finish',3).ok,'One reservation per target')
assert(not s.call('injury-interaction-cancel',1,{id=started.id}).ok,'Victim cannot cancel another actor session')
assert(not s.call('injury-interaction-cancel',3,{id=started.id}).ok,'Third party cannot cancel session')
assert(s.call('injury-interaction-cancel',2,{id=started.id}).status=='cancelled')
s.advance(4000)
assert(s.call('injury-interaction-result',2,{id=started.id,success=true,clearLos=true}).status=='cancelled')
assert(s.rng==0 and #s.chat==2 and s.chat[2].kind=='me' and episode.deadline==deadline and s.health[101]==health and not episode.careRetryAt,'Cancellation changes no HP, reason, deadline, chance or failed-care cooldown')
assert(s.start().ok,'Cancellation releases target reservation')
r,e,s=fixture();I=s.I;episode=s.knock();started=s.start();I.setFirstAidChanceProvider(function()return 0 end);s.advance(3100)
assert(s.call('injury-interaction-result',2,{id=started.id,success=true,clearLos=true}).status=='failure')
assert(s.rng==0 and #s.chat==4 and s.chat[2].kind=='me' and s.chat[3].result=='failure' and s.chat[4].kind=='do' and not episode.careRetryAt)
assert(s.chat[3].feedback==false and s.chat[4].feedback.type=='error' and s.chat[4].feedback.message=='Стан пораненого не вдалося стабілізувати.','Only the terminal first-aid outcome supplies factual private feedback')
s.call('injury-interaction-result',2,{id=started.id,success=true,clearLos=true});assert(s.rng==0,'A fixed failure and repeated completion never roll')
assert(s.call('injury-target',2,{target=1}).injury.firstAid,'A failed attempt does not lock the context-menu action')
started=s.start();assert(started.ok,'The same helper can retry immediately after a completed failure')
assert(not s.start('firstAid',3).ok,'Retries still reserve the target against simultaneous helpers')
s.advance(3100)
assert(s.call('injury-interaction-result',2,{id=started.id,success=true,clearLos=true}).status=='failure'and s.rng==0)
I.setFirstAidChanceProvider(function()return 100 end)
started=s.start();assert(started.ok,'Repeated failures do not exhaust attempts or extend the original injury deadline')
s.advance(3100)
assert(s.call('injury-interaction-result',2,{id=started.id,success=true,clearLos=true}).status=='committed'and s.rng==0)
r,e,s=fixture();episode=s.knock();started=s.start()
s.call('injury-interaction-cancel',2,{id=started.id})
assert(not s.start().ok,'Start/cancel spam remains blocked by the shared interaction cooldown')
s.advance(3001);assert(s.start().ok,'The shared cooldown allows another attempt after its interval')
r,e,s=fixture();I=s.I;episode=s.knock();started=s.start();s.advance(3100)
assert(s.call('injury-interaction-result',2,{id=started.id,success=true,clearLos=true}).status=='committed')
assert(s.rng==0,'Default aid succeeds without a random roll')
assert(s.call('injury-interaction-cancel',2,{id=started.id}).status=='committed','Late cancel never rolls back accepted recovery')
local state=I.snapshot(1);assert(state.phase=='recovering' and not state.recovery.position and #state.history==1)
s.health[101]=110
assert(s.call('injury-recovery-ack',1,{id=state.recovery.id,version=state.recovery.version,success=true}).ok)
assert(not I.isKnocked(1)and #I.snapshot(1).history==0 and s.chat[#s.chat-1].result=='success' and s.chat[#s.chat].kind=='do','Confirmed aid starts a fresh recent history and reports only confirmed success')
s.advance(2500);s.health[101]=109;s.advance(100);assert(not I.isKnocked(1),'Ten percent recovery cannot retrigger knock through a high threshold')
r,e,s=fixture();I=s.I;episode=s.knock();assert(not s.start('finish').ok,'Finishing is no longer an interaction')
I.applyKnockDamage(I.actor(1),{category='melee',healthDelta=100,attacker=e.Volia.Player.Identity.capture(3)})
state=I.snapshot(1);assert(state.phase=='recovering'and state.recovery.position.x==50 and #state.history==0 and s.rng==0,'Real damage exhausts knock health and uses the shared recovery')
assert(not s.call('injury-recovery-ack',3,{id=state.recovery.id,version=state.recovery.version,success=true}).ok)
r,e,s=fixture();I=s.I;episode=s.knock();s.green=true;assert(s.start('firstAid').ok,'Aid remains available in a green zone')
r,e,s=fixture();I=s.I;episode=s.knock();started=s.start();s.coords[102].x=20;s.advance(100)
assert(s.call('injury-interaction-result',2,{id=started.id,success=true,clearLos=true}).status=='cancelled','Distance loss cancels the complete session')
r,e,s=fixture();I=s.I;episode=s.knock();started=s.start();s.connections[2]={userId='new',characters={{id='replacement',status=2}}};s.advance(100)
assert(not s.call('injury-interaction-cancel',2,{id=started.id}).ok and not I.interactionStatus('char1'),'Source reuse cannot control old operations')
r,e,s=fixture();I=s.I;episode=s.knock();assert(not s.call('injury-surrender',1,{episodeId=episode.id,held=true}).ok)
s.advance(120000);started=s.start();assert(started.ok)
assert(s.call('injury-surrender',1,{episodeId=episode.id,held=true}).ok);s.advance(1600)
assert(s.call('injury-surrender',1,{episodeId=episode.id}).ok)
assert(s.call('injury-interaction-result',2,{id=started.id,success=true,clearLos=true}).status=='resolved','Self resolution wins against an active medic')
r,e,s=fixture();I=s.I;episode=s.knock();s.connections[1].characters[1].creationPosition=nil
s.advance(120000);s.call('injury-surrender',1,{episodeId=episode.id,held=true});s.advance(1600)
assert(not s.call('injury-surrender',1,{episodeId=episode.id}).ok and I.snapshot(1).phase=='knocked','Missing valid origin never falls back to arbitrary coordinates')
local saved=clone(s.journal);local oldDeadline=episode.deadline
local rr,ee,ss=fixture(saved,1800000130);rr.advance(1)
assert(ss.I.snapshot(1).episodeId==episode.id and ss.I.snapshot(1).remainingMs==0 and ss.I.record(ss.I.actor(1)).episode.deadline==oldDeadline,'Restart restores the original episode and deadline')
local view=ss.I.snapshot(1);assert(view.cause.attacker.label=='Незнайомець'and not view.cause.attacker.firstName,'HUD never leaks hidden real identity')
assert(ee.Volia.Player.Actions.allows('operation:chat-send',{player=1}))
assert(ee.Volia.Player.Actions.allows('operation:user-setting-update',{player=1}))
assert(I.Health.raw(10,200)==110 and I.Health.raw(10,300)==120 and I.Health.percent(110,200)==10)
print('PASS: injury episodes, cancellation races, actor ownership, one RNG, cooldowns, aid/finish, recovery, privacy, restart and action policies')

do
 local r,e,s=fixture()
 local dispose=s.I.registerCause('survival','survival.hunger','Виснаження від голоду')
 assert(s.I.knockPlayer(1,'survival.hunger'))
 local state=s.I.snapshot(1)
 assert(state.cause.label=='Виснаження від голоду'and state.cause.healthDelta==nil)
 local deadline=s.I.record(s.I.actor(1)).episode.deadline
 assert(not s.I.knockPlayer(1,'survival.hunger'),'A condition must not restart an existing episode')
 dispose();dispose()
 assert(s.I.snapshot(1).cause.label=='Виснаження від голоду','The original reason survives provider disposal')
 assert(s.I.record(s.I.actor(1)).episode.deadline==deadline)
 assert(not s.I.knockPlayer(2,'survival.hunger'),'Unregistered conditions cannot initiate a knock')
 print('PASS: feature-owned non-damage causes share the episode lifecycle and preserve their original reason')
end

do
 local r,e,s=fixture()
 e.GetHashKey=function(name)return name=='WEAPON_UNARMED'and 1001 or name=='WEAPON_PISTOL'and 1002 or 0 end
 r.advance(1)
 r.emit('weaponDamageEvent',0,3,{hitGlobalId=101,weaponType=1001})
 s.health[101]=150;r.advance(350)
 local hit=s.I.snapshot(1).history[1]
 assert(hit.label=='Удар · Кулаки'and hit.attacker.publicId==3 and hit.weaponHash==1001)
 r.emit('weaponDamageEvent',0,3,{hitGlobalId=101,weaponType=1002})
 s.health[101]=130;r.advance(350)
 hit=s.I.snapshot(1).history[2]
 assert(hit.label=='Ушкодження зброєю · Пістолет'and hit.healthDelta==20)
 local driver=e.Volia.Player.Identity.capture(3)
 s.I.damageSource=function()return{category='vehicle',attacker=driver,sourceLabel='Автомобіль',attribution='recent-driver'}end
 s.health[101]=110
 s.call('injury-report',1,{characterId='char1',sampleId=1,health=110,beforeHealth=130,category='vehicle',sourceNetId=42,ground=true});r.advance(250)
 hit=s.I.snapshot(1).history[3]
 assert(hit.label=='ДТП · Автомобіль'and hit.attacker.publicId==3 and hit.attribution=='recent-driver')
 print('PASS: fists, specific weapon and recent vehicle driver are carried into observed damage history')
end

do
 local r,e,s=fixture();s.knock(1);s.knock(2)
 r.emit('txAdmin:events:playerHealed',0,{target=1})
 assert(s.I.snapshot(1).phase=='recovering'and s.I.snapshot(2).phase=='knocked')
 r.emit('txAdmin:events:playerHealed',0,{target=-1})
 assert(s.I.snapshot(2).phase=='recovering')
 print('PASS: current txAdmin heal event restores one or all knocked players')
end


do
 local r,e,s=fixture();local I=s.I;local episode=s.knock();local initialCause=episode.cause
 e.GetHashKey=function(name)return name=='WEAPON_PISTOL'and 1002 or 0 end
 r.advance(1)
 r.emit('weaponDamageEvent',0,3,{hitGlobalId=101,weaponType=1002})
 assert(not s.cancelled,'Physical damage against a knocked target is no longer cancelled')
 s.health[101]=170
 s.call('injury-report',1,{characterId='char1',sampleId=1,health=170,beforeHealth=200,weaponHash=1002,category='weapon',ground=true})
 r.advance(250)
 assert(I.snapshot(1).knockHealth==70 and #I.snapshot(1).history==2,'Server and owner observations of one hit are counted once')
 s.health[101]=200;r.advance(100)
 assert(I.snapshot(1).knockHealth==70,'Technical native health restoration does not heal the secondary pool')
 s.health[101]=120
 s.call('injury-report',1,{characterId='char1',sampleId=2,health=120,beforeHealth=200,weaponHash=1002,category='weapon',ground=true})
 r.advance(250)
 local state=I.snapshot(1)
 assert(state.phase=='recovering'and state.recovery.mode=='damage'and state.knockHealth==0)
 assert(episode.cause==initialCause and episode.closedSnapshot.episode.terminationCause.weaponHash==1002,'Original knock reason and finishing hit remain separate')
 assert(episode.closedSnapshot.episode.finisher.characterId=='char3')
 print('PASS: real hits consume secondary health once, technical repair cannot heal, and the finishing source is preserved')
end

do
 local r,e,s=fixture();local I=s.I
 e.GetHashKey=function(name)return name=='WEAPON_FALL'and 1003 or 0 end
 r.advance(1);s.health[101]=0;r.advance(100)
 assert(not I.isKnocked(1),'Unknown lethal sampling waits briefly for typed source information')
 s.health[101]=200
 s.call('injury-report',1,{characterId='char1',sampleId=1,health=0,beforeHealth=200,weaponHash=1003,category='fall',ground=true})
 r.advance(250)
 assert(I.snapshot(1).cause.category=='fall'and I.snapshot(1).cause.label=='Падіння'and #I.snapshot(1).history==1,'A delayed fall report enriches the same hit instead of freezing unknown or duplicating damage')
 print('PASS: fall attribution survives emergency repair and server/report arrival order')
end

do
 local r,e,s=fixture();local I=s.I;local episode=s.knock()
 s.advance(599000)
 assert(I.snapshot(1).phase=='knocked'and I.snapshot(1).maximumRemainingMs==1000)
 local helper=s.start();assert(helper.ok)
 s.advance(1100)
 assert(I.snapshot(1).phase=='recovering'and I.snapshot(1).recovery.mode=='timeout','Maximum knock duration is ten minutes, independent of voluntary surrender')
 assert(s.call('injury-interaction-result',2,{id=helper.id,success=true,clearLos=true}).status=='resolved'and s.rng==0,'Automatic resolution cancels pending aid without rolling its chance')
 local saved=clone(s.journal)
 local rr,ee,ss=fixture(saved,1800000700)
 assert(ss.I.snapshot(1).phase=='recovering','Restart cannot reopen an already resolved episode')
 local recovery=ss.I.snapshot(1).recovery
 local vectorTag={}
 ee.type=function(value)if type(value)=='table'and getmetatable(value)==vectorTag then return 'vector3'end;return type(value)end
 ss.coords[101]=setmetatable({x=recovery.position.x,y=recovery.position.y,z=recovery.position.z},vectorTag)
 ss.health[101]=110
 assert(ss.call('injury-recovery-ack',1,{id=recovery.id,version=recovery.version,success=true}).ok,'Restored recovery accepts native server coordinates')
 assert(not ss.I.isKnocked(1),'Recovery after restart releases the episode instead of leaving the character stuck')
 print('PASS: authoritative ten-minute maximum, medic race, restart and native-position recovery acknowledgement')
end


do
 local r,e,s=fixture();s.knock();assert(s.I.adminHeal(1));local recovery=s.I.snapshot(1).recovery
 local response
 r.call(e.Volia.UI.Requests.handlers['injury-recovery-ack'],1,{id=recovery.id,version=recovery.version,success=true},function(value)response=value end)
 assert(not response and s.I.isKnocked(1),'An early ACK waits for native health replication instead of caching a rejection')
 r.advance(500);s.health[101]=110;r.advance(101)
 assert(response and response.ok and not response.state.active and not s.I.isKnocked(1),'Delayed native replication completes the same recovery without a new spawn')
 print('PASS: recovery ACK waits for native replication and returns the committed snapshot')
end

do
 local r,e,s=fixture();s.knock();assert(s.I.adminHeal(1));local recovery=s.I.snapshot(1).recovery
 local response
 r.call(e.Volia.UI.Requests.handlers['injury-recovery-ack'],1,{id=recovery.id,version=recovery.version,success=true},function(value)response=value end)
 r.advance(3100)
 assert(response and not response.ok and response.retryable and response.observedHealth==200 and s.I.isKnocked(1),'Missing replication is bounded, retains the episode and permits ACK-only retry')
 s.health[101]=110
 assert(s.call('injury-recovery-ack',1,{id=recovery.id,version=recovery.version,success=true}).ok)
 print('PASS: replication timeout preserves state and the same recovery can be acknowledged later')
end

do
 local r,e,s=fixture();s.knock();assert(s.I.adminHeal(1));local recovery=s.I.snapshot(1).recovery
 local response
 r.call(e.Volia.UI.Requests.handlers['injury-recovery-ack'],1,{id=recovery.id,version=recovery.version,success=true},function(value)response=value end)
 s.connections[1]={userId='replacement',characters={{id='new',status=2}}};r.advance(101)
 assert(response and not response.ok,'Source/character replacement invalidates pending recovery confirmation')
 print('PASS: recovery replication wait cannot commit for a replacement character')
end


do
 local r,e,s=fixture()
 local healthy=s.call('injury-target',2,{target=1})
 assert(healthy and healthy.ok and not healthy.injury,'Healthy player target metadata always completes without an injury entry')
 s.knock()
 local knocked=s.call('injury-target',2,{target=1})
 assert(knocked and knocked.ok and knocked.injury.phase=='knocked')
 assert(s.I.adminHeal(1));s.health[101]=110
 local recovery=s.I.snapshot(1).recovery
 assert(s.call('injury-recovery-ack',1,{id=recovery.id,version=recovery.version,success=true}).ok)
 local late=s.call('injury-report',1,{characterId='char1',sampleId=100,beforeHealth=200,health=0,ground=true})
 r.advance(250)
 assert(late.ok and late.state and not late.state.active and not s.I.isKnocked(1),'Late lethal reports during recovery protection cannot reopen knock or leave emergency state pending')
 print('PASS: healthy target metadata completes and transition protection rejects late lethal reports')
end


do
 local r,e,s=fixture();s.knock();local I=s.I
 local original=I.snapshot(1).cause.category
 s.water=true
 s.call('injury-report',1,{characterId='char1',sampleId=1,beforeHealth=200,health=200,category='water',ground=false})
 r.advance(250);assert(I.snapshot(1).phase=='knocked'and I.snapshot(1).knockHealth==100,'Water alone never ends consciousness')
 s.call('injury-report',1,{characterId='char1',sampleId=2,beforeHealth=200,health=160,category='water',ground=false})
 r.advance(250);assert(I.snapshot(1).knockHealth==60 and I.snapshot(1).phase=='knocked')
 s.call('injury-report',1,{characterId='char1',sampleId=3,beforeHealth=200,health=100,category='water',ground=false})
 r.advance(250);local state=I.snapshot(1)
 assert(state.phase=='recovering'and state.recovery.mode=='damage'and state.cause.category==original,'Drowning exhausts consciousness and retains the original knock reason')
 print('PASS: water movement is allowed; actual drowning damage consumes consciousness and enters recovery')
end


do
 local r,e,s=fixture();local I=s.I;local episode=s.knock();I.applyKnockDamage(I.actor(1),{category='melee',healthDelta=40})
 local helper=s.start();assert(helper.ok)
 local before=I.snapshot(1).knockHealth
 assert(s.call('injury-resist',1,{episodeId=episode.id,count=6}).ok)
 assert(math.abs(I.snapshot(1).knockHealth-before-6*I.Config.resistGain)<0.001)
 local restored=I.snapshot(1).knockHealth
 s.call('injury-resist',1,{episodeId=episode.id,count=6})
 assert(I.snapshot(1).knockHealth==restored,'Central rate limit prevents unlimited consciousness gain')
 assert(I.interactionStatus('char1'),'Resistance does not cancel first aid')
 assert(episode.deadline==episode.startedAt+120000,'Resistance never extends episode deadlines')
 assert(s.health[101]==200,'Resistance never changes technical/native HP')
 I.applyKnockDamage(I.actor(1),{category='weapon',healthDelta=100,weaponHash=e.GetHashKey('WEAPON_PISTOL'),bone=31086,attacker=e.Volia.Player.Identity.capture(3)})
 assert(not I.interactionStatus('char1'),'A real injury cancels the pending aid operation')
 assert(not s.call('injury-resist',1,{episodeId=episode.id,count=1}).ok,'Resistance cannot undo an accepted loss of consciousness')
 local pendingNotice=I.snapshot(1).recoveryNotice
 assert(pendingNotice and pendingNotice.reason=='damage','The summary is available immediately when recovery starts')
 assert(s.call('injury-history',1,{id=pendingNotice.id,offset=0}).ok,'History is readable while physical recovery is pending')
 assert(not s.call('injury-recovery-dismiss',1,{id=pendingNotice.id}).ok,'Pending recovery cannot be dismissed before the server commits')
 local recovery=I.snapshot(1).recovery;s.health[101]=110;s.coords[101]={x=50,y=60,z=10}
 assert(s.call('injury-recovery-ack',1,{id=recovery.id,version=recovery.version,success=true}).ok)
 local notice=I.snapshot(1).recoveryNotice
 assert(notice and notice.reason=='damage'and notice.cause.bodyPart=='Голова'and notice.cause.attacker.publicId==3)
 assert(not I.snapshot(2).recoveryNotice,'The summary is private to its owner')
 assert(not s.call('injury-history',2,{id=notice.id,offset=0}).ok)
 local history=s.call('injury-history',1,{id=notice.id,offset=0})
 assert(history.ok and history.items[#history.items].terminal and history.items[#history.items].bone==31086)
 assert(not s.call('injury-recovery-dismiss',1,{id='stale'}).ok)
 local rr,ee,ss=fixture(clone(s.journal));assert(ss.I.snapshot(1).recoveryNotice.id==notice.id,'An unread summary survives restart')
 assert(ss.call('injury-recovery-dismiss',1,{id=notice.id}).ok and not ss.I.snapshot(1).recoveryNotice)
 print('PASS: rate-limited resistance, aid coexistence, terminal attribution, private history, durable summary and explicit dismissal')
end

do
 local r,e,s=fixture();local I=s.I;local episode=s.knock();local actor=I.actor(1)
 for index=1,90 do I.addDamage(actor,{category='fall',healthDelta=1},true)end
 local state=I.snapshot(1)
 assert(state.historyTotal>64 and #state.history==I.Config.displayLimit,'Broadcasts remain compact despite a long episode')
 local page=s.call('injury-history',1,{id=episode.id,before=state.historyTotal-#state.history})
 assert(page.ok and #page.items==64 and page.offset>0,'Active HUD reads a bounded older page')
 local first=s.call('injury-history',1,{id=episode.id,before=page.offset})
 assert(first.ok and first.offset==0 and #first.items==page.offset,'All earlier episode entries remain accessible')
 assert(not s.call('injury-history',2,{id=episode.id,before=90}).ok,'Another player cannot read the episode')
 assert(not s.call('injury-history',1,{id=episode.id,before=-1}).ok)
 assert(not s.call('injury-history',1,{id=episode.id,before='invalid'}).ok)
 I.persist()
 local _,_,restored=fixture(clone(s.journal))
 restored.advance(1)
 local resumed=restored.I.snapshot(1)
 assert(resumed.episodeId==episode.id and resumed.historyTotal==state.historyTotal,'Separate immutable damage events restore the full episode after restart')
 local resumedPage=restored.call('injury-history',1,{id=episode.id,before=page.offset})
 assert(resumedPage.ok and #resumedPage.items==#first.items and resumedPage.items[1].id==first.items[1].id,'Earlier injury pages remain readable after restart without a world archive')
 print('PASS: private paginated full episode history and compact live snapshots')
end

do
 local r,e,s=fixture();local I=s.I
 e.GetHashKey=function(name)return name=='WEAPON_FALL'and 1003 or 0 end
 r.advance(1)
 s.call('injury-report',1,{characterId='char1',sampleId=1,beforeHealth=200,health=200,weaponHash=1003,category='fall',ground=true})
 r.advance(40)
 s.call('injury-report',1,{characterId='char1',sampleId=2,beforeHealth=200,health=200,category='unknown',ground=true})
 s.health[101]=190;r.advance(300)
 local history=I.snapshot(1).history
 assert(#history==1 and history[1].category=='fall','A ground heartbeat between typed evidence and HP replication must not erase the damage source')
 r.advance(300);s.health[101]=180;r.advance(300)
 history=I.snapshot(1).history
 assert(#history==2 and history[2].category=='unknown','Old typed evidence cannot be reused for a new unrelated loss')
 print('PASS: separate heartbeat sequencing and current damage evidence; stale evidence cannot label later HP losses')
end

do
 local r,e,s=fixture();local I=s.I
 s.connections[1].characters[1].healthPercent=40
 r.advance(1)
 local actor=I.actor(1)
 assert(I.physicalHealth(actor)==40 and I.snapshot(1).healthPercent==40,'A healthy preview ped cannot replace the saved physical HP on join')
 s.health[101]=140;r.advance(350)
 assert(#I.snapshot(1).history==0 and I.snapshot(1).healthPercent==40,'Applying saved HP is restoration, not a new unknown injury')
 r.advance(2100);s.health[101]=130;r.advance(350)
 assert(I.snapshot(1).healthPercent==30 and #I.snapshot(1).history==1,'New real damage after restoration is tracked normally')
 e.GetPlayerPed=function(player)return player==1 and 201 or player+100 end;s.health[201]=200
 r.emit('volia:player:character:playing',0,1)
 assert(I.physicalHealth(I.actor(1))==30,'A new ped on reconnect cannot heal from the previous saved HP')
 print('PASS: no healing from healthy preview peds; HP restoration creates no damage and reconnect retains later losses')
end

do
 local r,e,s=fixture();local I=s.I;local encoded={};local serial=0
 e.json={encode=function(value)serial=serial+1;encoded[tostring(serial)]=clone(value);return tostring(serial)end,decode=function(value)return clone(encoded[value])end}
 local now=I.now();local character=s.connections[1].characters[1]
 character.healthPercent=1;character.stateObservedAt=now
 character.injuryState={version=5,sequence=1,episodeId='service-episode',phase=1,startedAt=now-30000,deadline=now+90000,
  historyFrom=now-30000,consciousness=37,initialDamageId='first',recoveryMode=0}
 r.advance(1)
 local state=I.snapshot(1)
 assert(state.active and state.episodeId=='service-episode'and state.knockHealth==37,'Service state restores knock without a local KVP injury journal')
 assert(state.remainingMs>=89900 and state.remainingMs<=90000 and I.record(I.actor(1)).episode.startedAt==now-30000 and I.record(I.actor(1)).episode.deadline==now+90000,'Restoration does not recreate or extend the episode')
 print('PASS: database-owned injury snapshots restore consciousness, cause and original deadlines without a legacy local journal')
end

do
 local r,e,s=fixture();local I=s.I;local now=I.now();local character=s.connections[1].characters[1]
 character.healthPercent=0;character.stateObservedAt=now-5000
 r.advance(1)
 assert(I.isKnocked(1)and I.snapshot(1).knockHealth==100,'Disconnecting before lethal attribution commits cannot turn persisted zero HP into a healthy spawn')
 assert(I.record(I.actor(1)).episode.startedAt==now-5000,'Deferred lethal restoration retains the observation time rather than granting a new deadline')
 print('PASS: reconnect after zero-HP observation enters knock without healing or resetting the observation time')
end


do
 local r,e,s=fixture();s.advance(1)
 s.health[101]=190;s.advance(100)
 assert(#s.I.record(s.I.actor(1)).history==0,'The short attribution window is still open')
 r.emit('playerDropped',1)
 local count=0
 for _,entry in pairs(s.journal.__damageEvents or{})do if entry.data.e[4]==1 then count=count+1;assert(entry.data.e[7]==10)end end
 assert(count==1,'Disconnect finalizes measured damage before its timer fires')
 s.advance(300)
 local after=0;for _,entry in pairs(s.journal.__damageEvents or{})do if entry.data.e[4]==1 then after=after+1 end end
 assert(after==1,'The obsolete timer cannot append the same measurement again')
 local rr,ee,ss=fixture();local episode=ss.knock();ss.advance(2500)
 ss.health[101]=190;ss.advance(100);rr.emit('playerDropped',1)
 assert(episode.knockHealth==90,'Disconnect does not avoid damage to the secondary consciousness pool')
 print('PASS: disconnect preserves pending physical and knock damage without duplicate timer commits')
end

do
 local r,e,s=fixture();s.advance(1)
 local weapon=e.GetHashKey('WEAPON_PISTOL')
 r.emit('weaponDamageEvent',0,2,{hitGlobalId=101,weaponType=weapon})
 r.emit('weaponDamageEvent',0,3,{hitGlobalId=101,weaponType=weapon})
 s.health[101]=180;s.advance(350)
 local record=s.I.record(s.I.actor(1));local item=record.history[#record.history]
 assert(item and item.healthDelta==20 and not item.attacker and item.confidence=='unknown','A shared measurement cannot attribute all HP loss to the last of several attackers')
 assert(item.contributors and #item.contributors==2,'Both captured source identities remain available to investigations')
 s.I.persist()
 local count=0
 for _,entry in pairs(s.journal.__damageEvents or{})do if entry.data.e[4]==1 then count=count+1;assert(#entry.data.e[31]==2)end end
 assert(count==1,'A shared measurement is one fact with source evidence, not duplicated damage')
 print('PASS: simultaneous attackers retain both sources without false exact attribution or duplicated HP loss')
end

do
 local r,e,s=fixture();local I=s.I;local episode=s.knock();episode.careRetryAt=I.now()+30000;I.persist(I.actor(1))
 local saved=clone(s.journal);assert(saved.char1.phase==1 and saved.char1.initialDamageId==episode.cause.id and not saved.char1.episode and not saved.char1.history)
 local rr,ee,ss=fixture(saved);rr.advance(1)
 local restored=ss.I.record(ss.I.actor(1)).episode
 assert(restored.careRetryAt==episode.careRetryAt and restored.cause.id==episode.cause.id,'Typed restore retains aid cooldown and resolves the original damage reference')
 assert(I.loseConsciousness(I.actor(1),'surrender'))
 local state=I.snapshot(1);local savedRecovery=clone(s.journal)
 assert(savedRecovery.char1.phase==2 and savedRecovery.char1.recoveryMode==2 and savedRecovery.char1.recoveryX==50)
 local ar,ae,as=fixture(savedRecovery);ar.advance(1)
 local resumed=as.I.snapshot(1)
 assert(resumed.phase=='recovering'and resumed.recovery.id==state.recovery.id and resumed.recovery.version==state.recovery.version and resumed.recovery.position.x==50,'Typed state resumes the same recovery operation and position')
 s.health[101]=110;s.coords[101]={x=50,y=60,z=10}
 assert(s.call('injury-recovery-ack',1,{id=state.recovery.id,version=state.recovery.version,success=true}).ok)
 local savedReport=clone(s.journal)
 assert(savedReport.char1.phase==3 and savedReport.char1.episodeId==episode.id and not savedReport.char1.recoveryNotice)
 local br,be,bs=fixture(savedReport);br.advance(1)
 local notice=bs.I.snapshot(1).recoveryNotice
 assert(notice and notice.id==state.recovery.id and notice.reason=='surrender'and notice.initialCause.id==episode.cause.id,'Typed report survives reconnect with its original cause and explicit dismissal')
 print('PASS: normalized state references, care retry, in-flight recovery and undismissed report survive restart without JSON history')
end


-- Delayed native recovery must not narrate a previous helper session/action.
for _,scenario in ipairs({'connection','newCare','newAction','distance','expiry'}) do
 local rr,ee,ss=fixture();local injuries=ss.I
 ss.knock();local care=ss.start();injuries.setFirstAidChanceProvider(function()return 100 end);ss.advance(3100)
 assert(ss.call('injury-interaction-result',2,{id=care.id,success=true,clearLos=true}).status=='committed')
 local recovery=injuries.snapshot(1).recovery
 if scenario=='connection' then ss.connections[2]=clone(ss.connections[2])
 elseif scenario=='newAction' then injuries.cancelCareReport(2)
 elseif scenario=='distance' then ss.coords[102]={x=30,y=0,z=10}
 elseif scenario=='expiry' then ss.advance(10001)
 elseif scenario=='newCare' then
  ss.knock(3);ss.surface()
  assert(ss.call('injury-interaction-start',2,{target=3,episodeId=injuries.snapshot(3).episodeId,action='firstAid',clearLos=true}).ok)
 end
 local before=#ss.chat;ss.health[101]=110
 assert(ss.call('injury-recovery-ack',1,{id=recovery.id,version=recovery.version,success=true}).ok)
 assert(#ss.chat==before,'Late first-aid narration is suppressed after '..scenario..' while recovery itself still completes')
end
print('PASS: delayed care completion cannot narrate into a new connection, care attempt, later action, distant scene or expired attempt')

do
 local r,e,s=fixture();local I=s.I
 r.emit('volia:player:character:playing',0,1)
 local record=I.forPlayer(1);assert(record)
 I.releaseRecord('char1')
 assert(I.forPlayer(1)==record,'A bound player keeps its record until its persistence session closes')
 assert(I.releaseRecord('char1',1)and I.forPlayer(1)==nil,'Closing persistence releases its own binding as well as the record')
 r.emit('volia:player:character:playing',0,1)
 assert(I.forPlayer(1)and I.forPlayer(1)~=record,'The next session restores from the saved character state')
end
print('PASS: persistence closure releases bound injury caches and permits a fresh session')

do
 local r,e,s=fixture();local I=s.I
 r.emit('volia:player:character:playing',0,1)
 local reads=s.historyReads
 local episode=s.knock()
 assert(s.historyReads==reads,'A hydrated recent cache starts a live episode without an extra service read')
 s.historyError=true
 I.applyKnockDamage(I.actor(1),{category='melee',healthDelta=100})
 local notice=I.snapshot(1).recoveryNotice
 local page=s.call('injury-history',1,{id=notice.id,offset=0})
 assert(page.ok and #page.items==2 and s.historyReads==reads,'Live recovery history is immediately readable even if the service becomes unavailable')
 local recovery=I.snapshot(1).recovery;s.health[101]=110;s.coords[101]={x=50,y=60,z=10}
 assert(s.call('injury-recovery-ack',1,{id=recovery.id,version=recovery.version,success=true}).ok)
 assert(s.call('injury-history',1,{id=notice.id,offset=0}).ok and s.historyReads==reads,
  'Acknowledgement retains the same loaded history instead of reloading it under the report ID')
 assert(#I.record(I.actor(1)).history==0,'Recovery clears the recent cache without erasing the report')
 assert(s.call('injury-recovery-dismiss',1,{id=notice.id}).ok)
 s.advance(3100);s.historyError=false
 local nextEpisode=s.knock()
 assert(#nextEpisode.damageHistory==1 and nextEpisode.damageHistory[1].id~=page.items[1].id,
  'The next episode does not contain injuries from a previous recovery')
end
print('PASS: immediate cached report, no duplicate recovery read and separate episode histories')

do
 local r,e,s=fixture();local I=s.I;local actor=I.actor(1)
 local hit=I.addDamage(actor,{category='fall',healthDelta=20,confidence='server-observed'})
 local episode=I.knock(actor,hit)
 I.applyKnockDamage(actor,{category='fire',healthDelta=5,confidence='server-observed'})
 I.persist()
 local saved=clone(s.journal);saved.__damageEvents={} -- ACK removed all delivered facts.
 local rr,ee,ss=fixture(saved)
 local restored=ss.I.record(ss.I.actor(1))
 local page=ss.call('injury-history',1,{id=episode.id,offset=0})
 assert(page.ok and #page.items==2 and page.items[1].category=='fall'and page.items[2].category=='fire',
  'Local evidence must restore all environmental hits after outbox ACK and resource restart')
 assert(restored.episode.cause.category=='fall'and restored.episode.knockHealth==95 and not ss.historyReads,
  'State references hydrate locally without an administrative archive request')
 assert(ss.I.recover(ss.I.actor(1),'administrative'))
 local recovery=ss.I.snapshot(1).recovery;ss.health[101]=110
 assert(ss.call('injury-recovery-ack',1,{id=recovery.id,version=recovery.version,success=true}).ok)
 saved=clone(ss.journal);saved.__damageEvents={}
 local rrr,eee,sss=fixture(saved)
 sss.I.History.ensure(sss.I.actor(1))
 assert(#sss.I.record(sss.I.actor(1)).history==0,'A recovered life must not restore old environmental history')
 print('PASS: full local history survives ACK/restart without archive reads; confirmed recovery starts an empty history')
end


do
 local r,e,s=fixture();s.advance(1);local I=s.I
 s.snapshotWrites={}
 I.addDamage(I.actor(1),{category='fall',healthDelta=5});I.persist()
 local writes=0;for key,count in pairs(s.snapshotWrites)do
  assert(key=='snapshot:injury-history.v1:char1','One changed character must not rewrite other histories');writes=writes+count
 end
 assert(writes==1)
 I.persist();assert(s.snapshotWrites['snapshot:injury-history.v1:char1']==1,'A clean checkpoint must not rewrite history')
 I.record(I.actor(1)).recoveredHealth=95;I.persist(I.actor(1))
 assert(s.snapshotWrites['snapshot:injury-history.v1:char1']==1,'A health-only state update must not rewrite unchanged evidence')
 I.History.ensure(I.actor(1));I.persist()
 assert(s.snapshotWrites['snapshot:injury-history.v1:char1']==1,'Reading a hydrated history must not rewrite it')
 I.addDamage(I.actor(2),{category='fire',healthDelta=2});I.persist()
 assert(s.snapshotWrites['snapshot:injury-history.v1:char1']==1 and s.snapshotWrites['snapshot:injury-history.v1:char2']==1)
 print('PASS: injury persistence writes only changed characters and skips clean checkpoints')
end

do
 local r,e,s=fixture();s.knock()
 for _,action in ipairs({'vehicle','vehicle:lockpick','vehicle:hotwire','vehicle:extract','vehicle:doors'})do
  assert(not e.Volia.Player.Actions.allows(action,{player=1}),'Knock blocks '..action..' through the core policy')
  assert(e.Volia.Player.Actions.allows(action,{player=2}),'Knock does not block a different healthy actor')
 end
end
print('PASS: core knock policy covers vehicle interactions')
