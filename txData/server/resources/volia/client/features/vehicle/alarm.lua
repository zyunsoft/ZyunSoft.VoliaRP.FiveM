local Alarm=Volia.Vehicle.Alarm
local Registry=Volia.Vehicle.Registry
local Cache=Volia.Vehicle.State.Cache
local applied,stopped={},false
local function yes(value)return value==true or value==1 end
local function apply(vehicle,value,changed)
 if vehicle==0 or not yes(DoesEntityExist(vehicle)) or not yes(IsEntityAVehicle(vehicle)) then return end
 local previous=applied[vehicle]
 local model,networkId=GetEntityModel(vehicle),NetworkGetNetworkIdFromEntity(vehicle)
 if previous and (previous.model~=model or previous.networkId~=networkId)then applied[vehicle]=nil;previous=nil end
 local remaining=type(value)=='table' and type(value.id)=='string'and type(value.expiresAt)=='number'
  and math.min(Alarm.durationSeconds,value.expiresAt-GetCloudTimeAsInt()) or 0
 if remaining<=0 then
  if previous or (changed and value==nil) then
   if yes(NetworkHasControlOfEntity(vehicle)) then
    SetVehicleAlarmTimeLeft(vehicle,0)
    applied[vehicle]=nil
   else
    -- Keep the pending stop until this client can apply it. A subsequent alarm
    -- token supersedes this marker; unrelated ambient alarms remain untouched.
    applied[vehicle]={model=model,networkId=networkId,owner=false}
   end
  end
  return
 end
 -- The current network owner drives GTA's replicated alarm. Streaming and
 -- ownership migration resume only the remaining interval, never a new 30 seconds.
 if not yes(NetworkHasControlOfEntity(vehicle))then
  if previous then previous.owner=false end
  return
 end
 if not previous or previous.id~=value.id or not previous.owner then
  SetVehicleAlarm(vehicle,true)
  StartVehicleAlarm(vehicle)
  SetVehicleAlarmTimeLeft(vehicle,math.floor(remaining*1000))
  applied[vehicle]={id=value.id,model=model,networkId=networkId,owner=true}
 end
end
local subscription=AddStateBagChangeHandler(Alarm.stateKey,nil,function(bag,_,value)
 if not stopped then apply(GetEntityFromStateBagName(bag),value,true)end
end)
CreateThread(function()
 while not stopped do
  local seen={}
  local processed,started=0,GetGameTimer()
  for _,record in ipairs(Registry.list())do
   local vehicle=record.entity
   if yes(NetworkGetEntityIsNetworked(vehicle))then
    seen[vehicle]=true
    local value=Cache.read(vehicle,'alarm')
    if value~=nil or applied[vehicle]then apply(vehicle,value)end
   end
   processed=processed+1
   if processed>=16 or Volia.Clock.elapsed(started)>=2 then Wait(0);processed=0;started=GetGameTimer()end
  end
  for vehicle in pairs(applied)do if not seen[vehicle]then applied[vehicle]=nil end end
  Wait(500)
 end
end)
AddEventHandler('onClientResourceStop',function(resource)
 if resource~=GetCurrentResourceName()then return end
 stopped=true;RemoveStateBagChangeHandler(subscription)
 for vehicle,entry in pairs(applied)do
  if yes(DoesEntityExist(vehicle))and GetEntityModel(vehicle)==entry.model and NetworkGetNetworkIdFromEntity(vehicle)==entry.networkId
   and yes(NetworkHasControlOfEntity(vehicle))then SetVehicleAlarmTimeLeft(vehicle,0)end
 end
 applied={}
end)
