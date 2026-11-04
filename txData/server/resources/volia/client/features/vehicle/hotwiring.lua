local Vehicle, UI, Menus = Volia.Vehicle, Volia.UI, Volia.ContextMenus
local Hotwiring = Vehicle.Hotwiring
local active, stopped = nil, false
local function yes(value) return value == true or value == 1 end
function Hotwiring.available(vehicle, session)
 local ped=PlayerPedId()
 if stopped or (active and active~=session) or not vehicle or vehicle==0 or not UI.isScreenActive('game')
  or not yes(DoesEntityExist(vehicle)) or not yes(IsEntityAVehicle(vehicle)) or not yes(IsThisModelACar(GetEntityModel(vehicle)))
  or GetVehiclePedIsIn(ped,false)~=vehicle or GetPedInVehicleSeat(vehicle,-1)~=ped
  or not Volia.Animations.isAvailable(ped,{allowVehicle=true}) or not Volia.Player.Actions.allows('vehicle:hotwire') then return false end
 if session and session.completing then return true end
 local running=GetIsVehicleEngineRunning(vehicle)
 return (running==false or running==0) and Vehicle.Engine.isReady(vehicle)
end
local function valid(session)
 return active==session and PlayerPedId()==session.ped and Hotwiring.available(session.vehicle,session)
  and GetEntityModel(session.vehicle)==session.model and NetworkGetNetworkIdFromEntity(session.vehicle)==session.networkId
end
local function notify(message)
 UI.send({type='ui:notification',payload={type='error',title='Транспорт',message=message}})
end
local function cancelServer(id)
 UI.requestServer('vehicle-hotwire-cancel', {sessionId=id}, function() end)
end
local function finish(session, cancel, message)
 if active ~= session then return end
 active = nil
 if session.deadline then ClearTimeout(session.deadline) end
 if session.game then pcall(Volia.Minigames.cancel, session.game) end
 if session.scope then pcall(session.scope.release, session.scope) end
 if session.releaseInput then pcall(session.releaseInput) end
 if cancel and session.serverId then pcall(cancelServer, session.serverId) end
 if session.reply then session.reply({ok=false,cancelled=true}) end
 if message then notify(message) end
end
local function run(session)
 local started = GetGameTimer()
 while active == session and not UI.isGameplayInputAvailable() and Volia.Clock.elapsed(started) < 2000 do Wait(0) end
 if not valid(session) or not UI.isGameplayInputAvailable() then return finish(session, true) end
 session.token = {}
 session.releaseInput = UI.acquireGameplayInput(session.token)
 if not session.releaseInput then return finish(session, true) end
 session.scope = Volia.Animations.acquire(session.ped, 'vehicle-hotwire', function() finish(session, true) end)
 if not session.scope then return finish(session, true) end
 if not session.scope:load('dict', Hotwiring.dictionary, function()
  if not valid(session) or not UI.isGameplayInputAvailable(session.token) then finish(session, true);return false end
  UI.blockGameplayControlsWithCamera()
  if yes(IsDisabledControlJustPressed(0, 200)) or yes(IsDisabledControlJustPressed(0, 322)) then UI.consumePausePress();finish(session, true);return false end
  if yes(IsDisabledControlJustPressed(0, Vehicle.entryControl)) then UI.consumeGameplayControl(Vehicle.entryControl);finish(session, true);return false end
  return true
 end) then
  return finish(session, true, 'Анімацію злому не завантажено.')
 end
 if not valid(session) then return finish(session, true) end
 if not session.scope:play(Hotwiring.dictionary, Hotwiring.animation, nil, {flags=49,blendIn=4.0,blendOut=4.0}) then
  return finish(session, true, 'Анімація злому недоступна.')
 end
 local config = Hotwiring.minigame
 session.game = Volia.Minigames.start('button-mash', {
  title='Зламати запалювання', description='Швидко натискайте', inputOwner=session.token,
  increment=config.increment, decay=config.decay, timeout=config.timeout,
  holdThreshold=config.holdThreshold, holdDuration=config.holdDuration,
 }, function(outcome)
  if active ~= session then return end
  session.game = nil
  if outcome ~= 'success' or not valid(session) then return finish(session, true) end
  session.completing = true
  UI.requestServer('vehicle-hotwire-finish', {sessionId=session.serverId}, function(result)
   if active ~= session then return end
   if not result.ok or not result.allowed then
    if result.cooldown then Volia.Cooldowns.notifyBlocked() end
    return finish(session, not result.ok, not result.ok and not result.cancelled and (result.error or 'Не вдалося завершити злом.') or nil)
   end
   if not valid(session) then return finish(session,true) end
   -- Stop leaning before GTA plays its ignition animation; keep exclusive input until confirmation.
   session.scope:stopAnimation()
   session.startingEngine=true
   Vehicle.Engine.applyGrant(session.vehicle,result,{inputOwner=session.token,isCurrent=function()return valid(session)end},function(confirmation)
    if active~=session then return end
    finish(session,not confirmation.ok,not confirmation.ok and not confirmation.cancelled and confirmation.error or nil)
   end)
  end)
 end)
 if not session.game then return finish(session, true) end
 while active == session do
  if not valid(session) or not UI.isGameplayInputAvailable(session.token) then return finish(session, true) end
  if not session.startingEngine then session.scope:blockAmbient();session.scope:maintainAnimation() end
  UI.blockGameplayControlsWithCamera()
  if not session.completing and yes(IsDisabledControlJustPressed(0, Vehicle.entryControl)) then
   UI.consumeGameplayControl(Vehicle.entryControl);return finish(session, true)
  end
  if not session.completing and (yes(IsDisabledControlJustPressed(0, 200)) or yes(IsDisabledControlJustPressed(0, 322))) then
   UI.consumePausePress();return finish(session, true)
  end
  Wait(0)
 end
end
Volia.UI.callback('vehicle-hotwire-start', function(data, done)
 local vehicle=GetVehiclePedIsIn(PlayerPedId(),false)
 local networkId=vehicle~=0 and NetworkGetNetworkIdFromEntity(vehicle) or nil
 if not Menus.canAct('vehicle-interior') or type(data)~='table' or data.networkId~=networkId or not Hotwiring.available(vehicle) then
  return done({ok=false,error='Злом запалювання доступний водію заглушеного автомобіля.'})
 end
 local session={ped=PlayerPedId(),vehicle=vehicle,model=GetEntityModel(vehicle),networkId=networkId}
 local replied = false
 session.reply = function(result) if not replied then replied=true;done(result) end end
 active = session
 session.deadline = SetTimeout(10000, function()
  if active == session and not session.serverId then
   session.reply({ok=false,error='Сервер не підтвердив дію.'});finish(session, true)
  end
 end)
 UI.requestServer('vehicle-hotwire-begin', {networkId=session.networkId}, function(result)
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
  session.deadline = SetTimeout(Hotwiring.timeoutMs, function() finish(session, true) end)
  Menus.close()
  session.reply({ok=true})
  CreateThread(function()
   local ok, error = xpcall(function() run(session) end, debug.traceback)
   if not ok then Volia.Logger.error('Vehicle hotwire failed: '..tostring(error));finish(session, true, 'Злом запалювання перервано.') end
  end)
 end)
end)
RegisterNetEvent('volia:vehicle:hotwire:cancelled', function(id)
 if (source==65535 or source=='65535') and active and active.serverId==id then finish(active) end
end)
AddEventHandler('volia:player:character:loading', function() if active then finish(active, true) end end)
AddEventHandler('volia:ui:ready', function() if active then finish(active, true) end end)
AddEventHandler('onClientResourceStop', function(resource)
 if resource ~= GetCurrentResourceName() then return end
 stopped = true
 if active then finish(active, true) end
end)
