local I=Volia.Player.Injuries;local C=I.Config;local UI=Volia.UI
local active
local function yes(value)return value==true or value==1 end
local function targetPed(player)
 local index=GetPlayerFromServerId(player)
 return index~=-1 and GetPlayerPed(index)or 0
end
local function available(session)
 local target=targetPed(session.target)
 local state=GlobalState['volia:injury:'..session.target]
 return PlayerPedId()==session.ped and Volia.Animations.isAvailable(session.ped)
  and not I.getLocal().active and type(state)=='table'and state.episodeId==session.episodeId and state.phase=='knocked'
  and I.groundContext(session.ped)and I.groundContext(target)
  and Volia.ContextMenus.isTargetInRange(target,C.interactionRange,'entity',session.ped)
  and yes(HasEntityClearLosToEntity(session.ped,target,17))
end
local finish
finish=function(session,status,notifyServer)
 if active~=session then return end

 active=nil
 if session.game then Volia.Minigames.cancel(session.game)end
 if session.releaseInput then session.releaseInput();session.releaseInput=nil end
 if session.scope then session.scope:release();session.scope=nil end
 UI.send({type='ui:injury-interaction',payload={active=false}})
 if notifyServer and session.id then
  UI.requestServer('injury-interaction-cancel',{id=session.id},function()end)
 end
end
local function notify(message)UI.send({type='ui:notification',payload={type='error',title='Взаємодія',message=message}})end
local function guardedThread(session,run)
 CreateThread(function()
  local ok,failure=xpcall(run,debug.traceback)
  if not ok then finish(session,'cancelled',true);Volia.Logger.error('Помилка медичної взаємодії: '..tostring(failure))end
 end)
end
function I.prepareTarget(target,complete)
 UI.requestServer('injury-target',{target=target},function(result)
  if result.ok then complete(result)else notify(result.error or'Персонаж недоступний.');complete(nil)end
 end)
end
Volia.UI.callback('injury-interaction-start',function(data,done)
 if active or not Volia.ContextMenus.canAct('target-player')then return done({ok=false,error='Інша дія ще триває.'})end
 local session={ped=PlayerPedId(),target=data.target,episodeId=data.episodeId,action=data.action,requestedAt=GetGameTimer()}
 if type(session.target)~='number'or not C.minigames[session.action]or not available(session)then return done({ok=false,error='Поранений фізично недоступний.'})end
 active=session
 -- Release menu focus immediately, so Escape also owns the pending-start phase.
 UI.send({type='ui:injury-interaction',payload={active=true}})
 guardedThread(session,function()
  while active==session do
   if Volia.Clock.elapsed(session.requestedAt)>=C.interactionTimeoutMs then finish(session,'cancelled',true);break end
   if yes(IsControlJustPressed(0,200))or yes(IsControlJustPressed(0,322))or yes(IsDisabledControlJustPressed(0,200))or yes(IsDisabledControlJustPressed(0,322))then
    UI.consumePausePress();finish(session,'cancelled',true);break
   end
   if session.releaseInput then
    UI.blockGameplayControlsWithCamera()
    if not UI.isGameplayInputAvailable(session.token)then finish(session,'cancelled',true);break end
   end
   Wait(0)
  end
 end)
 UI.requestServer('injury-interaction-start',{target=session.target,episodeId=session.episodeId,action=session.action,clearLos=true},function(result)
  if active~=session then
   if result.ok then UI.requestServer('injury-interaction-cancel',{id=result.id},function()end)end
   return done({ok=false,cancelled=true})
  end
  if not result.ok then finish(session);return done(result)end
  session.id=result.id;session.token={};session.started=GetGameTimer()
  done({ok=true})
  guardedThread(session,function()
   local started=GetGameTimer()
   while active==session and not UI.isGameplayInputAvailable()and Volia.Clock.elapsed(started)<1500 do Wait(0)end
   if active~=session then return end
   if not available(session)or not UI.isGameplayInputAvailable()then return finish(session,'cancelled',true)end
   session.releaseInput=UI.acquireGameplayInput(session.token)
   if not session.releaseInput then return finish(session,'cancelled',true)end
   session.scope=Volia.Animations.acquire(session.ped,'injury-interaction',function()if active==session then finish(session,'cancelled',true)end end)
   if not session.scope then return finish(session,'cancelled',true)end
   local animation=C.animations[session.action]
   if not yes(DoesAnimDictExist(animation.dictionary))then
    finish(session,'cancelled',true);return notify('Анімація взаємодії недоступна.')
   end
   if not session.scope:load('dict',animation.dictionary,function()return active==session and available(session)end)then return finish(session,'cancelled',true)end
   if not yes(DoesAnimExist(animation.dictionary,animation.name))then finish(session,'cancelled',true);return notify('Анімація взаємодії недоступна.')end

   local target=targetPed(session.target);local a,b=GetEntityCoords(session.ped),GetEntityCoords(target)
   SetEntityHeading(session.ped,GetHeadingFromVector_2d(b.x-a.x,b.y-a.y))
   session.scope:play(animation.dictionary,animation.name,nil,{flags=1,blendIn=4.0,blendOut=4.0})
   local game=C.minigames[session.action]
   session.game=Volia.Minigames.start('button-mash',{control=51,title='Перша медична допомога',
    description='Швидко натискайте',increment=game.increment,decay=game.decay,timeout=game.timeout,minimumDurationMs=C.minimumInteractionMs,inputOwner=session.token},function(outcome)
    if active~=session then return end
    session.game=nil
    if outcome~='success'or not available(session)then return finish(session,'cancelled',true)end
    -- Keep Escape owned while the success packet is travelling to the server.
    session.completing=true
    UI.requestServer('injury-interaction-result',{id=session.id,success=true,clearLos=true},function(response)
     if active~=session then return end
     if not response.ok then finish(session);notify(response.error or'Не вдалося завершити взаємодію.')
     elseif response.status=='committed'then finish(session,'committed')
     else finish(session,response.status)end
    end)
   end)
   if not session.game then return finish(session,'cancelled',true)end
   while active==session do
    if not session.completing and not available(session)then return finish(session,'cancelled',true)end
    if session.scope then session.scope:blockAmbient();session.scope:maintainAnimation() end
    if session.completing then
     if not UI.isGameplayInputAvailable(session.token)then return finish(session,'cancelled',true)end
     UI.blockGameplayControlsWithCamera()
     if yes(IsDisabledControlJustPressed(0,200))or yes(IsDisabledControlJustPressed(0,322))then
      UI.consumePausePress();return finish(session,'cancelled',true)
     end
    end
    Wait(0)
   end
  end)
 end)
end)
RegisterNetEvent('volia:injuries:interaction-ended',function(data)
 if source~=65535 or not active or type(data)~='table'or data.id~=active.id then return end
 finish(active,data.status)
end)
AddEventHandler('volia:injuries:local-changed',function(state)if state.active and active then finish(active,'cancelled',true)end end)
AddEventHandler('volia:player:character:loading',function()if active then finish(active,'cancelled',true)end end)
AddEventHandler('onClientResourceStop',function(resource)if resource==GetCurrentResourceName()and active then finish(active,'cancelled',true)end end)

AddEventHandler('volia:ui:ready',function()if active then finish(active,'cancelled',true)end end)
