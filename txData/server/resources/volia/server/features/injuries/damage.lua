local I=Volia.Player.Injuries
local C=I.Config
local samples,intents,reports,windows,damageReports={},{},{},{},{}
I.contexts={}
local function snapshot(actor)
 return {ped=actor.ped,characterId=actor.characterId,health=GetEntityHealth(actor.ped),armour=GetPedArmour(actor.ped),at=GetGameTimer()}
end
function I.resetDamageSample(actor)
 samples[actor.player]=snapshot(actor)
 samples[actor.player].ignoreUntil=I.now()+C.transitionProtectionMs
end
local function fresh(actor,value)
 return value and value.characterId==actor.characterId and value.ped==actor.ped and Volia.Clock.elapsed(value.at)<2000
end
local function sameHash(a,b)return type(a)=='number'and type(b)=='number'and a%4294967296==b%4294967296 end
local function evidence(actor,report)
 local intent=intents[actor.player]
 if not fresh(actor,intent)then intent=nil end
 if not fresh(actor,report)or Volia.Clock.elapsed(report.at)>C.damageAttributionWindowMs then report=nil end
 local source=report and report.source or{}
 local nativeWeapon
 if GetEntityHealth(actor.ped)<=100 and type(GetPedSourceOfDeath)=='function'then
  local entity=GetPedSourceOfDeath(actor.ped)
  if entity and entity~=0 and DoesEntityExist(entity)and I.damageSource then
   source=I.damageSource(actor,NetworkGetNetworkIdFromEntity(entity))or source
  end
  if type(GetPedCauseOfDeath)=='function'then local hash=GetPedCauseOfDeath(actor.ped);if hash~=0 then nativeWeapon=hash end end
 end
 local hash=report and report.weaponHash or nativeWeapon or intent and intent.weapon
 if hash==0 then hash=nil end
 local category=I.cause(hash)
 if report and report.category~='unknown'and not report.weaponHash and not nativeWeapon then
  category=report.category
  if intent and I.cause(intent.weapon)~=category then intent=nil;hash=nil end
 end
 if category=='unknown'then category=source.category or report and report.category or'unknown'end
 local matchingIntent=intent and (not hash or sameHash(hash,intent.weapon))
 return {category=category,weaponHash=hash,bone=report and report.bone,sourceLabel=source.sourceLabel,vehicleModel=source.vehicleModel,vehicleNetworkId=source.vehicleNetworkId,
  attacker=matchingIntent and intent.attacker or source.attacker,
  attribution=matchingIntent and 'weapon-request'or source.attribution}
end
local function episodeId(actor)
 local e=I.record(actor).episode
 return e and e.id
end
local function rememberContributor(window,cause)
 local actor=cause and cause.attacker
 if not actor then return end
 local key=actor.characterId..':'..tostring(cause.weaponHash)
 if window.sources[key]then return end
 local p=actor.position
 window.sources[key]={characterId=actor.characterId,playerId=actor.publicId,sessionId=actor.sessionId,
  weaponHash=cause.weaponHash and cause.weaponHash%4294967296~=0 and cause.weaponHash%4294967296 or nil,
  at=I.now(),x=p and p.x,y=p and p.y,z=p and p.z}
end
local function finishWindow(window,detached)
 if window.finished then return end
 window.finished=true
 local actor=window.actor
 if windows[actor.player]~=window then return end
   windows[actor.player]=nil
 if (not detached and not I.current(actor))or window.episodeId~=episodeId(actor)then return end
 local damage={};for key,value in pairs(window.cause or{category='unknown'})do damage[key]=value end
   damage.position=window.position;damage.at=window.at
   damage.healthDelta=math.max(window.serverHealth,window.ownerHealth)
   damage.armourDelta=math.max(window.serverArmour,window.ownerArmour)
   damage.confidence=window.serverHealth>=window.ownerHealth and window.serverArmour>=window.ownerArmour and 'server-observed'or'owner-observed'
 local contributors={};for _,item in pairs(window.sources)do contributors[#contributors+1]=item end
 if #contributors>1 then
  table.sort(contributors,function(a,b)return a.characterId==b.characterId and tostring(a.weaponHash)<tostring(b.weaponHash)or a.characterId<b.characterId end)
  damage.contributors=contributors
  for _,item in ipairs(contributors)do
   if damage.attacker and item.characterId~=damage.attacker.characterId then damage.attacker=nil;damage.attribution='unknown';damage.confidence='unknown' end
   if damage.weaponHash and item.weaponHash~=damage.weaponHash%4294967296 then damage.weaponHash=nil end
  end
 end
 if detached then
  local item=I.addDamage(actor,damage,window.episodeId~=nil)
  local record=I.record(actor)
  if item and record.episode and record.episode.phase=='knocked'then
   local episode=record.episode
   episode.knockHealth=math.max(0,(episode.knockHealth or C.knockHealth)-damage.healthDelta)
   if episode.knockHealth<=0 then episode.terminationCause=item end
   record.version=record.version+1
  elseif window.lethal then record.recoveredHealth=0 end
  I.persist(actor);return
 end
   if window.episodeId then
    if damage.healthDelta>0 or damage.armourDelta>0 then I.applyKnockDamage(actor,damage)end
   else
    local item=I.addDamage(actor,damage)
    if window.lethal then I.knock(actor,item)end
   end
end
-- Server sampling and the owner's post-hit report observe the same damage.
-- Coalesce them in one short window; taking the larger measured total avoids
-- counting the same hit twice when replication arrives before/after the report.
local function observeDamage(actor,healthDelta,armourDelta,lethal,stream,cause)
 local episode=I.record(actor).episode
 if episode and episode.phase~='knocked'then return end
 local window=windows[actor.player]
 if healthDelta<=0 and armourDelta<=0 and not lethal then
  if stream=='owner'and window and I.current(window.actor)and window.episodeId==episodeId(actor)and cause and cause.category~='unknown'then window.cause=cause;rememberContributor(window,cause)end
  return
 end
 if not window or not I.current(window.actor)or window.episodeId~=episodeId(actor)then
  local p=GetEntityCoords(actor.ped)
  window={actor=actor,position={x=p.x,y=p.y,z=p.z},at=I.now(),sources={},episodeId=episodeId(actor),serverHealth=0,serverArmour=0,ownerHealth=0,ownerArmour=0}
  windows[actor.player]=window
  SetTimeout(C.damageAttributionWindowMs,function()finishWindow(window)end)
 end
 window[stream..'Health']=window[stream..'Health']+healthDelta
 window[stream..'Armour']=window[stream..'Armour']+armourDelta
 rememberContributor(window,cause)
 local intent=intents[actor.player]
 if fresh(actor,intent)then
  for _,source in pairs(intent.sources or{})do
   if Volia.Clock.elapsed(source.at)<=C.damageAttributionWindowMs then rememberContributor(window,source)end
  end
 end
 window.lethal=window.lethal or lethal
 if cause and (cause.category~='unknown'or not window.cause)then window.cause=cause end
end
local function observe(actor)
 if I.isHealthRestoring and I.isHealthRestoring(actor)then return end
 local before=samples[actor.player];local after=snapshot(actor);samples[actor.player]=after
 local record=I.record(actor)
 if record.episode and record.episode.phase~='knocked'then return end
 if before and before.characterId==actor.characterId and before.ped==actor.ped then
  if before.ignoreUntil and I.now()<before.ignoreUntil then after.ignoreUntil=before.ignoreUntil;return end
  local healthDelta=math.max(0,math.max(0,before.health-100)-math.max(0,after.health-100))
  local armourDelta=math.max(0,before.armour-after.armour)
  observeDamage(actor,healthDelta,armourDelta,after.health<=100,'server',evidence(actor,damageReports[actor.player]))
  if not record.episode and record.recoveredHealth and after.health>100 and after.health~=before.health then
   record.recoveredHealth=I.Health.percent(after.health,GetEntityMaxHealth(actor.ped));I.persist(actor)
  end
 elseif after.health<=100 then
  observeDamage(actor,0,0,true,'server',evidence(actor,damageReports[actor.player]))
 end
end
local function value(n)return type(n)=='number'and n==n and n>=0 and n<=1000 end
Volia.UI.Requests.register('injury-report',function(player,data,done)
 local actor=I.actor(player)
 if not actor or data.characterId~=actor.characterId or type(data.sampleId)~='number'or data.sampleId%1~=0
  or not value(data.health)or not value(data.beforeHealth)then return done({ok=false,error='Некоректне спостереження ушкодження.'})end
 local previous=reports[player]
 if previous and previous.characterId==actor.characterId and previous.ped==actor.ped and data.sampleId<=previous.sampleId then return done({ok=true,state=I.snapshot(player)})end
 I.contexts[player]={ped=actor.ped,ground=data.ground==true,protected=data.protected==true,at=GetGameTimer()}
 local report={sampleId=data.sampleId,characterId=actor.characterId,ped=actor.ped,at=GetGameTimer(),category=I.Causes[data.category]and data.category or'unknown',
  source=I.damageSource and I.damageSource(actor,data.sourceNetId),
  bone=type(data.bone)=='number'and data.bone%1==0 and data.bone>=0 and data.bone<=65535 and data.bone or nil,
  weaponHash=type(data.weaponHash)=='number'and data.weaponHash%1==0 and data.weaponHash~=0 and data.weaponHash or nil}
 reports[player]=report
 local healthDelta=math.max(0,math.max(0,data.beforeHealth-100)-math.max(0,data.health-100))
 local armourDelta=value(data.beforeArmour)and value(data.armour)and math.max(0,data.beforeArmour-data.armour)or 0
 -- A periodic ground/UI update is not damage evidence. Keep the recent typed
 -- observation separate from request sequencing so a heartbeat cannot erase it.
 if healthDelta>0 or armourDelta>0 or report.weaponHash or report.category~='unknown'then damageReports[player]=report end
 observe(actor)
 local sample=samples[player]
 local transition=sample and sample.ignoreUntil and I.now()<sample.ignoreUntil
 if not transition and data.protected~=true then
  observeDamage(actor,healthDelta,armourDelta,data.health<=100,'owner',evidence(actor,report))
 end
 if (data.health<=100 and not transition and data.protected~=true)or I.isKnocked(player)then
  -- Do not clear the emergency client protection while the initial observation
  -- window is still waiting for the typed native damage event.
  return done({ok=true,pendingInjury=true})
 end
 done({ok=true,state=I.snapshot(player)})
end)
AddEventHandler('weaponDamageEvent',function(sender,data)
 if type(data)~='table'then return end
 local attacker=I.actor(tonumber(sender))
 if attacker and I.isAttackBlocked(attacker.player)then CancelEvent();return end
 local ids={data.hitGlobalId}
 for _,id in ipairs(type(data.hitGlobalIds)=='table'and data.hitGlobalIds or{})do ids[#ids+1]=id end
 local seen={}
 for _,netId in ipairs(ids)do
  if type(netId)=='number'and not seen[netId]then
   seen[netId]=true;local entity=NetworkGetEntityFromNetworkId(netId)
   for _,source in ipairs(GetPlayers())do
    local actor=I.actor(tonumber(source))
    if actor and actor.ped==entity then
     local e=I.record(actor).episode
     if e and e.phase~='knocked'then CancelEvent();return end
     local zones=Volia.World.Zones
     if zones.policy(zones.get(actor.player)).ghost or(attacker and not zones.policy(zones.get(attacker.player)).canAttack)then return end
     local previous=intents[actor.player]
     local sources=fresh(actor,previous)and previous.sources or{}
     for key,entry in pairs(sources)do if Volia.Clock.elapsed(entry.at)>C.damageAttributionWindowMs then sources[key]=nil end end
     local identity=attacker and I.History.captureAttacker(attacker.player,attacker.character)
     if identity then sources[identity.characterId..':'..tostring(data.weaponType)]={at=GetGameTimer(),attacker=identity,weaponHash=data.weaponType}end
     intents[actor.player]={characterId=actor.characterId,ped=actor.ped,at=GetGameTimer(),weapon=data.weaponType,attacker=identity,sources=sources}
     if windows[actor.player]and identity then rememberContributor(windows[actor.player],{attacker=identity,weaponHash=data.weaponType})end
     -- A knocked player receives real damage against the secondary health pool.
     -- Only the first lethal override is intercepted to enter the knock state.
     if not e and data.overrideDefaultDamage==true and value(data.weaponDamage)
      and data.weaponDamage>=math.max(1,GetEntityHealth(actor.ped)-100)+GetPedArmour(actor.ped)then
      CancelEvent()
      local item=I.addDamage(actor,{category=I.cause(data.weaponType),weaponHash=data.weaponType,healthDelta=math.max(0,GetEntityHealth(actor.ped)-100),armourDelta=GetPedArmour(actor.ped),
       attribution='weapon-request',confidence='prevented-lethal-request',attacker=intents[actor.player].attacker})
      I.knock(actor,item)
     end
    end
   end
  end
 end
end)
CreateThread(function()
 while true do
  local players=GetPlayers()
  if I.trackDrivers then I.trackDrivers(players)end
  for _,source in ipairs(players)do local actor=I.actor(tonumber(source));if actor then observe(actor)end end
  Wait(100)
 end
end)
Volia.UI.Screens.onChange(function(player)
 local window=windows[player]
 if window and not I.current(window.actor)then finishWindow(window,true)end
end)
AddEventHandler('volia:injuries:recovered',function(player)local actor=I.actor(player);if actor then I.resetDamageSample(actor)end end)
AddEventHandler('playerDropped',function()if windows[source]then finishWindow(windows[source],true)end;samples[source]=nil;intents[source]=nil;reports[source]=nil;damageReports[source]=nil;windows[source]=nil;I.contexts[source]=nil end)

AddEventHandler('onResourceStop',function(resource)
 if resource~=GetCurrentResourceName()then return end
 local pending={};for _,window in pairs(windows)do pending[#pending+1]=window end
 for _,window in ipairs(pending)do finishWindow(window,true)end
 Volia.ServiceClient.Core.Outbox.checkpoint()
end)
