local Alarm=Volia.Vehicle.Alarm
local active,sequence={},0
function Alarm.trigger(entity,context)
 if not DoesEntityExist(entity) or GetEntityType(entity)~=2 then return false end
 sequence=sequence+1
 local value={id=('%s:%s'):format(os.time(),sequence),expiresAt=os.time()+Alarm.durationSeconds}
 active[entity]=value
 Volia.Vehicle.State.set(entity,'alarm',value)
 -- Server-only domain event. Future owner notifications subscribe here.
 TriggerEvent('volia:vehicle:alarm:triggered',entity,context or{},value.id)
 SetTimeout(Alarm.durationSeconds*1000,function()
  if active[entity]~=value then return end
  active[entity]=nil
  if DoesEntityExist(entity) then
   local current=Volia.Vehicle.State.get(entity,'alarm')
   if type(current)=='table' and current.id==value.id then Volia.Vehicle.State.set(entity,'alarm',nil)end
  end
 end)
 return true
end
function Alarm.stop(entity)
 active[entity]=nil
 if not DoesEntityExist(entity) or GetEntityType(entity)~=2 then return false end
 Volia.Vehicle.State.set(entity,'alarm',nil)
 return true
end
-- A resource restart does not switch off a vehicle alarm. Clients use its absolute
-- expiry; persisted/service snapshots omit expired alarms.
