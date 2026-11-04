local Offroad=Volia.Vehicle.Offroad
local models={}
for name,profile in pairs(Offroad.modelProfiles) do
 assert(Offroad.profiles[profile],'Invalid offroad model profile')
 models[GetHashKey(name)]=profile
end
local function yes(value)return value==true or value==1 end
function Offroad.profile(vehicle,model)
 return models[model] or (yes(IsThisModelAQuadbike(model)) and 'offroad')
  or Offroad.classProfiles[GetVehicleClass(vehicle)] or 'road'
end
function Offroad.sample(vehicle)
 local surfaces={}
 if yes(IsEntityInAir(vehicle)) then return surfaces end
 local count=GetVehicleNumberOfWheels(vehicle)
 if type(count)~='number' or count<=0 or count%1~=0 then return surfaces end
 for index=0,count-1 do
  local compression=GetVehicleWheelSuspensionCompression(vehicle,index)
  -- Fully extended suspension means no contact; its previous material is stale.
  if type(compression)=='number' and compression>0 and compression<math.huge then
   local material=GetVehicleWheelSurfaceMaterial(vehicle,index)
   if type(material)=='number' and material>=0 and material%1==0 then surfaces[#surfaces+1]=material end
  end
 end
 return surfaces
end
-- Brief loss of all wheel contacts on bumps must not restart the gradual limiter.
local contacts,lastCleanup={},nil
local contactGraceMs=1000
Volia.Vehicle.SpeedLimits.register('offroad',function(context)
 local surfaces=Offroad.sample(context.vehicle)
 local now=GetGameTimer()
 local networkId=NetworkGetNetworkIdFromEntity(context.vehicle)
 local previous=contacts[context.vehicle]
 if #surfaces>0 then
  contacts[context.vehicle]={model=context.model,networkId=networkId,at=now,surfaces=surfaces}
 elseif previous and previous.model==context.model and previous.networkId==networkId
  and Volia.Clock.elapsed(previous.at,now)<=contactGraceMs then
  surfaces=previous.surfaces
 end
 -- Expire contact history independently of pool handles/ownership changes.
 if not lastCleanup or Volia.Clock.elapsed(lastCleanup,now)>=contactGraceMs then
  lastCleanup=now
  for vehicle,entry in pairs(contacts) do
   if Volia.Clock.elapsed(entry.at,now)>contactGraceMs then contacts[vehicle]=nil end
  end
 end
 return Offroad.speedLimit(context.baseSpeed,Offroad.profile(context.vehicle,context.model),surfaces)
end)
AddEventHandler('volia:player:character:loading',function()contacts={}end)
