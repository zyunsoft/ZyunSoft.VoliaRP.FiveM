-- Damage-source evidence is captured when observed, never resolved from a later owner.
local I=Volia.Player.Injuries
local drivers={}
local retentionMs=15000
local function exists(entity)return entity and entity~=0 and DoesEntityExist(entity)end
function I.trackDrivers(players)
 for _,source in ipairs(players or GetPlayers())do
  local actor=I.actor(tonumber(source))
  if actor then
   local vehicle=GetVehiclePedIsIn(actor.ped,false)
   if exists(vehicle) and GetPedInVehicleSeat(vehicle,-1)==actor.ped then
    drivers[vehicle]={netId=NetworkGetNetworkIdFromEntity(vehicle),model=GetEntityModel(vehicle),bucket=actor.bucket,
     at=GetGameTimer(),attacker=I.History.captureAttacker(actor.player,actor.character)}
   end
  end
 end
 for entity,value in pairs(drivers)do
  if not exists(entity)or GetEntityModel(entity)~=value.model or NetworkGetNetworkIdFromEntity(entity)~=value.netId
   or Volia.Clock.elapsed(value.at)>retentionMs then drivers[entity]=nil end
 end
end
function I.damageSource(actor,netId)
 if type(netId)~='number'or netId%1~=0 or netId<=0 then return end
 local entity=NetworkGetEntityFromNetworkId(netId)
 if entity==actor.ped or not exists(entity) or GetEntityRoutingBucket(entity)~=actor.bucket then return end
 local kind=GetEntityType(entity)
 local a,b=GetEntityCoords(actor.ped),GetEntityCoords(entity)
 local range=kind==1 and 1000 or 15
 if (a.x-b.x)^2+(a.y-b.y)^2+(a.z-b.z)^2>range^2 then return end
 if kind==2 then
  local previous=drivers[entity]
  if previous and (previous.model~=GetEntityModel(entity)or previous.netId~=netId or previous.bucket~=actor.bucket
   or Volia.Clock.elapsed(previous.at)>retentionMs)then previous=nil end
  local driver=GetPedInVehicleSeat(entity,-1)
  local identity
  for _,source in ipairs(GetPlayers())do
   local current=I.actor(tonumber(source))
   if current and current.ped==driver and current.bucket==actor.bucket then identity=I.History.captureAttacker(current.player,current.character);break end
  end
  local maneuvers=Volia.Vehicle.ManeuversServer
  local pusher,character
  if maneuvers and maneuvers.getPusher then pusher,character=maneuvers.getPusher(entity)end
  local pushedBy=pusher and I.History.captureAttacker(pusher,character)
  return {category='vehicle',attacker=pushedBy or identity or previous and previous.attacker,
   sourceLabel=Volia.Vehicle.typeText(nil,GetVehicleType(entity)).label,vehicleModel=GetEntityModel(entity),vehicleNetworkId=netId,
   attribution=pushedBy and 'vehicle-pusher' or identity and 'current-driver' or previous and 'recent-driver' or 'unknown-driver'}
 elseif kind==1 then
  for _,source in ipairs(GetPlayers())do
   local current=I.actor(tonumber(source))
   if current and current.ped==entity and current.bucket==actor.bucket then
    return {attacker=I.History.captureAttacker(current.player,current.character),attribution='owner-observed-ped'}
   end
  end
 end
end
AddEventHandler('onResourceStop',function(resource)if resource==GetCurrentResourceName()then drivers={}end end)

AddEventHandler('entityRemoved',function(entity)drivers[entity]=nil end)
