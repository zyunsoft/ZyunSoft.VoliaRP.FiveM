-- Sole writer of native vehicle speed caps. Rules return m/s or nil (no cap).
local Limits={deceleration=10.0/3.6} -- Speed cap reduction: 10 km/h per second.
Volia.Vehicle.SpeedLimits=Limits
local rules,applied,stopped={},{},false
local failures={}
local tracked,lastDiscovery={},nil
local discoveryInterval=1000
local sampleInterval=250
local function yes(value)return value==true or value==1 end
local function positive(value)return type(value)=='number' and value==value and value>0 and value<math.huge end
function Limits.register(id,rule)
 assert(type(id)=='string' and id~='' and type(rule)=='function' and not rules[id],'Invalid or duplicate vehicle speed rule')
 rules[id]=rule
 return function()if rules[id]==rule then rules[id]=nil end end
end
function Limits.resolve(context)
 local limit
 for _,rule in pairs(rules) do
  local value=rule(context)
  assert(value==nil or positive(value),'Vehicle speed rules must return a positive finite cap or nil')
  if value then limit=limit and math.min(limit,value) or value end
 end
 return limit
end
local function matches(vehicle,state)
 return yes(DoesEntityExist(vehicle)) and yes(IsEntityAVehicle(vehicle)) and GetEntityModel(vehicle)==state.model
  and NetworkGetNetworkIdFromEntity(vehicle)==state.networkId
end
local function controlled(vehicle)
 return not yes(NetworkGetEntityIsNetworked(vehicle)) or yes(NetworkHasControlOfEntity(vehicle))
end
-- Presentation reads the same resolved rule result; it must not resample terrain
-- or mistake the gradual transition ceiling for the eventual restriction.
function Limits.status(vehicle)
 local state=applied[vehicle]
 if not state or not matches(vehicle,state) or not controlled(vehicle)
  or not state.target or not positive(state.base) or state.target>=state.base then return nil end
 return {percent=math.max(1,math.floor((1-state.target/state.base)*100+0.5)),limitKmh=math.floor(state.target*3.6+0.5)}
end
local function guarded(vehicle,callback,...)
 local ok,result=pcall(callback,vehicle,...)
 if ok then failures[vehicle]=nil
 else
  local message=tostring(result)
  if failures[vehicle]~=message then Volia.Logger.error(('Vehicle speed limit [%s]: %s'):format(vehicle,message)) end
  failures[vehicle]=message
 end
 return ok,result
end
local function reset(vehicle,state)
 if matches(vehicle,state) and controlled(vehicle) then SetVehicleMaxSpeed(vehicle,0.0) end
end
local function clear()
 tracked={};lastDiscovery=nil
 for vehicle,state in pairs(applied) do
  if guarded(vehicle,reset,state) then applied[vehicle]=nil end
 end
end
local function reconcile(vehicle,now)
  if yes(DoesEntityExist(vehicle)) and yes(IsEntityAVehicle(vehicle)) and controlled(vehicle) then
   local model=GetEntityModel(vehicle)
   if yes(IsThisModelACar(model)) or yes(IsThisModelABike(model)) or yes(IsThisModelAQuadbike(model)) then
    local networkId=NetworkGetNetworkIdFromEntity(vehicle)
    -- Estimated maximum includes tuning and is independent of our previous cap.
    local base=GetVehicleEstimatedMaxSpeed(vehicle)
    local limit=positive(base) and Limits.resolve({vehicle=vehicle,model=model,baseSpeed=base}) or nil
    local previous=applied[vehicle]
    local same=previous and previous.model==model and previous.networkId==networkId
    local value=limit or 0.0
    if limit then
     local speed=GetEntitySpeed(vehicle)
     assert(type(speed)=='number' and speed==speed and speed>=0 and speed<math.huge,'Invalid vehicle speed')
     -- Begin at actual speed, then lower the ceiling with elapsed time. Braking
     -- can reach the target sooner; never force velocity or raise a cap to chase speed.
     local start,seconds=math.max(limit,speed),0
     if same and previous.limit>0 then
      start=math.min(start,previous.limit)
      -- A stalled client must not apply seconds of accumulated braking at once.
      seconds=math.min(Volia.Clock.elapsed(previous.at,now),sampleInterval)/1000
     end
     value=math.max(limit,start-Limits.deceleration*seconds)
    end
    if not same or previous.limit~=value then
     SetVehicleMaxSpeed(vehicle,value)
    end
    applied[vehicle]={model=model,networkId=networkId,limit=value,at=now,target=limit,base=base}
    return true
   end
  end
end
function Limits.update(forceDiscovery)
 if stopped then return end
 if not Volia.UI.isScreenActive('game') then clear();return end
 local now=GetGameTimer()
 if forceDiscovery or not lastDiscovery or Volia.Clock.elapsed(lastDiscovery,now)>=discoveryInterval then
  lastDiscovery=now
  for _,vehicle in ipairs(GetGamePool('CVehicle'))do
   local ok,owned=pcall(controlled,vehicle)
   if not ok or owned then tracked[vehicle]=true end
  end
 end
 -- A new local ride is reconciled immediately; discovery also retains locally
 -- owned NPC/pushed vehicles and ownership migrations outside this vehicle.
 local current=GetVehiclePedIsIn(PlayerPedId(),false)
 if current~=0 then tracked[current]=true end
 local seen={}
 for vehicle in pairs(tracked)do
  local ok,eligible=guarded(vehicle,reconcile,now)
  seen[vehicle]=not ok or eligible
  if ok and not eligible then tracked[vehicle]=nil end
 end
 for vehicle,state in pairs(applied) do
  if not seen[vehicle] then
   if guarded(vehicle,reset,state) then applied[vehicle]=nil end
  end
 end
 for vehicle in pairs(failures) do if not seen[vehicle] and not applied[vehicle] then failures[vehicle]=nil end end
end
CreateThread(function()
 while not stopped do Limits.update();Wait(sampleInterval) end
end)
AddEventHandler('volia:player:character:loading',clear)
AddEventHandler('volia:ui:screen:applied',function(screen)if not screen or screen.id~='game' then clear() end end)
AddEventHandler('onClientResourceStop',function(resource)
 if resource==GetCurrentResourceName() then stopped=true;clear() end
end)
