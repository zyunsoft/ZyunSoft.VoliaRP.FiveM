local Vehicle, UI, Menus = Volia.Vehicle, Volia.UI, Volia.ContextMenus
local Lockpicking = Vehicle.Lockpicking
local active, stopped, lastOptions = nil, false, ''
local function yes(value) return value == true or value == 1 end
local function doorPoint(vehicle, door, range)
 if not Vehicle.State.hasIntactDoor(vehicle,door) then return end
 local bone = GetEntityBoneIndexByName(vehicle, Lockpicking.doors[door])
 if bone == -1 then return end
 local point, ped = GetWorldPositionOfEntityBone(vehicle, bone), GetEntityCoords(PlayerPedId())
 if (point.x-ped.x)^2+(point.y-ped.y)^2+(point.z-ped.z)^2 <= (range or Lockpicking.doorRange)^2 then return point end
end
local function available(vehicle, session)
 if stopped or (active and active ~= session) or not vehicle or vehicle == 0
  or not UI.isScreenActive('game') or not yes(DoesEntityExist(vehicle)) or not yes(IsEntityAVehicle(vehicle))
  or not yes(IsThisModelACar(GetEntityModel(vehicle))) or GetEntitySpeed(vehicle) > 0.5
  or not Volia.Animations.isAvailable(PlayerPedId(), {requireGrounded=true})
  or not Volia.Player.Actions.allows('vehicle:lockpick')
  or (Volia.Player.Stance and Volia.Player.Stance.isActive())
  or (not session and not yes(HasEntityClearLosToEntity(PlayerPedId(), vehicle, 17))) then return false end
 local a,b=GetEntityCoords(PlayerPedId()),GetEntityCoords(vehicle)
 if (a.x-b.x)^2+(a.y-b.y)^2+(a.z-b.z)^2>Lockpicking.maximumDistance^2 then return false end
 local status = GetVehicleDoorLockStatus(vehicle)
 return type(status) == 'number' and status >= 2
end
function Lockpicking.options(vehicle)
 if not vehicle or vehicle == 0 or not yes(DoesEntityExist(vehicle)) then return nil end
 local networkId = NetworkGetNetworkIdFromEntity(vehicle)
 if not networkId or networkId < 1 then return nil end
 local options = {networkId=networkId, available=false}
 if available(vehicle) then
  local closest
  local ped = GetEntityCoords(PlayerPedId())
  for door in pairs(Lockpicking.doors) do
   local point = doorPoint(vehicle, door, Lockpicking.approachRange)
   local distance = point and (point.x-ped.x)^2+(point.y-ped.y)^2+(point.z-ped.z)^2
   if distance and (not closest or distance < closest) then closest=distance;options.available=true;options.door=door end
  end
 end
 return options
end
local function valid(session)
 return active == session and PlayerPedId() == session.ped and available(session.vehicle, session)
  and GetEntityModel(session.vehicle) == session.model
  and NetworkGetNetworkIdFromEntity(session.vehicle) == session.networkId
  and doorPoint(session.vehicle, session.door, session.approaching and Lockpicking.approachRange or 2.5) ~= nil
  and (not session.positioned or (function()
   local p=GetEntityCoords(session.ped);local target=GetEntryPositionOfDoor(session.vehicle,session.door)
   return (p.x-target.x)^2+(p.y-target.y)^2<=1.0 and math.abs(p.z-target.z)<1.2
  end)())
end
local function notify(message)
 UI.send({type='ui:notification',payload={type='error',title='Транспорт',message=message}})
end
local function cancelServer(id)
 UI.requestServer('vehicle-lockpick-cancel', {sessionId=id}, function() end)
end
local function finish(session, cancel, message)
 if active ~= session then return end
 active = nil
 if session.deadline then ClearTimeout(session.deadline) end
 if session.game then pcall(Volia.Minigames.cancel, session.game) end
 if session.approaching and PlayerPedId()==session.ped then pcall(ClearPedTasks,session.ped) end
 if session.scope then pcall(session.scope.release, session.scope) end
 if session.releaseInput then pcall(session.releaseInput) end
 if cancel and session.serverId then pcall(cancelServer, session.serverId) end
 if session.reply then session.reply({ok=false,cancelled=true}) end
 if message then notify(message) end
end
local function run(session)
 local started = GetGameTimer()
 while active == session and not UI.isGameplayInputAvailable() and Volia.Clock.elapsed(started) < 2000 do Wait(0) end
 session.approaching=true
 if not valid(session) or not UI.isGameplayInputAvailable() then return finish(session, true) end
 session.token = {}
 session.releaseInput = UI.acquireGameplayInput(session.token)
 if not session.releaseInput then return finish(session, true) end
 session.scope = Volia.Animations.acquire(session.ped, 'vehicle-lockpick', function() finish(session, true) end)
 if not session.scope then return finish(session, true) end
 if not session.scope:load('dict', Lockpicking.dictionary, function()
  if not valid(session) or not UI.isGameplayInputAvailable(session.token) then finish(session, true);return false end
  UI.blockGameplayControlsWithCamera()
  if yes(IsDisabledControlJustPressed(0, 200)) or yes(IsDisabledControlJustPressed(0, 322)) then UI.consumePausePress();finish(session, true);return false end
  if yes(IsDisabledControlJustPressed(0, Vehicle.entryControl)) then UI.consumeGameplayControl(Vehicle.entryControl);finish(session, true);return false end
  return true
 end) then
  return finish(session, true, 'Анімацію злому не завантажено.')
 end
 if not valid(session) then return finish(session, true) end
 local point=GetEntryPositionOfDoor(session.vehicle,session.door)
 local door=doorPoint(session.vehicle,session.door,Lockpicking.approachRange)
 if not door then return finish(session,true) end
 local heading=Vehicle.Parts.facingHeading(session.ped,session.vehicle,session.door,point)
 if not heading then return finish(session,true)end
 session.approaching=true
 TaskFollowNavMeshToCoord(session.ped,point.x,point.y,point.z,1.0,Lockpicking.approachTimeoutMs,0.25,0,heading)
 local function alive()
  if not valid(session) or not UI.isGameplayInputAvailable(session.token) then finish(session,true);return false end
  UI.blockGameplayControlsWithCamera()
  if yes(IsDisabledControlJustPressed(0,200)) or yes(IsDisabledControlJustPressed(0,322)) then UI.consumePausePress();finish(session,true);return false end
  if yes(IsDisabledControlJustPressed(0,Vehicle.entryControl)) then UI.consumeGameplayControl(Vehicle.entryControl);finish(session,true);return false end
  return true
 end
 local approachedAt=GetGameTimer()
 while alive()do
  local position=GetEntityCoords(session.ped)
  if (position.x-point.x)^2+(position.y-point.y)^2<=0.45^2 and math.abs(position.z-point.z)<1.0 then break end
  if Volia.Clock.elapsed(approachedAt)>=Lockpicking.approachTimeoutMs then
   return finish(session,true,'Не вдалося підійти до замка дверей.')
  end
  Wait(0)
 end
 if not alive()then return end
 ClearPedTasks(session.ped)
 heading=Vehicle.Parts.face(session.ped,session.vehicle,session.door,alive,Lockpicking.headingTimeoutMs)
 if not heading then return finish(session,true,'Не вдалося повернутися до замка дверей.')end
 ClearPedTasks(session.ped)
 session.approaching=false
 session.positioned=true
 SetEntityHeading(session.ped,heading)
 -- AF_LOOPING | AF_UPPERBODY: the entry clip's full-body root turn must not
 -- rotate or move the ped on every repetition while the minigame is active.
 if not session.scope:play(Lockpicking.dictionary, Lockpicking.animation[session.door], nil, {flags=17,blendIn=4.0,blendOut=4.0}) then
  return finish(session, true, 'Анімація злому недоступна.')
 end
 local config = Lockpicking.minigame
 session.game = Volia.Minigames.start('button-mash', {
  title='Зламати замок', description='Швидко натискайте', inputOwner=session.token,
  increment=config.increment, decay=config.decay, timeout=config.timeout,
  holdThreshold=config.holdThreshold, holdDuration=config.holdDuration,
 }, function(outcome)
  if active ~= session then return end
  session.game = nil
  if outcome ~= 'success' or not valid(session) then return finish(session, true) end
  session.completing = true
  UI.requestServer('vehicle-lockpick-finish', {sessionId=session.serverId}, function(result)
   if active ~= session then return end
   local error = not result.ok and not result.cancelled and (result.error or 'Не вдалося завершити злом.') or nil
   -- The authoritative RP outcome owns feedback for a failed roll, including hidden RP settings.
   finish(session, not result.ok, error)
  end)
 end)
 if not session.game then return finish(session, true) end
 while active == session do
  if (not session.completing and not valid(session)) or not UI.isGameplayInputAvailable(session.token) then return finish(session, true) end
  session.scope:blockAmbient();session.scope:maintainAnimation()
  if not session.completing then Vehicle.Parts.maintainFacing(session.ped,session.vehicle,session.door)end
  UI.blockGameplayControlsWithCamera()
  if yes(IsDisabledControlJustPressed(0, Vehicle.entryControl)) then
   UI.consumeGameplayControl(Vehicle.entryControl);return finish(session, true)
  end
  if yes(IsDisabledControlJustPressed(0, 200)) or yes(IsDisabledControlJustPressed(0, 322)) then
   UI.consumePausePress();return finish(session, true)
  end
  Wait(0)
 end
end
Volia.UI.callback('vehicle-lockpick-start', function(data, done)
 local vehicle = Menus.activeTarget('target-vehicle')
 local options = Lockpicking.options(vehicle)
 if not Menus.canAct('target-vehicle') or type(data) ~= 'table' or not options or not options.available
  or data.networkId ~= options.networkId then return done({ok=false,error='Підійдіть до дверей замкненого автомобіля.'}) end
 local session = {ped=PlayerPedId(),vehicle=vehicle,model=GetEntityModel(vehicle),networkId=options.networkId,door=options.door}
 local replied = false
 session.reply = function(result) if not replied then replied=true;done(result) end end
 active = session
 session.deadline = SetTimeout(10000, function()
  if active == session and not session.serverId then
   session.reply({ok=false,error='Сервер не підтвердив дію.'});finish(session, true)
  end
 end)
 UI.requestServer('vehicle-lockpick-begin', {networkId=session.networkId,door=session.door}, function(result)
  if active ~= session then
   if result.ok and result.sessionId then cancelServer(result.sessionId) end
   return
  end
  ClearTimeout(session.deadline)
  if result.cooldown then
   Volia.Cooldowns.notifyBlocked();session.reply({ok=true,cooldown=true});return finish(session)
  end
  if not result.ok or type(result.sessionId) ~= 'string' then session.reply(result);return finish(session) end
  session.serverId = result.sessionId
  session.deadline = SetTimeout(Lockpicking.timeoutMs, function() finish(session, true) end)
  session.reply({ok=true})
  CreateThread(function()
   local ok, error = xpcall(function() run(session) end, debug.traceback)
   if not ok then Volia.Logger.error('Vehicle lockpick failed: '..tostring(error));finish(session, true, 'Злом замка перервано.') end
  end)
 end)
end)
CreateThread(function()
 while not stopped do
  local vehicle = Menus.activeTarget('target-vehicle')
  local options = vehicle and Lockpicking.options(vehicle) or nil
  local signature = options and ('%s:%s:%s'):format(options.networkId,tostring(options.available),tostring(options.door)) or ''
  if signature ~= lastOptions then
   lastOptions = signature;UI.send({type='ui:vehicle-lockpick-options',payload=options or {available=false}})
  end
  Wait(250)
 end
end)
RegisterNetEvent('volia:vehicle:lockpick:cancelled', function(id)
 if (source==65535 or source=='65535') and active and active.serverId==id then finish(active) end
end)
AddEventHandler('volia:player:character:loading', function() if active then finish(active, true) end end)
AddEventHandler('volia:ui:ready', function() if active then finish(active, true) end end)
AddEventHandler('onClientResourceStop', function(resource)
 if resource ~= GetCurrentResourceName() then return end
 stopped = true
 if active then finish(active, true) end
end)
