-- Native minimap presentation belongs to Map. Gameplay features may override
-- the displayed percentage without changing the ped's technical health.
local Map=Volia.Map
local overrides={}
local loop=false
local stopped=false
local function minimum()
 local result
 for _,value in pairs(overrides)do result=math.min(result or value,value)end
 return result
end
function Map.setHealthOverride(owner,percentage)
 if type(owner)~='string'or #owner==0 or #owner>96 then return false end
 if percentage~=nil and(type(percentage)~='number'or percentage~=percentage or percentage<0 or percentage>100)then return false end
 overrides[owner]=percentage
 if loop or stopped or next(overrides)==nil then return true end
 loop=true
 CreateThread(function()
  while not stopped and next(overrides)~=nil do
   SetHealthHudDisplayValues(math.floor(minimum()),100,false)
   Wait(0)
  end
  if not stopped then
   local ped=PlayerPedId();local maximum=math.max(1,GetEntityMaxHealth(ped)-100)
   SetHealthHudDisplayValues(math.floor(math.max(0,GetEntityHealth(ped)-100)/maximum*100),100,false)
  end
  loop=false
 end)
 return true
end
AddEventHandler('volia:map:health-override',Map.setHealthOverride)
AddEventHandler('onClientResourceStop',function(resource)
 for owner in pairs(overrides)do
  if owner==resource or owner:sub(1,#resource+1)==resource..':'then overrides[owner]=nil end
 end
 if resource==GetCurrentResourceName()then
  local ped=PlayerPedId();SetHealthHudDisplayValues(math.floor(math.max(0,GetEntityHealth(ped)-100)/math.max(1,GetEntityMaxHealth(ped)-100)*100),100,false)
  stopped=true;overrides={}
 end
end)
