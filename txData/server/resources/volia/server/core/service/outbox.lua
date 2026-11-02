-- Durable server -> service delivery. Features own values, validation and sampling.
local Outbox={};Volia.ServiceClient.Core.Outbox=Outbox
local journal='synchronization:outbox:v1'
local pending,inFlight,providers,versions={},{},{},{}
local busy,stopped,dirty=false,false,false
local interval=60000
Volia.Logger.info(('Запущено спільний синхронізатор: інтервал %s с, до 4096 змін у пакеті.'):format(interval/1000))
local nextAttempt=os.time()*1000+interval
local providerFailures={}
local byKind={}
local function index(item)
 local kind=byKind[item.kind]or{};byKind[item.kind]=kind
 local character=kind[item.characterId]or{};kind[item.characterId]=character
 character[item.key]=item
end
local function unindex(item)
 local kind=byKind[item.kind];local character=kind and kind[item.characterId]
 if not character or character[item.key]~=item then return end
 character[item.key]=nil
 if not next(character)then kind[item.characterId]=nil end
 if not next(kind)then byKind[item.kind]=nil end
end
local lastFailure
local clock,tick=os.time()*1000,GetGameTimer()
function Outbox.now()
 local now=GetGameTimer();clock=math.max(clock+Volia.Clock.elapsed(tick,now),os.time()*1000);tick=now;return clock
end
local function copy(value)return json.decode(json.encode(value),1,json.null)end
function Outbox.checkpoint()
 local changes={}
 for key,item in pairs(inFlight or{})do changes[key]=item end
 for key,item in pairs(pending)do changes[key]=item end
 SetResourceKvp(journal,json.encode({changes=changes,nextAttempt=nextAttempt}))
 dirty=false
end
local saved=GetResourceKvpString(journal)
if saved then
 local ok,value=pcall(json.decode,saved,1,json.null)
 if ok and type(value)=='table'and type(value.changes)=='table'then
  for key,item in pairs(value.changes)do
   if type(key)=='string'and type(item)=='table'and item.key==key and type(item.observedAtUnixMilliseconds)=='number'and type(item.kind)=='string'and type(item.characterId)=='string'and type(item.data)=='table'then
    pending[key]=item;versions[key]=item.observedAtUnixMilliseconds;index(item)
   end
  end
  nextAttempt=math.max(nextAttempt,tonumber(value.nextAttempt)or 0)
 else Volia.Logger.error('Не вдалося відновити чергу синхронізації.');error('Invalid synchronization outbox journal')end
end
function Outbox.seedVersion(key,version)
 versions[key]=math.max(versions[key]or 0,tonumber(version)or 0)
end
function Outbox.finalizeSessions()
 for _,item in pairs(pending)do
  if item.kind=='character.session'and not item.data.endedAt then item.data.endedAt=item.data.lastSeenAt;dirty=true end
 end
end
function Outbox.peek(key)return pending[key]or inFlight and inFlight[key]end
-- Immutable event features can read their undelivered facts without owning another queue.
function Outbox.forEach(kind,characterId,callback)
 local characters=byKind[kind]
 for _,item in pairs(characters and characters[characterId]or{})do callback(copy(item))end
end
function Outbox.stage(kind,key,characterId,data,observedAt,immutable)
 assert(type(kind)=='string'and type(key)=='string'and #key<=192 and type(characterId)=='string'and type(data)=='table')
 local version=observedAt or math.max(Outbox.now(),(versions[key]or 0)+1)
 assert(type(version)=='number'and version>0 and version==version and version<math.huge)
 versions[key]=math.max(versions[key]or 0,version)
 local entry={key=key,kind=kind,characterId=characterId,observedAtUnixMilliseconds=version,data=copy(data),immutable=immutable or nil}
 local previous=Outbox.peek(key);if previous then unindex(previous)end
 pending[key]=entry;index(entry);dirty=true;return version
end
-- Append-only facts never replace another event; retries keep the original ID/time.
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
  local ok,message=pcall(registration.sample)
  if not ok and providerFailures[owner]~=tostring(message)then Volia.Logger.error(('Помилка джерела синхронізації %s: %s'):format(owner,tostring(message)))end
  providerFailures[owner]=not ok and tostring(message)or nil
 end
 if dirty then Outbox.checkpoint()end
end
function Outbox.flush()
 if stopped or busy or not next(pending)or Outbox.now()<nextAttempt then return end
 local batch,changes={},{}
 local bytes=0
 local keys={};for key in pairs(pending)do keys[#keys+1]=key end
 table.sort(keys,function(a,b)
  local first,second=pending[a].observedAtUnixMilliseconds,pending[b].observedAtUnixMilliseconds
  return first==second and a<b or first<second
 end)
 for _,key in ipairs(keys)do
  local item=pending[key]
  local size=#json.encode(item)
  if #changes>0 and bytes+size>8*1024*1024 then break end
  batch[key]=item;changes[#changes+1]=item;pending[key]=nil;bytes=bytes+size
  if #changes>=4096 then break end
 end
 busy=true;inFlight=batch;nextAttempt=Outbox.now()+interval;Outbox.checkpoint()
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
   for key,item in pairs(batch)do if not pending[key]or pending[key].observedAtUnixMilliseconds<item.observedAtUnixMilliseconds then pending[key]=item end end
   local failure=err and tostring(err.message)or'некоректне підтвердження пакета'
   if failure~=lastFailure then Volia.Logger.error('Не вдалося зберегти зміни персонажів: '..failure)end
   lastFailure=failure
  else
   if lastFailure then Volia.Logger.info('Збереження змін персонажів відновлено.')end
   lastFailure=nil
  end
  if valid then
   for key,item in pairs(batch)do if not pending[key]then unindex(item);if item.immutable then versions[key]=nil end end end
  end
  inFlight=nil;busy=false;Outbox.checkpoint()
 end)
end
AddEventHandler('onResourceStop',function(resource)
 if resource~=GetCurrentResourceName()then return end
 Outbox.collect();stopped=true;Outbox.checkpoint()
end)
CreateThread(function()
 while not stopped do Wait(1000);Outbox.collect();Outbox.flush()end
end)
