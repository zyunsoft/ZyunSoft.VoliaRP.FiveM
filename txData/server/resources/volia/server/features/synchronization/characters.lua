-- Feature providers for the single durable server -> service outbox.
local State=Volia.Player.State
local Outbox=Volia.ServiceClient.Core.Outbox
local Persistence={};Volia.Player.CharacterStatePersistence=Persistence
local active={}
local serverId=GetConvar('Server__InstanceId','volia-main')
assert(#serverId<=64 and serverId:match('^[%w_.-]+$'),'Invalid Server__InstanceId')
local boot=serverId..':'..('%x-%x'):format(Outbox.now(),math.random(0,0x7fffffff))
local serial=0
local recordFingerprints={}
local function finite(n)return type(n)=='number'and n==n and math.abs(n)<math.huge end
local function connectionCharacter(source,id)
 local connection=Volia.ServiceClient.Server.PlayerConnection.get(source)
 for _,character in ipairs(connection and connection.characters or{})do if character.id==id then return character end end
end
local function stage(entry,kind,data)
 local encoded=json.encode(data)
 if entry.fingerprints[kind]==encoded then return end
 entry.fingerprints[kind]=encoded
 return Outbox.stage(kind,kind..':'..entry.characterId,entry.characterId,data)
end
local function sample(source,entry)
 local character=connectionCharacter(source,entry.characterId)or entry.character
 if not character then return entry.position end
 local connection=Volia.ServiceClient.Server.PlayerConnection.get(source)
 local selected=State.getSelectedCharacterId(source)
 local sameSession=connection and connection.userId==entry.userId and selected==entry.characterId
 local orphanedPed=not connection and GetPlayerPed(source)==entry.ped
 if GetPlayerRoutingBucket(source)==0 and(sameSession or orphanedPed)then
  local ped=GetPlayerPed(source)
  if ped and ped~=0 and DoesEntityExist(ped)then
   entry.ped=ped
   local p=GetEntityCoords(ped);local heading=GetEntityHeading(ped)
   if p and finite(p.x)and finite(p.y)and finite(p.z)and finite(heading)then
    entry.position={characterId=entry.characterId,x=p.x,y=p.y,z=p.z,heading=heading%360}
    stage(entry,'character.position',{x=p.x,y=p.y,z=p.z,heading=heading%360})
    character.positionX,character.positionY,character.positionZ,character.positionHeading=p.x,p.y,p.z,heading%360
   end
   local I=Volia.Player.Injuries
   local actor=I and I.actor(source)
   if actor and actor.characterId and actor.characterId~=entry.characterId then actor=nil end
   local record=actor and I.record(actor)or entry.record
   if record then
    entry.record=record
    local hp=record.episode and 1 or(actor and I.physicalHealth and I.physicalHealth(actor)or I.Health.percent(GetEntityHealth(ped),GetEntityMaxHealth(ped)))
    if not record.episode then record.recoveredHealth=hp end
    local episode=record.episode
    if entry.stateRecord~=record or entry.stateHealth~=hp or entry.stateVersion~=record.version or entry.stateSequence~=record.sequence
     or entry.stateEpisode~=episode or entry.knockHealth~=(episode and episode.knockHealth)then
     local injury={};for key,value in pairs(record)do if key~='syncObservedAt'then injury[key]=value end end
     local version=stage(entry,'character.vitals',{healthPercent=hp,injuryState=injury})
     if version then record.syncObservedAt=version;character.stateObservedAt=version end
     character.healthPercent=hp;character.injuryState=injury;character.isKnocked=episode~=nil
     entry.stateRecord,entry.stateHealth,entry.stateVersion,entry.stateSequence=record,hp,record.version,record.sequence
     entry.stateEpisode,entry.knockHealth=episode,episode and episode.knockHealth
    end
   end
  end
 end
 local session=entry.session;session.lastSeenAt=Outbox.now()
 Outbox.stage('character.session','character.session:'..session.sessionId,entry.characterId,session)
 return entry.position
end
function Persistence.restoreConnection(connection)
 for _,character in ipairs(connection.characters or{})do
  Outbox.seedVersion('character.position:'..character.id,character.positionObservedAt)
  Outbox.seedVersion('character.vitals:'..character.id,character.stateObservedAt)
  local position=Outbox.peek('character.position:'..character.id)
  if position and position.observedAtUnixMilliseconds>=(tonumber(character.positionObservedAt)or 0)then
   local p=position.data;character.positionX,character.positionY,character.positionZ,character.positionHeading=p.x,p.y,p.z,p.heading
  end
  local state=Outbox.peek('character.vitals:'..character.id)
  if state and state.observedAtUnixMilliseconds>=(tonumber(character.stateObservedAt)or 0)then
   character.healthPercent=state.data.healthPercent;character.injuryState=state.data.injuryState;character.stateObservedAt=state.observedAtUnixMilliseconds
   character.isKnocked=state.data.injuryState and state.data.injuryState.episode~=nil or false
  end
 end
end
local function close(source)
 local entry=active[source];if not entry then return end
 local position=sample(source,entry)
 entry.session.endedAt=Outbox.now();entry.session.lastSeenAt=entry.session.endedAt
 Outbox.stage('character.session','character.session:'..entry.session.sessionId,entry.characterId,entry.session)
 active[source]=nil;Outbox.checkpoint()
 if Volia.Player.Injuries and Volia.Player.Injuries.releaseRecord and Outbox.peek('character.vitals:'..entry.characterId)then
  Volia.Player.Injuries.releaseRecord(entry.characterId);recordFingerprints[entry.characterId]=nil
 end
 return position
end
function Persistence.suspend(source)return close(tonumber(source))end
local function collect()
 for source,entry in pairs(active)do
  if State.getSelectedCharacterId(source)~=entry.characterId then close(source)else sample(source,entry)end
 end
end
-- Upgrade only the previous durable position queue; never discard unacknowledged positions.
local legacy='player:character-positions:pending'
local saved=GetResourceKvpString(legacy)
if saved then
 local ok,positions=pcall(json.decode,saved)
 if not ok or type(positions)~='table'then error('Invalid legacy character position journal')end
 for id,p in pairs(positions)do
  if type(id)=='string'and type(p)=='table'and finite(p.x)and finite(p.y)and finite(p.z)and finite(p.heading)then
   local key='character.position:'..id
   if not finite(p.observedAtUnixMilliseconds)or p.observedAtUnixMilliseconds<=0 then error('Invalid legacy position observation time')end
   if not Outbox.peek(key)then Outbox.stage('character.position',key,id,{x=p.x,y=p.y,z=p.z,heading=p.heading},p.observedAtUnixMilliseconds)end
  end
 end
 Outbox.checkpoint();DeleteResourceKvp(legacy)
end
-- An interrupted server process left no close event. Bound the old interval by
-- its last durable observation; the next join always owns a new session ID.
-- Pending session entries are finalized by the outbox before a new session starts.
Outbox.finalizeSessions()
Outbox.register('characters',collect)
local function saveRecords()
 collect()
 local I=Volia.Player.Injuries
 if I and I.forEachRecord then
  I.forEachRecord(function(id,record)
   local injury={};for key,value in pairs(record)do if key~='syncObservedAt'then injury[key]=value end end
   local data={healthPercent=record.episode and 1 or record.recoveredHealth or 100,injuryState=injury}
   local fingerprint=json.encode(data)
   local queued=Outbox.peek('character.vitals:'..id)
   if recordFingerprints[id]~=fingerprint and(not queued or json.encode(queued.data)~=fingerprint)then
    record.syncObservedAt=Outbox.stage('character.vitals','character.vitals:'..id,id,data)
   end
   recordFingerprints[id]=fingerprint
  end)
 end
 Outbox.checkpoint()
 -- The old injury journal has now been imported into the one durable outbox.
 DeleteResourceKvp('injuries:active:v1')
end
AddEventHandler('volia:injuries:changed',saveRecords)
saveRecords()
AddEventHandler('volia:player:character:playing',function(source,id)
 source=tonumber(source);if not source or type(id)~='string'or id==''then return end
 if active[source]and active[source].characterId==id then return end
 close(source);serial=serial+1
 local now=Outbox.now()
 active[source]={characterId=id,character=connectionCharacter(source,id),userId=(Volia.ServiceClient.Server.PlayerConnection.get(source)or{}).userId,ped=GetPlayerPed(source),fingerprints={},session={sessionId=boot..':'..source..':'..serial,serverId=serverId,playerId=source,startedAt=now,lastSeenAt=now}}
 sample(source,active[source]);Outbox.checkpoint()
end)
AddEventHandler('playerDropped',function()close(tonumber(source))end)
AddEventHandler('onResourceStop',function(resource)
 if resource==GetCurrentResourceName()then for source in pairs(active)do close(source)end end
end)
