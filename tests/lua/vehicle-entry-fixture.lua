local Runtime = dofile('tests/lua/runtime.lua')
return function()
 local r = Runtime.new()
 local e, s = r.env, {held=false, pressed=false, released=false, trying=0, occupied=0, screen=true, x=0, seats={}, tasks=0, requests=0, captures=0, cancelled=0, locked=false}
 local noop=function() end
 e.Volia.UI={isGameplayControlConsumed=function() return s.consumed or false end,isScreenActive=function() return s.screen end,isGameplayInputAvailable=function() return s.screen end,
  send=function(m) r.sent[#r.sent+1]=m end, callback=function(n,f) r.callbacks[n]=f end,registerOverlayGuard=noop,
  requestServer=function(name,data,cb) if name=='vehicle-enter-confirm' then s.confirmation=data; cb(s.confirmResult or {ok=true,reported=true});return end;assert(name=='vehicle-enter-request'); s.requests=s.requests+1;s.request=data;s.response=cb end}
 e.Volia.Targeting={getTarget=function() return {providerId='vehicle',entity=10} end}
 e.PlayerPedId=function() return 1 end
 e.PlayerId=function() return 0 end
 e.DoesEntityExist=function(entity) return entity==1 or entity==10 end
 e.IsEntityUpsidedown=function() return s.upsideDown or false end
 e.IsEntityAVehicle=function(entity) return entity==10 end
 e.GetVehiclePedIsIn=function() return s.occupied end
 e.GetVehiclePedIsTryingToEnter=function() return s.trying end
 e.IsEntityDead=function() return false end
 e.IsPedRagdoll=function() return false end
 e.IsPedGettingIntoAVehicle=function() return s.getting or false end
 e.GetIsDoorValid=function(_,door)return door>=0 and door<=3 end
 e.IsVehicleDoorDamaged=function(_,door)return s.missingDoor==door end
 e.GetVehicleDoorLockStatus=function() return s.lockStatus or 1 end
 e.IsPauseMenuActive=function() return false end
 e.SetPedConfigFlag=function(_,flag,value) assert(flag==184 and value);s.shuffleBlocked=true end
 e.GetEntityModel=function() return s.model or 7 end
 e.GetVehicleModelNumberOfSeats=function() return 4 end
 e.GetVehicleMaxNumberOfPassengers=function() return s.passengers or 3 end
 e.IsThisModelACar=function() return not s.nonCar end
 e.GetPedInVehicleSeat=function(_,seat)
  if s.seats[seat] then return s.seats[seat]==true and 99 or s.seats[seat] end
  return s.occupied==10 and not s.notSeated and seat==(s.placementSeat or s.taskSeat) and 1 or 0
 end
 e.GetEntityCoords=function(entity) return {x=entity==1 and s.x or 0,y=entity==1 and (s.y or 0) or 0,z=0} end
 e.GetEntityBoneIndexByName=function(_,name)return s.bones and s.bones[name] or -1 end
 e.GetWorldPositionOfEntityBone=function(_,bone)return assert(s.bonePositions[bone])end
 e.GetEntryPositionOfDoor=function(_,door)return s.entryPoints and s.entryPoints[door] end
 e.GetOffsetFromEntityInWorldCoords=function(_,x,y,z)return {x=x,y=y,z=z}end
 e.GetOffsetFromEntityGivenWorldCoords=function(_,x,y,z) return {x=x,y=y,z=z} end
 e.GetModelDimensions=function() return {x=-1,y=-2,z=-1},{x=1,y=2,z=1} end
 e.IsVehicleSeatFree=function(_,seat) return not s.seats[seat] end
 e.NetworkGetNetworkIdFromEntity=function() return 9 end
 e.DisableControlAction=noop
 e.IsDisabledControlJustPressed=function() local v=s.pressed;s.pressed=false;return v end
 e.IsDisabledControlJustReleased=function() local v=s.released;s.released=false;return v end
 e.IsDisabledControlPressed=function() return s.held end
 e.GetVehicleDoorsLockedForPlayer=function() return s.locked end
 e.SetVehicleDoorsLockedForPlayer=function(_,_,v) s.locked=v end
 e.ClearPedTasks=function() s.trying=0;s.getting=false;s.softClears=(s.softClears or 0)+1 end
 e.ClearPedTasksImmediately=function() s.trying=0;s.getting=false;s.hardClears=(s.hardClears or 0)+1 end
 e.TaskEnterVehicle=function(_,vehicle,_,seat,_,flag)
  if s.taskFails then error('task failed') end
  s.tasks=s.tasks+1;s.trying=vehicle;s.taskSeat=seat;s.taskFlag=flag
  assert(flag==1, "Direct placement must not retry GTA entry tasks")
 end
 e.SetPedIntoVehicle=function(_,vehicle,seat)
  s.placements=(s.placements or 0)+1;s.placementSeat=seat
  if not s.warpFails then s.occupied=vehicle;s.trying=0;s.getting=false;s.notSeated=false end
 end
 r.load('shared/core/cooldowns.lua');r.load('client/core/cooldowns.lua');r.load('shared/player/vehicle.lua')
 e.Volia.Vehicle.Engine={captureEntry=function() s.captures=s.captures+1 end,cancelEntry=function() s.cancelled=s.cancelled+1 end}
 r.load('client/core/ui/control-labels.lua')
 r.load('client/core/context-menu/registry.lua');r.load('client/features/vehicle/seats.lua');dofile('tests/lua/vehicle-state-fixture.lua')(r,'client');r.load('client/features/vehicle/entry.lua')
 function s.tap() s.held=true;s.pressed=true;r.advance(1);s.held=false;s.released=true;r.advance(1) end
 function s.reply(result) assert(s.response);s.response(result) end
 r.advance(1)
 return r,e,s
end
