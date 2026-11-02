-- Injury history owns immutable facts. Delivery belongs to the shared outbox;
-- live knock state keeps references and deadlines, never a second persisted history.
local I=Volia.Player.Injuries
local Codes=Volia.Player.DamageHistoryCodes
local Outbox=Volia.ServiceClient.Core.Outbox
local History={};I.History=History
local kind='character.damage'
local serial=0
local boot=('%08x-%04x-4%03x-%04x'):format(Outbox.now()%4294967296,math.random(0,65535),math.random(0,4095),32768+math.random(0,16383))
local null=json.null
local loads=setmetatable({},{__mode='k'})
local function optional(value)return value==nil and null or value end
local function hash(value)return type(value)=='number'and value%4294967296~=0 and value%4294967296 or nil end
function History.newId()
 serial=serial+1
 return ('%s-%012x'):format(boot,serial)
end
local function session(player)
 local persistence=Volia.Player.CharacterStatePersistence
 return persistence and persistence.sessionId(player)
end
function History.captureAttacker(player,character)
 local identity=Volia.Player.Identity.capture(player,character)
 if identity then
  local ped=GetPlayerPed(player)
  if ped and ped~=0 and DoesEntityExist(ped)then local p=GetEntityCoords(ped);identity.position={x=p.x,y=p.y,z=p.z}end
 end
 return identity
end
function History.append(actor,item,eventKind,episode,related,mode)
 local p=item.position or GetEntityCoords(actor.ped)
 local attacker=item.attacker
 local a=attacker and attacker.position
 local cause=Codes.cause[item.category]
 local data={v=1,e={item.id,item.order,item.at,eventKind,cause or 255,optional(cause==nil and item.category or nil),
  item.healthDelta or 0,item.armourDelta or 0,optional(hash(item.weaponHash)),optional(item.bone),
  Codes.attribution[item.attribution]or 0,Codes.confidence[item.confidence]or 0,actor.player,optional(actor.sessionId or session(actor.player)),
  optional(attacker and attacker.characterId),optional(attacker and attacker.publicId),optional(attacker and attacker.sessionId),actor.bucket,
  p.x,p.y,p.z,optional(a and a.x),optional(a and a.y),optional(a and a.z),optional(hash(item.vehicleModel)),optional(item.vehicleNetworkId),
  optional(item.sourceLabel),optional(episode and episode.id),Codes.resolution[mode]or 0,optional(related),optional(item.contributors)}}
 Outbox.append(kind,kind..':'..item.id,actor.characterId,data,item.at)
end
function History.transition(actor,eventKind,episode,cause,mode)
 local item={id=History.newId(),order=I.record(actor).sequence,at=I.now(),category=cause and cause.category or'unknown',
  attacker=cause and cause.attacker,weaponHash=cause and cause.weaponHash,bone=cause and cause.bone,
  sourceLabel=cause and cause.sourceLabel,vehicleModel=cause and cause.vehicleModel,vehicleNetworkId=cause and cause.vehicleNetworkId,
  attribution=cause and cause.attribution,confidence='server-condition'}
 local related=cause and type(cause.id)=='string'and cause.id:match('^%x%x%x%x%x%x%x%x%-%x%x%x%x%-%x%x%x%x%-%x%x%x%x%-%x%x%x%x%x%x%x%x%x%x%x%x$')and cause.id or nil
 History.append(actor,item,eventKind,episode,related,mode)
end
local reverseCause,reverseAttribution,reverseConfidence={},{},{}
for key,value in pairs(Codes.cause)do reverseCause[value]=key end
for key,value in pairs(Codes.attribution)do reverseAttribution[value]=key end
for key,value in pairs(Codes.confidence)do reverseConfidence[value]=key end
local function fromArray(entry)
 local a=entry.data.e
 if type(a)~='table'or a[4]~=Codes.kind.damage then return end
 local function value(i)return a[i]~=null and a[i]or nil end
 local attacker=value(15)and {characterId=a[15],publicId=a[16],sessionId=value(17)}or nil
 return {id=a[1],order=a[2],at=a[3],category=reverseCause[a[5]]or value(6)or'unknown',healthDelta=a[7],armourDelta=a[8],
  weaponHash=value(9),bone=value(10),attribution=reverseAttribution[a[11]],confidence=reverseConfidence[a[12]],attacker=attacker,
  sourceLabel=value(27),vehicleModel=value(25),vehicleNetworkId=value(26)}
end
local function fromRow(row)
 local e=row.event
 return {id=e.id,order=e.order,at=e.at,category=reverseCause[e.cause]or e.causeKey or'unknown',healthDelta=e.healthDelta,armourDelta=e.armourDelta,
  weaponHash=e.weaponHash,bone=e.bone,attribution=reverseAttribution[e.attribution],confidence=reverseConfidence[e.confidence],attacker=row.attacker,
  sourceLabel=e.sourceLabel,vehicleModel=e.vehicleModel,vehicleNetworkId=e.vehicleNetworkId}
end
local function merge(rows,items,from,untilAt)
 for _,item in ipairs(items or{})do if item.at>=from and item.at<=untilAt then
  local previous=rows[item.id]
  -- The in-process observation retains the identity captured at the hit.
  if not previous or item.attacker and item.attacker.firstName then rows[item.id]=item end
 end end
end
local function queued(actor,rows,from,untilAt)
 Outbox.forEach(kind,actor.characterId,function(entry)
  local item=fromArray(entry)
  if item then merge(rows,{item},from,untilAt)end
 end)
end
local hydrate
local function sorted(rows)
 local items={};for _,item in pairs(rows)do items[#items+1]=item end
 table.sort(items,function(a,b)return a.at==b.at and(a.order==b.order and a.id<b.id or a.order<b.order)or a.at<b.at end)
 return items
end
-- One read per live record/context. Existing HUD pagination consumes this same
-- history; incoming hits are merged with both durable and in-flight observations.
function History.ensure(actor,done)
 done=done or function()end
 local record=I.record(actor)
 local context=record.recoveryNotice or record.episode
 local loaded=loads[record]
 -- Recovery acknowledgement replaces the episode with a notice, retaining
 -- the same history. It does not require another read from the service.
 if loaded and loaded.complete and context and loaded.context
  and context.episodeId==loaded.context.id and context.history==loaded.context.damageHistory then
  loaded.context=context
 end
 if loaded and loaded.context==context then
  if loaded.complete then done(true);return end
  loaded.callbacks[#loaded.callbacks+1]=done;return
 end
 local callbacks=loaded and loaded.callbacks or{};callbacks[#callbacks+1]=done
 local request={context=context,callbacks=callbacks};loads[record]=request
 local untilAt=context and context.completedAt or I.now()
 local from=math.max(1,untilAt-7*24*60*60*1000,context and(context.historyFrom or context.startedAt)or record.historyFrom or 1)
 if not context then
  -- A recovery may still be in the shared outbox when the character reconnects.
  Outbox.forEach(kind,actor.characterId,function(entry)
   local a=entry.data.e
   if a[4]==Codes.kind.consciousness or a[4]==Codes.kind.recovery then from=math.max(from,a[3]+1)end
  end)
 end
 untilAt=math.max(from,untilAt)
 local rows={}
 merge(rows,record.history,from,untilAt)
 if context then merge(rows,context.damageHistory or context.history,from,untilAt)end
 queued(actor,rows,from,untilAt)
 Volia.ServiceClient.Core.Client.execute({scope='server',operation='server.damage-history.search',path='/api/fivem/server/damage-history/search',method='POST',
  body={victimId=actor.characterId,from=from,['until']=untilAt,kind=Codes.kind.damage,currentLifeOnly=context==nil,limit=context and I.Config.episodeHistoryLimit or I.Config.historyLimit}},function(response,err)
  if loads[record]~=request then return end
  if not I.current(actor)or I.record(actor)~=record then loads[record]=nil;for _,cb in ipairs(request.callbacks)do cb(false)end;return end
  local currentContext=record.recoveryNotice or record.episode
  if currentContext~=context then loads[record]=nil;for _,cb in ipairs(request.callbacks)do History.ensure(actor,cb)end;return end
  if err or type(response)~='table'then loads[record]=nil;for _,cb in ipairs(request.callbacks)do cb(false)end;return end
  for _,row in ipairs(response)do if type(row)=='table'and type(row.event)=='table'then merge(rows,{fromRow(row)},from,untilAt)end end
  -- Do not drop hits which happened while the service query was in flight.
  local latestUntil=context and context.completedAt or I.now()
  merge(rows,record.history,from,latestUntil)
  if context then merge(rows,context.damageHistory or context.history,from,latestUntil)end
  queued(actor,rows,from,latestUntil)
  hydrate(record,rows)
  local items=sorted(rows)
  if context then
   if record.recoveryNotice==context then context.history=items else context.damageHistory=items end
  end
  if not context or record.episode and record.episode.phase=='knocked' then
   record.history={};for index=math.max(1,#items-I.Config.historyLimit+1),#items do record.history[#record.history+1]=items[index]end
  end
  request.complete=true
  for _,cb in ipairs(request.callbacks)do cb(true)end
  request.callbacks={}
  I.publish(actor.player)
 end)
end
function History.episodeStarted(actor)
 local record=I.record(actor)
 local loaded=loads[record]
 -- A new episode starts with the hydrated recent cache and records every new
 -- hit locally. Restored episodes still go through the durable read above.
 if loaded and loaded.complete and loaded.context==nil then
  loaded.context=record.episode
 else
  History.ensure(actor)
 end
end
-- The durable state contains typed values and event IDs, never embedded evidence.
local phases={healthy=0,knocked=1,recovering=2,report=3}
local modes={};for key,value in pairs(Codes.resolution)do modes[value]=key end
local function reference(id,at)
 return id and {id=id,at=at,category='unknown',confidence='unknown'}or nil
end
function History.restore(saved,health)
 local record={version=saved.version,sequence=saved.sequence,history={},recoveredHealth=health,
  lastDamage=reference(saved.lastDamageId,saved.lastDamageAt)}
 if saved.phase==phases.healthy then return record end
 local recovery=saved.recoveryMode and saved.recoveryMode~=0 and {id=saved.episodeId..':recover',mode=modes[saved.recoveryMode],
  version=saved.version,healthPercent=saved.recoveryHealthPercent,
  position=saved.recoveryX and {x=saved.recoveryX,y=saved.recoveryY,z=saved.recoveryZ,heading=saved.recoveryHeading}}or nil
 local cause=reference(saved.initialDamageId,saved.startedAt)
 local terminal=reference(saved.terminalDamageId,saved.completedAt or saved.lastDamageAt)
 if saved.phase==phases.report then
  record.recoveryNotice={id=recovery.id,episodeId=saved.episodeId,reason=recovery.mode,initialCause=cause,cause=terminal or record.lastDamage or cause,
   terminalId=saved.recoveryMode==Codes.resolution.damage and saved.terminalDamageId or nil,
   history={},historyFrom=saved.historyFrom,completedAt=saved.completedAt,startedAt=saved.startedAt,deadline=saved.deadline,
   knockHealth=saved.consciousness,careRetryAt=saved.careRetryAt,recovery=recovery}
 else
  record.recoveredHealth=nil
  record.episode={id=saved.episodeId,phase=saved.phase==phases.knocked and'knocked'or'recovering',startedAt=saved.startedAt,deadline=saved.deadline,
   historyFrom=saved.historyFrom,knockHealth=saved.consciousness,cause=cause,completedAt=saved.completedAt,careRetryAt=saved.careRetryAt,
   terminationCause=terminal,recovery=recovery,damageHistory={}}
 end
 return record
end
hydrate=function(record,rows)
 local function full(item)return item and(rows[item.id]or item)end
 record.lastDamage=full(record.lastDamage)
 if record.episode then
  record.episode.cause=full(record.episode.cause)
  record.episode.terminationCause=full(record.episode.terminationCause)
 end
 if record.recoveryNotice then
  record.recoveryNotice.initialCause=full(record.recoveryNotice.initialCause)
  record.recoveryNotice.cause=full(record.recoveryNotice.cause)
 end
end
function History.export(record)
 local episode=record.episode
 local notice=record.recoveryNotice
 local context=episode or notice
 local recovery=context and context.recovery
 local p=recovery and recovery.position
 local cause=context and(episode and episode.cause or notice and notice.initialCause)
 local terminal=context and(episode and(episode.terminationCause or episode.completion and episode.completion.cause)or notice and notice.cause)
 return {version=record.version,sequence=record.sequence,phase=episode and phases[episode.phase]or notice and phases.report or phases.healthy,
  lastDamageId=record.lastDamage and record.lastDamage.id,lastDamageAt=record.lastDamage and record.lastDamage.at,
  episodeId=context and(episode and episode.id or notice.episodeId),startedAt=context and context.startedAt,deadline=context and context.deadline,
  historyFrom=context and context.historyFrom,consciousness=context and context.knockHealth,initialDamageId=cause and cause.id,
  terminalDamageId=terminal and terminal.id,completedAt=context and context.completedAt,careRetryAt=context and context.careRetryAt,
  recoveryMode=recovery and Codes.resolution[recovery.mode]or 0,recoveryHealthPercent=recovery and recovery.healthPercent,
  recoveryX=p and p.x,recoveryY=p and p.y,recoveryZ=p and p.z,recoveryHeading=p and p.heading}
end
