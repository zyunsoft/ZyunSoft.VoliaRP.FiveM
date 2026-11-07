local UI,V=Volia.UI,Volia.Vehicle
local active,pending
local generation=0
local function notify(message)
 UI.send({type='ui:notification',payload={type='error',title='Транспорт',message=message}})
end
Volia.Player.Actions.register('vehicle-repair',function(action)
 return not active or action=='vehicle:repair'
end)
local function yes(value)return value==true or value==1 end
local function valid(session)
 local ped,vehicle=PlayerPedId(),session.vehicle
 return ped==session.ped and UI.isScreenActive('game') and yes(DoesEntityExist(vehicle))
  and GetEntityModel(vehicle)==session.model and NetworkGetNetworkIdFromEntity(vehicle)==session.networkId
  and Volia.Animations.isAvailable(ped,{requireGrounded=true})
  and not yes(IsEntityDead(ped)) and not yes(IsPedInAnyVehicle(ped,false)) and GetEntitySpeed(vehicle)<=0.5
  and #(GetEntityCoords(ped)-GetEntityCoords(vehicle))<=6
  and Volia.Player.Actions.allows('vehicle:repair')
end
local function cancelPending()
 local session=pending;pending=nil
 if session then
  if session.timer then ClearTimeout(session.timer)end
  if session.reply then session.reply({ok=false,cancelled=true})end
 end
end
local function stopPresentation(session)
 local scope,release=session.scope,session.releaseInput
 session.scope,session.releaseInput=nil,nil
 if scope then pcall(scope.release,scope)end
 if release then pcall(release)end
end
local function cancel()
 local session=active;if not session then return end
 active=nil;session.cancelled=true
 if session.finishTimer then ClearTimeout(session.finishTimer);session.finishTimer=nil end
 if session.timer then ClearTimeout(session.timer)end
 if session.game then pcall(Volia.Minigames.cancel,session.game)end
 stopPresentation(session)
 Volia.UI.requestServer('vehicle-repair-cancel',{sessionId=session.id},function()end)
end
local function startPresentation(session)
 session.releaseInput=UI.acquireGameplayInput(session.token,'vehicle:repair')
 if not session.releaseInput then cancel();notify('Не вдалося отримати керування ремонтом.');return false end
 local scope
 scope=Volia.Animations.acquire(session.ped,'vehicle-repair',function()
  if active==session and session.scope==scope then cancel()end
 end)
 session.scope=scope
 if not scope then cancel();notify('Анімація ремонту зараз недоступна.');return false end
 local function alive()
  if active~=session then return false end
  if not valid(session) or not UI.isGameplayInputAvailable(session.token,'vehicle:repair')then cancel();return false end
  UI.blockGameplayControlsWithCamera()
  if yes(IsDisabledControlJustPressed(0,200)) or yes(IsDisabledControlJustPressed(0,322))then
   UI.consumePausePress();cancel();return false
  end
  return true
 end
 if not scope:load('dict','mini@repair',alive)then
  if active==session then cancel();notify('Не вдалося завантажити анімацію ремонту.')end
  return false
 end
 if not alive()then return false end
 local a,b=GetEntityCoords(session.ped),GetEntityCoords(session.vehicle)
 SetEntityHeading(session.ped,GetHeadingFromVector_2d(b.x-a.x,b.y-a.y))
 if not scope:play('mini@repair','fixing_a_ped',nil,{flags=1})then
  cancel();notify('Анімація ремонту недоступна.');return false
 end
 return true
end
Volia.UI.callback('vehicle-repair-start',function(data,done)
 if active or pending or not Volia.ContextMenus.canAct('target-vehicle') or type(data)~='table' or not V.State.integer(data.networkId,1,65535)then return done({ok=false,error='Ремонт недоступний.'})end
 local vehicle=NetworkGetEntityFromNetworkId(math.floor(data.networkId))
 if vehicle==0 or Volia.ContextMenus.activeTarget('target-vehicle')~=vehicle then return done({ok=false,error='Ціль транспорту змінилася.'})end
 local session={vehicle=vehicle,ped=PlayerPedId(),model=GetEntityModel(vehicle),networkId=math.floor(data.networkId),generation=generation,token={}}
 if not valid(session)then return done({ok=false,error='Підійдіть до нерухомого транспорту.'})end
 if not Volia.Cooldowns.tryAction('vehicle:repair',V.actionCooldownMilliseconds)then return done({ok=false,cooldown=true})end
 local replied=false
 local function reply(value)if not replied then replied=true;done(value)end end
 session.reply=reply;pending=session
 session.timer=SetTimeout(10000,function()
  if pending==session then pending=nil;reply({ok=false,error='Сервер не підтвердив початок ремонту. Спробуйте ще раз.'})end
 end)
 Volia.UI.requestServer('vehicle-repair-begin',{networkId=session.networkId},function(result)
  if pending~=session then
   if result.ok and type(result.sessionId)=='string' and result.sessionId~='' then Volia.UI.requestServer('vehicle-repair-cancel',{sessionId=result.sessionId},function()end)end
   return reply({ok=false,cancelled=true})
  end
  pending=nil;ClearTimeout(session.timer);session.timer=nil
  if not result.ok or result.cooldown then return reply(result)end
  if type(result.sessionId)~='string' or result.sessionId=='' then return reply({ok=false,error='Сервер не повернув сесію ремонту.'})end
  session.id=result.sessionId
  if not valid(session) or Volia.ContextMenus.activeTarget('target-vehicle')~=vehicle then
   Volia.UI.requestServer('vehicle-repair-cancel',{sessionId=session.id},function()end)
   return reply({ok=false,cancelled=true})
  end
  Volia.ContextMenus.close();active=session
  reply({ok=true})
  CreateThread(function()
   local ok,failure=xpcall(function()
   local start=GetGameTimer()
   while active==session and not UI.isGameplayInputAvailable(session.token,'vehicle:repair') and Volia.Clock.elapsed(start)<2000 do Wait(0)end
   if active~=session then return end
   if not valid(session) or not UI.isGameplayInputAvailable(session.token,'vehicle:repair')then
    cancel();UI.send({type='ui:notification',payload={type='error',title='Транспорт',message='Не вдалося передати керування ремонту.'}});return
   end
   if not startPresentation(session)then return end
   session.game=Volia.Minigames.start('timed-action',{title='Ремонт транспорту',durationMs=4000,inputOwner=session.token,inputAction='vehicle:repair'},function(status)
    if active~=session then return end
    session.game=nil
    stopPresentation(session)
    if status~='success' or not valid(session)then return cancel()end
    -- Final feedback may arrive after the authoritative ended event released input.
    session.finishTimer=SetTimeout(10000,function()
     if active==session then cancel();notify('Сервер не підтвердив завершення ремонту. Перевірте стан транспорту.')end
    end)
    Volia.UI.requestServer('vehicle-repair-finish',{sessionId=session.id},function(result)
     if session.finishTimer then ClearTimeout(session.finishTimer);session.finishTimer=nil end
     if active==session then active=nil end
     if not session.cancelled and session.generation==generation and PlayerPedId()==session.ped and UI.isScreenActive('game')
      and not result.ok and not result.cancelled then notify(result.error or 'Не вдалося завершити ремонт.')end
    end)
   end)
   if not session.game then
    cancel();UI.send({type='ui:notification',payload={type='error',title='Транспорт',message='Не вдалося запустити прогрес ремонту.'}});return
   end
   while active==session do
    if not valid(session)then cancel();break end
    if session.scope then session.scope:maintainAnimation()end
    Wait(100)
   end
   end,debug.traceback)
   if not ok then
    if active==session then cancel()end
    Volia.Logger.error('Repair interaction failed: '..tostring(failure))
    if session.generation==generation and UI.isScreenActive('game')then notify('Ремонт перервано через помилку.')end
   end
  end)
 end)
end)
RegisterNetEvent('volia:vehicle:repair:ended',function(id)
 if source~=65535 or not active or active.id~=id then return end
 local session=active;active=nil
 if session.finishTimer then ClearTimeout(session.finishTimer);session.finishTimer=nil end
 if session.game then pcall(Volia.Minigames.cancel,session.game)end
 stopPresentation(session)
end)
AddEventHandler('volia:player:character:loading',function()generation=generation+1;cancelPending();cancel()end)
AddEventHandler('volia:ui:screen:applied',function()if not UI.isScreenActive('game')then generation=generation+1;cancelPending();cancel()end end)
AddEventHandler('onClientResourceStop',function(resource)if resource==GetCurrentResourceName()then generation=generation+1;cancelPending();cancel()end end)
