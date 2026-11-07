-- Cache only complete section revisions; an incomplete commit never means "missing".
local State=Volia.Vehicle.State
local Cache={};State.Cache=Cache
local entries,subscriptions={},{}
local stopped=false
local sections={}
for name,field in pairs(State.fields)do
 sections[field.key]=name
 for index in ipairs(field.parts or {})do sections[State.partKey(name,index)]=name end
end
local identityKey='volia:vehicle:identity'
local eventDriven=type(AddStateBagChangeHandler)=='function'
function Cache.clear(entity)entries[entity]=nil end
function Cache.invalidate(entity,name)
 local entry=entries[entity]
 if entry then
  if name then entry.dirty[name]=true;entry.view=nil else entries[entity]=nil end
 end
end
local function get(entity)
 local entry=entries[entity]
 if not entry then entry={values={},loaded={},dirty={}};entries[entity]=entry end
 return entry
end
function Cache.identity(entity)
 local entry=get(entity)
 if not eventDriven or not entry.identityLoaded then entry.identity=Entity(entity).state[identityKey];entry.identityLoaded=true end
 return entry.identity
end
function Cache.read(entity,name)
 local entry=get(entity)
 if not eventDriven or not entry.loaded[name] or entry.dirty[name]then
  local value,ready=State.read(entity,name)
  if not ready then return nil,false end
  entry.values[name]=value;entry.loaded[name]=true;entry.dirty[name]=nil
 end
 return entry.values[name],true
end
function Cache.values(entity)
 local entry=get(entity)
 if eventDriven and entry.view then return entry.view end
 local result={}
 for name,field in pairs(State.fields)do
  if (field.persistent and name~='placement') or name=='doorMotion'then
   local value,ready=Cache.read(entity,name);if not ready then return nil end
   result[name]=value
  end
 end
 entry.view=result
 return result
end
if eventDriven then
 subscriptions[1]=AddStateBagChangeHandler(nil,nil,function(bag,key)
  if stopped or (key~=identityKey and not sections[key])then return end
  local entity=GetEntityFromStateBagName(bag)
  if entity==0 then return end
  -- Native callbacks can precede the local bag write.
  SetTimeout(0,function()if not stopped then Cache.invalidate(entity,sections[key])end end)
 end)
end
Volia.Vehicle.Registry.onRemoved('state-cache',Cache.clear)
AddEventHandler('volia:player:character:loading',function()entries={}end)
AddEventHandler('onClientResourceStop',function(resource)
 if resource~=GetCurrentResourceName()then return end
 stopped=true;entries={}
 for _,id in ipairs(subscriptions)do RemoveStateBagChangeHandler(id)end
end)
