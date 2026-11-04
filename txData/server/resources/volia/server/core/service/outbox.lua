-- Durable server -> service delivery. Payloads live on disk after checkpoint;
-- memory keeps a lightweight index and a heap ordered by observation time.
local Outbox={};Volia.ServiceClient.Core.Outbox=Outbox
local legacyJournal='synchronization:outbox:v1'
local prefix,metadataKey='synchronization:outbox:v2:entry:','synchronization:outbox:v2:metadata'
local pending,inFlight,providers,versions={},{},{},{}
local changed,heap,byKind={},{},{}
local busy,stopped,metadataDirty=false,false,false
local interval,maxBytes=60000,8*1024*1024-1024
local nextAttempt=os.time()*1000+interval
local providerFailures,lastFailure={}
Volia.Logger.info(('Запущено спільний синхронізатор: інтервал %s с, до 4096 змін у пакеті.'):format(interval/1000))
local clock,tick=os.time()*1000,GetGameTimer()
function Outbox.now()
 local now=GetGameTimer();clock=math.max(clock+Volia.Clock.elapsed(tick,now),os.time()*1000);tick=now;return clock
end
local function decode(raw)
 local ok,value=pcall(json.decode,raw,1,json.null)
 assert(ok and type(value)=='table','Invalid synchronization outbox record')
 return value
end
local function earlier(a,b)
 return a.observedAtUnixMilliseconds==b.observedAtUnixMilliseconds and a.key<b.key or a.observedAtUnixMilliseconds<b.observedAtUnixMilliseconds
end
local function swap(a,b)heap[a],heap[b]=heap[b],heap[a];heap[a].heapIndex=a;heap[b].heapIndex=b end
local function up(i)
 while i>1 do local parent=math.floor(i/2);if not earlier(heap[i],heap[parent])then break end;swap(i,parent);i=parent end
 return i
end
local function down(i)
 while i*2<=#heap do
  local child=i*2;if child<#heap and earlier(heap[child+1],heap[child])then child=child+1 end
  if not earlier(heap[child],heap[i])then break end
  swap(i,child);i=child
 end
end
local function remove(meta)
 local i=meta and meta.heapIndex;if not i then return end
 local last=table.remove(heap);meta.heapIndex=nil
 if i<=#heap then heap[i]=last;last.heapIndex=i;down(up(i))end
end
local function enqueue(meta)
 local previous=pending[meta.key];if previous then remove(previous)end
 pending[meta.key]=meta;heap[#heap+1]=meta;meta.heapIndex=#heap;up(#heap)
end
local function index(meta)
 local kind=byKind[meta.kind]or{};byKind[meta.kind]=kind
 local character=kind[meta.characterId]or{};kind[meta.characterId]=character
 character[meta.key]=meta
end
local function unindex(meta)
 local kind=byKind[meta.kind];local character=kind and kind[meta.characterId]
 if not character or character[meta.key]~=meta then return end
 character[meta.key]=nil
 if not next(character)then kind[meta.characterId]=nil end
 if not next(kind)then byKind[meta.kind]=nil end
end
local function describe(item,encoded)
 assert(type(item.key)=='string'and type(item.kind)=='string'and type(item.characterId)=='string'
  and type(item.observedAtUnixMilliseconds)=='number'and type(item.data)=='table','Invalid synchronization outbox entry')
 return {key=item.key,kind=item.kind,characterId=item.characterId,observedAtUnixMilliseconds=item.observedAtUnixMilliseconds,
  immutable=item.immutable,size=#encoded,encoded=encoded}
end
local function read(meta)
 local raw=meta.encoded or GetResourceKvpString(prefix..meta.key)
 assert(raw,'Missing synchronization outbox entry: '..meta.key)
 local item=decode(raw)
 assert(item.key==meta.key and item.observedAtUnixMilliseconds==meta.observedAtUnixMilliseconds,'Changed synchronization outbox entry')
 return item
end
function Outbox.checkpoint()
 if not next(changed)and not metadataDirty then return end
 for key,meta in pairs(changed)do
  if meta then SetResourceKvpNoSync(prefix..key,assert(meta.encoded))else DeleteResourceKvpNoSync(prefix..key)end
 end
 if metadataDirty then SetResourceKvpNoSync(metadataKey,json.encode({nextAttempt=nextAttempt}))end
 -- One durable flush for the changed records, never for a rewritten backlog.
 FlushResourceKvp()
 for _,meta in pairs(changed)do if meta then meta.encoded=nil end end
 changed={};metadataDirty=false
end
-- One-time upgrade preserves every unacknowledged fact. Delete the old journal
-- only after all new keys have reached disk; repeating an interrupted copy is safe.
local legacy=GetResourceKvpString(legacyJournal)
if legacy then
 local saved=decode(legacy);assert(type(saved.changes)=='table','Invalid synchronization outbox journal')
 for key,item in pairs(saved.changes)do
  assert(item.key==key,'Invalid synchronization outbox journal key')
  local encoded=json.encode(item);describe(item,encoded)
  SetResourceKvpNoSync(prefix..key,encoded)
 end
 SetResourceKvpNoSync(metadataKey,json.encode({nextAttempt=math.max(nextAttempt,tonumber(saved.nextAttempt)or 0)}))
 FlushResourceKvp();DeleteResourceKvp(legacyJournal)
end
local metadata=GetResourceKvpString(metadataKey)
if metadata then nextAttempt=math.max(nextAttempt,tonumber(decode(metadata).nextAttempt)or 0)end
local handle=StartFindKvp(prefix)
assert(handle~=-1,'Cannot enumerate synchronization outbox')
local ok,err=pcall(function()
 while true do
  local key=FindKvp(handle);if not key then break end
  local encoded=assert(GetResourceKvpString(key));local item=decode(encoded)
  assert(key==prefix..item.key,'Invalid synchronization outbox storage key')
  local meta=describe(item,encoded);meta.encoded=nil
  enqueue(meta);index(meta);versions[meta.key]=meta.observedAtUnixMilliseconds
 end
end)
EndFindKvp(handle);if not ok then error(err)end
function Outbox.seedVersion(key,version)versions[key]=math.max(versions[key]or 0,tonumber(version)or 0)end
function Outbox.peek(key)
 local meta=pending[key]or inFlight and inFlight[key]
 return meta and read(meta)
end
function Outbox.forEach(kind,characterId,callback)
 local characters=byKind[kind];local snapshot={}
 local function collect(entries)for _,meta in pairs(entries or{})do snapshot[#snapshot+1]=read(meta)end end
 if characterId then collect(characters and characters[characterId])else for _,entries in pairs(characters or{})do collect(entries)end end
 for _,item in ipairs(snapshot)do callback(item)end
end
function Outbox.stage(kind,key,characterId,data,observedAt,immutable)
 assert(type(kind)=='string'and type(key)=='string'and #key<=192 and type(characterId)=='string'and type(data)=='table')
 local version=observedAt or math.max(Outbox.now(),(versions[key]or 0)+1)
 assert(type(version)=='number'and version>0 and version==version and version<math.huge)
 local previous=pending[key]or inFlight and inFlight[key]
 if previous and version<previous.observedAtUnixMilliseconds then return previous.observedAtUnixMilliseconds end
 local item={key=key,kind=kind,characterId=characterId,observedAtUnixMilliseconds=version,data=data,immutable=immutable or nil}
 local encoded=json.encode(item);assert(#encoded<=maxBytes,'Synchronization entry exceeds the batch size limit')
 local meta=describe(item,encoded)
 if previous then unindex(previous)end
 versions[key]=math.max(versions[key]or 0,version)
 enqueue(meta);index(meta);changed[key]=meta;return version
end
function Outbox.append(kind,key,characterId,data,observedAt)
 local previous=Outbox.peek(key)
 if previous then
  assert(previous.immutable and previous.kind==kind and previous.characterId==characterId
   and previous.observedAtUnixMilliseconds==observedAt and json.encode(previous.data)==json.encode(data),'Conflicting immutable synchronization fact')
  return observedAt
 end
 return Outbox.stage(kind,key,characterId,data,observedAt,true)
end
function Outbox.register(owner,sample)
 assert(type(owner)=='string'and not providers[owner]and type(sample)=='function','Duplicate synchronization provider')
 local registration={sample=sample};providers[owner]=registration
 return function()if providers[owner]==registration then providers[owner]=nil;providerFailures[owner]=nil end end
end
function Outbox.collect()
 for owner,registration in pairs(providers)do
  local success,message=pcall(registration.sample)
  if not success and providerFailures[owner]~=tostring(message)then Volia.Logger.error(('Помилка джерела синхронізації %s: %s'):format(owner,tostring(message)))end
  providerFailures[owner]=not success and tostring(message)or nil
 end
 Outbox.checkpoint()
end
function Outbox.flush()
 if stopped or busy or not heap[1]or Outbox.now()<nextAttempt then return end
 local batch,changes={},{};local bytes=0
 while heap[1]and #changes<4096 do
  local meta=heap[1]
  if #changes>0 and bytes+meta.size>maxBytes then break end
  changes[#changes+1]=read(meta);batch[meta.key]=meta;bytes=bytes+meta.size
  remove(meta);pending[meta.key]=nil
 end
 local backlog=heap[1]~=nil
 busy=true;inFlight=batch;nextAttempt=Outbox.now()+interval;metadataDirty=true;Outbox.checkpoint()
 Volia.ServiceClient.Core.Client.execute({scope='server',operation='server.synchronization.apply',path='/api/fivem/server/synchronization',method='PUT',body={changes=changes}},function(response,err)
  if stopped then return end
  local confirmed={};local valid=not err and type(response)=='table'and type(response.acknowledged)=='table'
  if valid then
   for _,receipt in ipairs(response.acknowledged)do
    local item=type(receipt)=='table'and batch[receipt.key]
    if not item or receipt.observedAtUnixMilliseconds~=item.observedAtUnixMilliseconds or confirmed[receipt.key]then valid=false;break end
    confirmed[receipt.key]=true
   end
   for key in pairs(batch)do if not confirmed[key]then valid=false;break end end
  end
  if not valid then
   for key,meta in pairs(batch)do if not pending[key]then enqueue(meta)end end
   local failure=err and tostring(err.message)or'некоректне підтвердження пакета'
   if failure~=lastFailure then Volia.Logger.error('Не вдалося зберегти зміни персонажів: '..failure)end
   lastFailure=failure
  else
   if lastFailure then Volia.Logger.info('Збереження змін персонажів відновлено.')end
   lastFailure=nil
   for key,meta in pairs(batch)do
    if not pending[key]then unindex(meta);changed[key]=false;if meta.immutable then versions[key]=nil end end
   end
   -- Drain an existing backlog without waiting another minute per 4096 facts.
   if backlog and heap[1]then nextAttempt=Outbox.now()+1000;metadataDirty=true end
  end
  inFlight=nil;busy=false;Outbox.checkpoint()
 end)
end
AddEventHandler('onResourceStop',function(resource)
 if resource~=GetCurrentResourceName()then return end
 Outbox.collect();stopped=true;Outbox.checkpoint()
end)
CreateThread(function()while not stopped do Wait(1000);Outbox.collect();Outbox.flush()end end)
