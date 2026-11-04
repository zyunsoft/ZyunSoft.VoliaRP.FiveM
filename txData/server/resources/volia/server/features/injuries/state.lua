local I=Volia.Player.Injuries
local C=I.Config
local History=I.History
local EventKind=Volia.Player.DamageHistoryCodes.kind
local State=Volia.Player.State
local records,bindings={},{}
local dirty={}
function I.markDirty(actor)assert(actor and actor.characterId,'Injury changes require an actor');dirty[actor.characterId]=true end
local serial,lastUnix,lastTick=0,os.time()*1000,GetGameTimer()
function I.now()
 local tick=GetGameTimer();lastUnix=math.max(os.time()*1000,lastUnix+Volia.Clock.elapsed(lastTick,tick));lastTick=tick
 return lastUnix
end
local function finite(n)return type(n)=='number' and n==n and math.abs(n)<math.huge end
function I.position(value)
 if type(value)~='table' then return end
 for _,key in ipairs({'x','y','z','heading'})do if not finite(value[key])then return end end
 if math.abs(value.x)>20000 or math.abs(value.y)>20000 or math.abs(value.z)>3000 then return end
 return {x=value.x,y=value.y,z=value.z,heading=value.heading%360}
end
function I.actor(player)
 local character,connection=Volia.Player.Context.getPlaying(player)
 local ped=GetPlayerPed(player)
 if not character or not ped or ped==0 or not DoesEntityExist(ped)then return end
 local persistence=Volia.Player.CharacterStatePersistence
 return {player=player,character=character,characterId=tostring(character.id),connection=connection,ped=ped,bucket=GetPlayerRoutingBucket(player),
  sessionId=persistence and persistence.sessionId(player)}
end
function I.current(actor)
 local value=I.actor(actor.player)
 return value and value.connection==actor.connection and value.characterId==actor.characterId and value.ped==actor.ped and value.bucket==actor.bucket
end
function I.record(actor)
 local value=records[actor.characterId]
 local stored=actor.character.injuryState
 if type(stored)=='table'and type(stored.version)=='number'and type(stored.sequence)=='number'
  and type(stored.phase)=='number'and stored.phase%1==0 and stored.phase>=0 and stored.phase<=3
  and (not value or(value.syncObservedAt and (actor.character.stateObservedAt or 0)>value.syncObservedAt))then
  value=History.restore(stored,tonumber(actor.character.healthPercent)or 100);value.syncObservedAt=actor.character.stateObservedAt;History.load(actor.characterId,value);records[actor.characterId]=value
 end
 if not value then value={history={},sequence=0,version=0,recoveredHealth=tonumber(actor.character.healthPercent)or 100};records[actor.characterId]=value end
 return value
end
function I.forPlayer(player)
 local id=State.getSelectedCharacterId(player)
 return id and records[tostring(id)] or nil
end
function I.isKnocked(player)
 local record=I.forPlayer(player)
 return record and record.episode~=nil or false
end
function I.forEachRecord(callback)for id,record in pairs(records)do callback(id,record)end end
function I.releaseRecord(id,player)
 if player and bindings[player]and bindings[player].characterId==id then bindings[player]=nil end
 for _,binding in pairs(bindings)do if binding.characterId==id then return end end
 if dirty[id]and records[id]then History.save(id,records[id]);dirty[id]=nil end
 records[id]=nil
 return true
end
function I.persist(actor)
 if actor then I.markDirty(actor)end
 if not next(dirty)then return end
 local changed=dirty
 for id in pairs(changed)do
  local record=records[id]
  if record then History.save(id,record)end
 end
 dirty={}
 TriggerEvent('volia:injuries:changed',changed)
end
local pointProvider=function()return {}end
function I.setRespawnProvider(provider)assert(type(provider)=='function');pointProvider=provider end
function I.respawnPoint(actor)
 local ok,points=pcall(pointProvider,actor.character)
 if not ok or type(points)~='table' then return nil end
 local origin=GetEntityCoords(actor.ped);local best,distance
 for _,candidate in ipairs(points)do
  local point=I.position(candidate)
  if point and (candidate.bucket==nil or candidate.bucket==actor.bucket)then
   local d=(point.x-origin.x)^2+(point.y-origin.y)^2+(point.z-origin.z)^2
   if not distance or d<distance then best,distance=point,d end
  end
 end
 return best or I.position(actor.character.creationPosition)
end
local function visibleDamage(item,viewer)
 return {id=item.id,order=item.order,at=item.at,category=item.category,bone=item.bone,bodyPart=I.bodyPart(item.bone),label=I.damageLabel(item),weaponHash=item.weaponHash,sourceLabel=item.sourceLabel,attribution=item.attribution,
  healthDelta=item.healthDelta,armourDelta=item.armourDelta,confidence=item.confidence,
  attacker=Volia.Player.Identity.visible(item.attacker,viewer)}
end
local function recoveryNotice(record)
 if record.recoveryNotice then return record.recoveryNotice end
 local e=record.episode
 if not e or e.phase~='recovering'or not e.recovery or e.recovery.mode=='firstAid'or e.recovery.mode=='administrative'then return end
 local history=e.damageHistory or e.closedSnapshot and e.closedSnapshot.history or record.history
 return {id=e.recovery.id,episodeId=e.id,startedAt=e.startedAt,deadline=e.deadline,knockHealth=e.knockHealth,careRetryAt=e.careRetryAt,recovery=e.recovery,reason=e.recovery.mode,initialCause=e.cause,
  cause=e.terminationCause or e.completion and e.completion.cause or history[#history]or e.cause,
  history=history,historyFrom=e.historyFrom,completedAt=e.completedAt,terminalId=e.terminationCause and e.terminationCause.id}
end
function I.snapshot(player)
 local actor=I.actor(player)
 if not actor then return {active=false} end
 local record=I.record(actor);local e=record.episode
 local result={active=e~=nil,characterId=actor.characterId,version=record.version,history={},healthPercent=record.recoveredHealth}
 for index=math.max(1,#record.history-C.displayLimit+1),#record.history do result.history[#result.history+1]=visibleDamage(record.history[index],actor.characterId)end
 local notice=recoveryNotice(record)
 if notice then
  result.recoveryNotice={id=notice.id,reason=notice.reason,total=#(notice.history or{}),cause=visibleDamage(notice.cause,actor.characterId),initialCause=visibleDamage(notice.initialCause,actor.characterId)}
 end
 if e then
  result.knockHealth=e.knockHealth or C.knockHealth;result.knockMaximum=C.knockHealth;result.maximumRemainingMs=math.max(0,e.startedAt+C.maximumKnockSeconds*1000-I.now())
  result.historyTotal=#(e.damageHistory or record.history);result.episodeId=e.id;result.phase=e.phase;result.remainingMs=math.max(0,e.deadline-I.now());result.durationMs=C.knockSeconds*1000
  result.cause=visibleDamage(e.cause,actor.characterId);result.recovery=e.recovery
  result.interaction=I.interactionStatus and I.interactionStatus(actor.characterId)or nil
 end
 return result
end
function I.publish(player)
 local actor=I.actor(player)
 if actor then
  local record=I.record(actor);local e=record.episode
  GlobalState['volia:injury:'..player]=e and {episodeId=e.id,characterId=actor.characterId,phase=e.phase,version=record.version}or nil
 end
 TriggerClientEvent('volia:injuries:state',player,I.snapshot(player))
end
function I.addDamage(actor,observation,duringKnock)
 local record=I.record(actor)
 if record.episode and (not duringKnock or record.episode.phase~='knocked')then return end
 record.sequence=record.sequence+1
 local item={id=History.newId(),order=record.sequence,at=observation.at or I.now(),category=I.Causes[observation.category] and observation.category or 'unknown',
 causeLabel=I.Causes[observation.category]or I.Causes.unknown,
 healthDelta=observation.healthDelta,armourDelta=observation.armourDelta,confidence=observation.confidence or 'server',attacker=observation.attacker,
 weaponHash=observation.weaponHash,bone=observation.bone,sourceLabel=observation.sourceLabel,attribution=observation.attribution,
 contributors=observation.contributors,vehicleModel=observation.vehicleModel,vehicleNetworkId=observation.vehicleNetworkId,position=observation.position}
 record.lastDamage=item
 History.append(actor,item,EventKind.damage,record.episode)
 I.markDirty(actor)
 record.history[#record.history+1]=item
 if duringKnock then
  local episode=record.episode
  if not episode.damageHistory then
   episode.damageHistory={};for _,previous in ipairs(record.history)do episode.damageHistory[#episode.damageHistory+1]=previous end
  else episode.damageHistory[#episode.damageHistory+1]=item end
  while #episode.damageHistory>C.episodeHistoryLimit do table.remove(episode.damageHistory,1)end
 end
 while #record.history>C.historyLimit do table.remove(record.history,1)end
 return item
end
local function chat(player,kind,text,result,id,feedback)
 local ok,value=pcall(Volia.Player.Chat.publishAction,player,kind,text,result,{source='injuries',id=id,feedback=feedback})
 if not ok or not value then Volia.Logger.warn('Не вдалося опублікувати відігровку тяжкого ушкодження.')end
end
I.chat=chat
function I.knock(actor,cause,observedAt)
 local record=I.record(actor)
 if record.episode then return record.episode end
 serial=serial+1;local now=I.now();local started=finite(observedAt)and observedAt>0 and math.min(observedAt,now)or now
 cause=cause or I.addDamage(actor,{category='unknown',confidence='unknown'})
 record.version=record.version+1;record.recoveredHealth=nil;record.recoveryNotice=nil
 record.episode={id=('knock:%x:%d'):format(started,serial),startedAt=started,deadline=started+C.knockSeconds*1000,cause=cause,phase='knocked',knockHealth=C.knockHealth,historyFrom=math.min(started,record.history[1]and record.history[1].at or started)}
 History.transition(actor,EventKind.knock,record.episode,cause)
 local history={};for _,item in ipairs(record.history)do history[#history+1]=item end
 if #history==0 or history[#history].id~=cause.id then history[#history+1]=cause end
 record.episode.damageHistory=history
 History.episodeStarted(actor)
 I.persist(actor);I.publish(actor.player)
 TriggerEvent('volia:injuries:knocked',actor.player,record.episode.id)
 chat(actor.player,'me',tonumber(actor.character.gender)==2 and 'втратила сили від отриманих ушкоджень.' or 'втратив сили від отриманих ушкоджень.',nil,record.episode.id)
 return record.episode
end
function I.recover(actor,mode,completion)
 local record=I.record(actor);local e=record.episode
 if not e or e.phase~='knocked' then return false,'Епізод поранення змінився.' end
 local point
 if mode~='firstAid' and mode~='administrative' then
  point=I.respawnPoint(actor)
  if not point then return false,'Не налаштовано допустиму точку відродження. Стан поранення збережено.'end
 end
 record.version=record.version+1;e.phase='recovering';e.completedAt=I.now()
 History.transition(actor,(mode=='firstAid'or mode=='administrative')and EventKind.recovery or EventKind.consciousness,e,completion and completion.cause or e.terminationCause or e.cause,mode)
 e.recovery={id=e.id..':recover',mode=mode,position=point,healthPercent=10,version=record.version}
 e.completion=completion
 if mode~='firstAid' and mode~='administrative' then
  e.closedSnapshot={episode=e,history=e.damageHistory or record.history,characterId=actor.characterId,completedAt=I.now(),reason=mode}
  -- Avoid a circular journal: export a separate episode value.
  e.closedSnapshot.episode={id=e.id,startedAt=e.startedAt,deadline=e.deadline,cause=e.cause,reason=mode,finisher=completion and completion.actorIdentity,terminationCause=completion and completion.cause}
  record.history={}
  TriggerEvent('volia:injuries:episode-completed',e.closedSnapshot)
 end
 if I.cancelTarget then I.cancelTarget(actor.characterId,'resolved',completion and completion.id)end
 I.persist(actor);I.publish(actor.player)
 return true
end
function I.loseConsciousness(actor,mode,completion)
 local e=I.record(actor).episode
 if not e or e.phase~='knocked'then return false,'Епізод поранення змінився.'end
 local ok,failure=I.recover(actor,mode,completion)
 if ok then chat(actor.player,'me',tonumber(actor.character.gender)==2 and 'втратила свідомість.'or'втратив свідомість.',nil,e.id..':lose')end
 return ok,failure
end
function I.applyKnockDamage(actor,damage)
 local record=I.record(actor);local e=record.episode
 if not e or e.phase~='knocked'or(e.knockHealth or C.knockHealth)<=0 then return end
 local item=I.addDamage(actor,damage,true)
 if I.cancelTarget then I.cancelTarget(actor.characterId,'damage')end
 e.knockHealth=math.max(0,(e.knockHealth or C.knockHealth)-math.max(0,damage.healthDelta or 0))
 record.version=record.version+1
 if e.knockHealth<=0 then
  e.terminationCause=item
  local ok=I.loseConsciousness(actor,'damage',{action='damage',actorIdentity=item.attacker,cause=item})
  if ok then return end
 end
 I.persist(actor);I.publish(actor.player)
end
function I.adminHeal(player)
 local actor=I.actor(player)
 if not actor then return false end
 return I.recover(actor,'administrative')
end
Volia.UI.Requests.register('injury-state',function(player,_,done)done({ok=true,state=I.snapshot(player)})end)
Volia.UI.Requests.register('injury-recovery-ack',function(player,data,done)
 local actor=I.actor(player);local record=actor and I.record(actor);local e=record and record.episode
 if not e or e.phase~='recovering' or data.id~=e.recovery.id or data.version~=e.recovery.version then return done({ok=false,error='Відновлення застаріло.'})end
 if not data.success then return done({ok=false,error='Не вдалося безпечно відновити персонажа. Спробуйте ще раз.'})end
 local started=GetGameTimer()
 local function confirm()
  -- Native health/position replication may arrive after this reliable event.
  -- Recheck the same actor and episode on every attempt; commit itself never yields.
  if not I.current(actor)or record.episode~=e or e.phase~='recovering'or e.recovery.id~=data.id or e.recovery.version~=data.version then
   return done({ok=false,error='Відновлення застаріло.'})
  end
  local health=GetEntityHealth(actor.ped);local maximum=GetEntityMaxHealth(actor.ped)
  local expected=I.Health.raw(e.recovery.healthPercent,maximum)
  local healthReady=maximum>100 and health>100 and math.abs(health-expected)<=5
  local positionReady=not e.recovery.position or Volia.Player.SpawnPosition.validate(e.recovery.position,GetEntityCoords(actor.ped))
  if not healthReady or not positionReady then
   if Volia.Clock.elapsed(started)<3000 then SetTimeout(100,confirm);return end
   return done({ok=false,retryable=true,code='recovery_replication_pending',
    observedHealth=health,observedMaximum=maximum,expectedHealth=expected,retryPlacement=not positionReady,
    error=not healthReady and 'Здоров’я персонажа ще не підтверджене.'or'Позицію відродження ще не підтверджено.'})
  end
  local completion=e.completion
  if e.recovery.mode~='firstAid'and e.recovery.mode~='administrative'then
   record.recoveryNotice=recoveryNotice(record)
  end
  record.episode=nil;record.recoveredHealth=10;record.version=record.version+1;record.protectedUntil=I.now()+C.transitionProtectionMs
  record.history={};record.historyFrom=(e.completedAt or I.now())+1
  if I.resetDamageSample then I.resetDamageSample(actor)end
  I.persist(actor);I.publish(player)
  TriggerEvent('volia:injuries:recovered',player)
  if completion and completion.action=='firstAid' and I.reportCareCompletion then I.reportCareCompletion(completion) end
  done({ok=true,state=I.snapshot(player)})
 end
 confirm()
end)
Volia.UI.Requests.register('injury-recovery-dismiss',function(player,data,done)
 local actor=I.actor(player);local record=actor and I.record(actor)
 if not record or not record.recoveryNotice or data.id~=record.recoveryNotice.id then return done({ok=false,error='Підсумок відновлення вже змінився.'})end
 record.recoveryNotice=nil;record.version=record.version+1;I.persist(actor);I.publish(player)
 done({ok=true,state=I.snapshot(player)})
end)
Volia.UI.Requests.register('injury-history',function(player,data,done)
 local actor=I.actor(player);local record=actor and I.record(actor)
 if not actor then return done({ok=false,error='Історія ушкоджень недоступна.'})end
 History.ensure(actor,function(ok)
 if not ok then return done({ok=false,error='Не вдалося отримати історію ушкоджень. Повторіть пізніше.'})end
 local notice=record and recoveryNotice(record)
 local source=record and(notice and notice.id==data.id and notice or record.episode and record.episode.id==data.id and record.episode)
 local history=source and(source.damageHistory or source.history)or{}
 local before=data.before~=nil and tonumber(data.before)or nil
 local offset=tonumber(data.offset)or 0
 if not source or offset%1~=0 or offset<0 or data.before~=nil and(not before or before%1~=0 or before<0)then return done({ok=false,error='Історія ушкоджень недоступна.'})end
 local ending=before and math.min(before,#history)or math.min(offset+64,#history)
 local start=before and math.max(0,ending-64)or math.min(offset,#history)
 local page={}
 for index=start+1,ending do
  local item=visibleDamage(history[index],actor.characterId);item.terminal=item.id==source.terminalId;page[#page+1]=item
 end
 done({ok=true,id=source.id,items=page,total=#history,offset=start,nextOffset=ending})
 end)
end)

function I.isAttackBlocked(player)
 local record=I.forPlayer(player)
 return I.isKnocked(player)or record and record.recoveryNotice~=nil or record and record.protectedUntil and I.now()<record.protectedUntil or false
end
Volia.Player.Actions.register('injuries',function(action,context)
 local player=context.player
 if player and action=='combat'and I.isAttackBlocked(player)then return false end
 if player and not I.isKnocked(player)then
  local record=I.forPlayer(player)
  if record and record.recoveryNotice then return I.allowedWithRecoveryNotice(action)end
 end
 if not player or not I.isKnocked(player) then return true end
 local screen=Volia.UI.Screens.get(player)
 if not screen or screen.id~='game' then return true end
 return I.allowedWhileKnocked(action)
end)
-- Spawn/preview creates a healthy native ped. Until its saved HP has been
-- observed, that temporary 200 HP must never overwrite persisted character HP.
function I.isHealthRestoring(actor)
 local binding=bindings[actor.player]
 if not binding or binding.characterId~=actor.characterId or binding.ped~=actor.ped or not binding.restoreHealth then return false end
 local expected=I.Health.raw(binding.restoreHealth,GetEntityMaxHealth(actor.ped))
 if GetEntityHealth(actor.ped)<=expected then
  binding.restoreHealth=nil
  if I.resetDamageSample then I.resetDamageSample(actor)end
 else return true end
 return false
end
function I.physicalHealth(actor)
 if I.isHealthRestoring(actor)then return I.record(actor).recoveredHealth or 100 end
 return I.Health.percent(GetEntityHealth(actor.ped),GetEntityMaxHealth(actor.ped))
end
local function bind(player)
 local actor=I.actor(player)
 if not actor then return end
 local record=I.record(actor)
 local previous=bindings[player]
 if not previous or previous.characterId~=actor.characterId or previous.ped~=actor.ped then
  -- Disconnect can precede the short damage-attribution window. A durable 0 HP
  -- snapshot must enter knock on return, never resurrect as a healthy preview.
  if not record.episode and record.recoveredHealth and record.recoveredHealth<=0 then
   local observed=actor.character.stateObservedAt;local cause=record.lastDamage or record.history[#record.history]
   if not cause or not finite(cause.at)or not finite(observed)or math.abs(cause.at-observed)>C.damageAttributionWindowMs then cause=nil end
   I.knock(actor,cause,observed)
  end
  if previous and I.cancelActor then I.cancelActor(player,'context')end
  bindings[player]=actor
  History.ensure(actor)
  if not record.episode and record.recoveredHealth and record.recoveredHealth<100 then actor.restoreHealth=record.recoveredHealth end
  I.publish(player)
 end
 return actor,record
end
Volia.UI.Screens.onChange(function(player)
 if not I.actor(player)then
  if I.cancelActor then I.cancelActor(player,'context')end
  bindings[player]=nil;GlobalState['volia:injury:'..player]=nil
 else bind(player)end
end)
AddEventHandler('volia:player:character:playing',bind)
AddEventHandler('playerDropped',function()
 if I.cancelActor then I.cancelActor(source,'disconnect')end
 bindings[source]=nil;GlobalState['volia:injury:'..source]=nil;I.persist()
end)
AddEventHandler('onResourceStop',function(resource)if resource==GetCurrentResourceName()then I.persist()end end)
CreateThread(function()
 while true do
  for _,source in ipairs(GetPlayers())do
   local player=tonumber(source);local actor,record=bind(player)
   if actor and record.episode then
    local episode=record.episode
    if episode.phase=='knocked'and (I.now()>=episode.startedAt+C.maximumKnockSeconds*1000 or(episode.knockHealth or C.knockHealth)<=0)
     and (not episode.retryRecoveryAt or I.now()>=episode.retryRecoveryAt)then
     episode.retryRecoveryAt=I.now()+5000
     I.loseConsciousness(actor,episode.terminationCause and 'damage'or'timeout',episode.terminationCause and {action='damage',actorIdentity=episode.terminationCause.attacker,cause=episode.terminationCause}or nil)
    end
    I.publish(player)
   end
  end
  if next(dirty)then I.persist()end
  Wait(1000)
 end
end)

--- Trusted feature API: reasons such as hunger do not invent weapon damage or a health delta.
---@param player number
---@param causeId string Registered shared/server cause ID.
function I.knockPlayer(player,causeId)
 local actor=I.actor(player)
 if not actor or not I.Causes[causeId]then return false end
 if I.isKnocked(player)then return false end
 return I.knock(actor,I.addDamage(actor,{category=causeId,confidence='server-condition'}))
end
