-- Full gameplay evidence lives in local snapshots. The service archive receives
-- facts independently and applies its administrative retention policy.
local I=Volia.Player.Injuries
local Codes=Volia.Player.DamageHistoryCodes
local Outbox=Volia.ServiceClient.Core.Outbox
local History={};I.History=History
local kind='character.damage'
local serial=0
local boot=('%08x-%04x-4%03x-%04x'):format(Outbox.now()%4294967296,math.random(0,65535),math.random(0,4095),32768+math.random(0,16383))
local null=json.null
local Snapshots=Volia.Persistence.Snapshots
local snapshotOwner='injury-history.v1'
local checkpoints=setmetatable({},{__mode='k'})
local ensured=setmetatable({},{__mode='k'})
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
  attribution=cause and cause.attribution,contributors=cause and cause.contributors,confidence='server-condition'}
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
  sourceLabel=value(27),vehicleModel=value(25),vehicleNetworkId=value(26),contributors=value(31)}
end
local hydrate
function History.load(id,record)
 local saved=Snapshots.read(snapshotOwner,id)
 if not saved or saved.version~=record.version or saved.sequence>record.sequence then return end
 record.history=saved.history or{}
 record.historyFrom=saved.historyFrom
 local context=record.recoveryNotice or record.episode
 local contextId=context and(context.episodeId or context.id)
 if context and contextId==saved.contextId then
  if record.recoveryNotice then context.history=saved.contextHistory or{}else context.damageHistory=saved.contextHistory or{}end
 end
 local rows={}
 for _,items in ipairs({record.history,context and(context.history or context.damageHistory)or{},saved.references or{}})do
  for _,item in ipairs(items)do rows[item.id]=item end
 end
 hydrate(record,rows)
end
function History.save(id,record)
 local context=record.recoveryNotice or record.episode
 local signature={version=record.version,sequence=record.sequence,history=record.history,historyFrom=record.historyFrom,
  context=context,items=context and(context.history or context.damageHistory),lastDamage=record.lastDamage,
  initial=context and(context.initialCause or context.cause),terminal=context and context.terminationCause}
 local previous=checkpoints[record]
 if previous then
  local same=true
  for key,value in pairs(signature)do if previous[key]~=value then same=false;break end end
  if same then for key,value in pairs(previous)do if signature[key]~=value then same=false;break end end end
  if same then return end
 end
 local references={}
 local function add(item)if item then references[#references+1]=item end end
 add(record.lastDamage)
 if context then add(context.initialCause or context.cause);add(context.terminationCause)end
 Snapshots.write(snapshotOwner,id,{version=record.version,sequence=record.sequence,history=record.history,historyFrom=record.historyFrom,
  contextId=context and(context.episodeId or context.id),contextHistory=context and(context.history or context.damageHistory),references=references})
 checkpoints[record]=signature
end
-- No dependency on archive availability: environmental hits remain readable
-- after delivery acknowledgements, reconnects and resource restarts.
function History.ensure(actor,done)
 local record=I.record(actor)
 local context=record.recoveryNotice or record.episode
 if ensured[record]and ensured[record].context==context then if done then done(true)end;return end
 local untilAt=context and context.completedAt or I.now()
 local from=math.max(1,untilAt-7*24*60*60*1000,context and(context.historyFrom or context.startedAt)or record.historyFrom or 1)
 if not context then
  Outbox.forEach(kind,actor.characterId,function(entry)
   local a=entry.data.e
   if a[4]==Codes.kind.consciousness or a[4]==Codes.kind.recovery then from=math.max(from,a[3]+1)end
  end)
 end
 local rows={}
 local function merge(items)
  for _,item in ipairs(items or{})do
   if item.at and item.at>=from and item.at<=untilAt then rows[item.id]=item end
  end
 end
 -- Preserve unacknowledged observations if the resource stopped between the
 -- shared outbox checkpoint and the last local history checkpoint.
 Outbox.forEach(kind,actor.characterId,function(entry)local item=fromArray(entry);if item then merge({item})end end)
 merge(record.history)
 if context then merge(context.history or context.damageHistory)end
 hydrate(record,rows)
 local items={};for _,item in pairs(rows)do items[#items+1]=item end
 table.sort(items,function(a,b)if a.at~=b.at then return a.at<b.at end;if a.order~=b.order then return a.order<b.order end;return a.id<b.id end)
 if context then
  while #items>I.Config.episodeHistoryLimit do table.remove(items,1)end
  if record.recoveryNotice then context.history=items else context.damageHistory=items end
 end
 if not context or record.episode and record.episode.phase=='knocked'then
  record.history={};for index=math.max(1,#items-I.Config.historyLimit+1),#items do record.history[#record.history+1]=items[index]end
 end
 ensured[record]={context=context}
 I.markDirty(actor)
 if done then done(true)end
end
function History.episodeStarted(actor)History.ensure(actor)end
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
