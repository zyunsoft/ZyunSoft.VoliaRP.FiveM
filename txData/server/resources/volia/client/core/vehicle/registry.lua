-- One native pool scan for state, signals and alarms. Records live only while streamed.
local Registry={};Volia.Vehicle.Registry=Registry
local config=Volia.Vehicle.State.Sync.config
local records,ordered,listeners={}, {},{}
local stopped=false
local function yes(value)return value==true or value==1 end
function Registry.list()return ordered end
function Registry.get(entity)return records[entity]end
function Registry.onRemoved(owner,callback)
 assert(not listeners[owner] and type(callback)=='function');listeners[owner]=callback
 return function()listeners[owner]=nil end
end
local function remove(record)
 records[record.entity]=nil
 for _,callback in pairs(listeners)do
  local ok,err=pcall(callback,record.entity)
  if not ok then Volia.Logger.error('Vehicle registry cleanup failed: '..tostring(err))end
 end
end
local function scan()
 local seen,nextOrder={},{}
 local processed,started=0,GetGameTimer()
 for _,entity in ipairs(GetGamePool('CVehicle'))do
  if stopped then return end
  if yes(DoesEntityExist(entity)) and yes(NetworkGetEntityIsNetworked(entity))then
   local model,networkId,owner=GetEntityModel(entity),NetworkGetNetworkIdFromEntity(entity),NetworkGetEntityOwner(entity)
   local record=records[entity]
   if record and (record.model~=model or record.networkId~=networkId)then remove(record);record=nil end
   if not record then record={entity=entity,model=model,networkId=networkId};records[entity]=record end
   record.owner=owner;record.speed=type(GetEntitySpeed)=='function' and GetEntitySpeed(entity) or 0;seen[entity]=true;nextOrder[#nextOrder+1]=record
  end
  processed=processed+1
  if processed>=config.frameItems or Volia.Clock.elapsed(started)>=config.frameBudgetMs then Wait(0);processed=0;started=GetGameTimer()end
 end
 for entity,record in pairs(records)do if not seen[entity]then remove(record)end end
 ordered=nextOrder
end
CreateThread(function()while not stopped do scan();Wait(config.discoveryMs)end end)
AddEventHandler('onClientResourceStop',function(resource)
 if resource==GetCurrentResourceName()then stopped=true;records={};ordered={}end
end)
