local I=Volia.Player.Injuries;local UI=Volia.UI;local C=I.Config
local state={active=false};local revision=-1;local characterId;local ped=0;local previousHealth;local sampleId=0
local releaseProtection,releaseForced,pendingProtection
local received=GetGameTimer();local recovering;local appliedHealthVersion;local lastGround=0;local pendingLethal=false
local hold,holding=false,false
local damageEvidence,fallingAt,previousArmour
local resistCount,lastResistSend,resistHeld=0,0,false
local lifecycle=0
local pendingReportId
local recoveryFailure,notifiedRecovery,recoveryPrepared
local lastPublish=0
local transitionUntil=0
local vehicleExit
local ownProtection={['injuries:knock']=true,['injuries:pending']=true}
local function yes(value)return value==true or value==1 end
local function notify(message)UI.send({type='ui:notification',payload={type='error',title='Тяжкі ушкодження',message=message}})end
function I.getLocal()return state end
function I.groundContext(target)
 return DoesEntityExist(target)and not yes(IsEntityDead(target))and not yes(IsPedInAnyVehicle(target,true))
  and not yes(IsEntityInWater(target))and not yes(IsEntityInAir(target))and not yes(IsPedRagdoll(target))
  and not yes(IsPedFalling(target))
end
local function clearVehicleExit()
 local previous=vehicleExit;vehicleExit=nil
 if previous and previous.ped==PlayerPedId() and yes(DoesEntityExist(previous.ped))
  and GetVehiclePedIsIn(previous.ped,false)==previous.vehicle then ClearPedTasks(previous.ped)end
end
local function leaveKnockedVehicle(current)
 if not yes(IsPedInAnyVehicle(current,false))then vehicleExit=nil;return end
 local vehicle=GetVehiclePedIsIn(current,false)
 if vehicle==0 or not yes(DoesEntityExist(vehicle))then return end
 if vehicleExit and vehicleExit.ped==current and vehicleExit.vehicle==vehicle then return end
 -- Incapacitation owns this forced exit, independently of voluntary exit/seatbelt input.
 -- GTA's bail-out task handles the occupied seat and moving or stationary vehicles.
 Volia.Player.Protection.setCanRagdoll(current,true)
 TaskLeaveVehicle(current,vehicle,4160)
 vehicleExit={ped=current,vehicle=vehicle}
end
local function clearOwn(stand)
 clearVehicleExit()
 if releaseForced then releaseForced(stand and 'standing' or nil);releaseForced=nil end
 if releaseProtection then releaseProtection();releaseProtection=nil end
 if pendingProtection then pendingProtection();pendingProtection=nil end
 pendingLethal=false;pendingReportId=nil;hold=nil;holding=false;resistCount=0;resistHeld=false;
 recovering=nil;recoveryFailure=nil;notifiedRecovery=nil;recoveryPrepared=nil
end
local function health(value)
 SetEntityHealth(PlayerPedId(),I.Health.raw(value,GetEntityMaxHealth(PlayerPedId())))
 previousHealth=GetEntityHealth(PlayerPedId())
end
local function publish()
 local copy={}
 for key,value in pairs(state)do copy[key]=value end
 copy.maximumRemainingMs=state.maximumRemainingMs and math.max(0,state.maximumRemainingMs-Volia.Clock.elapsed(received))or nil
 copy.remainingMs=math.max(0,(state.remainingMs or 0)-Volia.Clock.elapsed(received))
 copy.hold=hold and math.min(1,Volia.Clock.elapsed(hold)/C.surrenderHoldMs)or 0
 copy.key=UI.controlKey(51,'E');copy.resistKey=UI.controlKey(22,'Space')
 UI.send({type='ui:injury',payload=copy})
end
local function restoreDead()
 local current=PlayerPedId()
 if yes(IsEntityDead(current))then
  local p=GetEntityCoords(current);local heading=GetEntityHeading(current)
  NetworkResurrectLocalPlayer(p.x,p.y,p.z,heading,0,false)
 end
 SetEntityHealth(PlayerPedId(),C.technicalHealth);previousHealth=C.technicalHealth
end
local receive
local function recovery(value)
 if not value or recovering or(recoveryFailure and Volia.Clock.elapsed(recoveryFailure)<5000)then return end
 local token={};recovering=token
 local generation=lifecycle
 local function current()return recovering==token and lifecycle==generation and state.active and state.recovery and state.recovery.id==value.id and state.recovery.version==value.version and UI.isScreenActive('game')end
 local function complete(ok)
  if not current()then if recovering==token then recovering=nil end;return end
  if not ok then recovering=nil;recoveryFailure=GetGameTimer();if notifiedRecovery~=value.id then notifiedRecovery=value.id;notify('Не вдалося безпечно відновити персонажа. Стан збережено. Повторюємо спробу.');end;return end
  previousHealth=GetEntityHealth(PlayerPedId())
  recoveryPrepared={id=value.id,version=value.version,ped=PlayerPedId()}
  UI.requestServer('injury-recovery-ack',{id=value.id,version=value.version,success=true},function(result)
   if not current()then return end
   recovering=nil
   if result.ok and result.state then receive(result.state)
   elseif not result.ok then
    recoveryFailure=GetGameTimer()
    if not result.retryable or result.retryPlacement then recoveryPrepared=nil end
    if notifiedRecovery~=value.id then
     notifiedRecovery=value.id
     notify(result.error or'Відновлення ще не підтверджено.')
     if result.code=='recovery_replication_pending'then
      Volia.Logger.warn(('Recovery replication pending: clientHealth=%s clientMaximum=%s serverHealth=%s serverMaximum=%s expected=%s'):format(
       GetEntityHealth(PlayerPedId()),GetEntityMaxHealth(PlayerPedId()),tostring(result.observedHealth),tostring(result.observedMaximum),tostring(result.expectedHealth)))
     end
    end
   end
  end)
 end
 if recoveryPrepared and recoveryPrepared.id==value.id and recoveryPrepared.version==value.version and recoveryPrepared.ped==PlayerPedId()then
  complete(true)
 elseif value.position then
  if releaseForced then releaseForced();releaseForced=nil end
  Volia.Player.Spawn.recover(value.position,value.healthPercent,current,complete)
 else
  if releaseForced and value.mode~='firstAid' then releaseForced();releaseForced=nil end
  restoreDead();health(value.healthPercent);complete(true)
 end
end
receive=function(value)
 if type(value)~='table'or type(value.active)~='boolean'then return end
 if value.characterId and characterId==value.characterId and type(value.version)=='number'and value.version<revision then return end
 local changed=characterId~=value.characterId
 local standAfterCare=not changed and not value.active and state.active and state.phase=='recovering'
  and state.recovery and state.recovery.mode=='firstAid'
 if changed then lifecycle=lifecycle+1;clearOwn();revision=-1;appliedHealthVersion=nil end
 state=value;characterId=value.characterId;revision=value.version or revision;received=GetGameTimer()
 if value.active then
  local entered=I.lastEpisode~=value.episodeId
  if I.lastEpisode~=value.episodeId then
   I.lastEpisode=value.episodeId;Volia.Minigames.cancel();Volia.Animations.stopAll()
  end
  if pendingProtection then pendingProtection();pendingProtection=nil end
  pendingLethal=false
  if value.phase=='knocked'then
   if releaseProtection then releaseProtection();releaseProtection=nil end
   if yes(IsEntityDead(PlayerPedId()))or GetEntityHealth(PlayerPedId())~=C.technicalHealth then restoreDead()end
   if entered and type(SetPedToRagdoll)=='function'and not yes(IsPedRagdoll(PlayerPedId()))and not yes(IsEntityInWater(PlayerPedId()))and not yes(IsPedInAnyVehicle(PlayerPedId(),true))then
    SetPedToRagdoll(PlayerPedId(),1000,1000,0,true,true,false)
   end
   if not releaseForced then releaseForced=Volia.Player.Stance.force('injuries:knock',{skipEnter=true})end
  elseif value.phase=='recovering'then
   clearVehicleExit()
   if not releaseProtection then releaseProtection=Volia.Player.Protection.acquire('injuries:recovery')end
   recovery(value.recovery)
  end
 else
  clearOwn(standAfterCare)
  if type(value.healthPercent)=='number'and appliedHealthVersion~=revision then
   health(value.healthPercent);appliedHealthVersion=revision
   local release=Volia.Player.Protection.acquire('injuries:transition')
   transitionUntil=GetGameTimer()
   local version=transitionUntil
   SetTimeout(C.transitionProtectionMs,function()
    release()
    if transitionUntil==version then transitionUntil=0;TriggerEvent('volia:injuries:local-changed',state)end
   end)
  end
 end
 TriggerEvent('volia:injuries:local-changed',state)
 publish()
end
I.receive=receive
RegisterNetEvent('volia:injuries:state',function(value)if source==65535 then receive(value)end end)
Volia.Player.Actions.register('injuries',function(action)
 if action=='combat'and transitionUntil~=0 and Volia.Clock.elapsed(transitionUntil)<C.transitionProtectionMs then return false end
 if not state.active and state.recoveryNotice then return I.allowedWithRecoveryNotice(action)end
 if not state.active and not pendingLethal then return true end
 return I.allowedWhileKnocked(action)
end)
local function damageContext(current)
 if damageEvidence and not damageEvidence.consumed and damageEvidence.ped==current and Volia.Clock.elapsed(damageEvidence.at)<=C.damageAttributionWindowMs then
  return I.cause(damageEvidence.weapon),damageEvidence.source,damageEvidence.weapon
 end
 if yes(IsEntityDead(current))and type(GetPedCauseOfDeath)=='function'then
  local hash=GetPedCauseOfDeath(current)
  if hash~=0 then return I.cause(hash),nil,hash end
 end
 if yes(IsEntityInWater(current))and type(GetEntitySubmergedLevel)=='function'and GetEntitySubmergedLevel(current)>=0.9
  and type(GetPlayerUnderwaterTimeRemaining)=='function'and GetPlayerUnderwaterTimeRemaining(PlayerId())<=0 then
  return 'water',nil,GetHashKey('WEAPON_DROWNING')
 end
 if type(IsEntityOnFire)=='function'and yes(IsEntityOnFire(current))then return 'fire',nil,GetHashKey('WEAPON_FIRE')end
 if type(IsPedBeingStunned)=='function'and yes(IsPedBeingStunned(current,0))then return 'electric',nil,GetHashKey('WEAPON_STUNGUN')end
 if fallingAt and Volia.Clock.elapsed(fallingAt)<500 and not yes(IsEntityInWater(current))then
  return 'fall',nil,GetHashKey('WEAPON_FALL')
 end
 return 'unknown'
end
local function report(category,sourceEntity,weaponHash)
 if not characterId or not UI.isScreenActive('game')then return end
 local current=PlayerPedId();local raw=GetEntityHealth(current)
 if not category then category,sourceEntity,weaponHash=damageContext(current)end
 local armour=type(GetPedArmour)=='function'and GetPedArmour(current)or 0
 local beforeArmour=previousArmour or armour;previousArmour=armour
 local before=previousHealth or raw
 local lost=raw<before or armour<beforeArmour
 if lost then
  if not weaponHash or category=='unknown'then
   local observed=I.observedWeapon(current)
   if observed then weaponHash=observed;category=I.cause(observed)end
  end
  if category=='unknown'and Volia.Vehicle and Volia.Vehicle.Impact and Volia.Vehicle.Impact.collisionEvidence(current,true)then
   -- Contextual collision evidence identifies the event, not an invented
   -- weapon hash or another driver. Typed/native-ledger evidence wins.
   category='vehicle'
  end
  if damageEvidence then damageEvidence.consumed=true end
  if type(ClearEntityLastWeaponDamage)=='function'then ClearEntityLastWeaponDamage(current)end
 end
 local bone
 if(raw<before or armour<beforeArmour)and type(GetPedLastDamageBone)=='function'then
  local found,value=GetPedLastDamageBone(current)
  if yes(found)then bone=value;if type(ClearPedLastDamageBone)=='function'then ClearPedLastDamageBone(current)end end
 end
 previousHealth=raw;sampleId=sampleId+1;lastGround=GetGameTimer()
 local reportId=sampleId;local generation=lifecycle
 local lethal=raw<=100
 if lethal and not state.active and not pendingLethal then
  pendingLethal=true;pendingReportId=reportId;pendingProtection=Volia.Player.Protection.acquire('injuries:pending')
  -- Emergency path only: preserve this location; the server still owns the episode.
  restoreDead()
 elseif state.active and state.phase=='knocked'and raw<C.technicalHealth then
  restoreDead()
 end
 UI.requestServer('injury-report',{characterId=characterId,sampleId=sampleId,health=raw,beforeHealth=before,armour=armour,beforeArmour=beforeArmour,
  bone=bone,protected=Volia.Player.Protection.isActive(ownProtection),category=category or'unknown',weaponHash=weaponHash,sourceNetId=sourceEntity and sourceEntity~=0 and DoesEntityExist(sourceEntity)and NetworkGetEntityIsNetworked(sourceEntity)and NetworkGetNetworkIdFromEntity(sourceEntity)or nil,ground=I.groundContext(PlayerPedId())},function(result)
  if lifecycle~=generation then return end
  if pendingLethal and pendingReportId~=reportId and result.state and not result.state.active then return end
  if result.ok and result.state then receive(result.state)
  elseif not result.ok and pendingLethal then clearOwn();notify(result.error or'Не вдалося підтвердити тяжке поранення.')end
 end)
end
-- Scripted ground kicks still pass through actual native HP/armour damage and
-- the same observation/deduplication pipeline as ordinary melee.
function I.applyGroundKick(amount,attacker)
 if not characterId or state.active and state.phase~='knocked'or pendingLethal
  or transitionUntil~=0 and Volia.Clock.elapsed(transitionUntil)<C.transitionProtectionMs
  or Volia.World.Zones.isLocalGhost()or Volia.Player.Protection.isActive(ownProtection)then return false end
 report() -- Flush any preceding damage before attributing this separate blow.
 if pendingLethal or state.active and state.phase~='knocked'then return false end
 local current=PlayerPedId()
 ApplyDamageToPed(current,amount,true)
 report('melee',attacker,GetHashKey('WEAPON_UNARMED'))
 return true
end
-- FiveM provides a typed local damage event; it works before native death and
-- does not depend on CEventNetworkEntityDamage's build-specific array layout.
AddEventHandler('entityDamaged',function(victim,culprit,weapon)
 if victim~=PlayerPedId()or type(weapon)~='number'or weapon==0 or not UI.isScreenActive('game')then return end
 damageEvidence={ped=victim,source=culprit,weapon=weapon,at=GetGameTimer()}
 -- Native damage notification can precede the committed HP change. Preserve
 -- typed evidence until the actual loss is sampled on the next frame.
 local generation=lifecycle
 SetTimeout(0,function()if generation==lifecycle and victim==PlayerPedId()then report()end end)
end)
AddEventHandler('gameEventTriggered',function(name,data)
 if name~='CEventNetworkEntityDamage'or type(data)~='table'or data[1]~=PlayerPedId()then return end
 local current=PlayerPedId()
 SetTimeout(0,function()
  if current==PlayerPedId()and GetEntityHealth(current)<(previousHealth or GetEntityHealth(current))then report()end
 end)
end)
local function requestState()
 local generation=lifecycle
 UI.requestServer('injury-state',{},function(result)if generation==lifecycle and result.ok then receive(result.state)end end)
end
Volia.UI.callback('injury-state',function(_,done)done({ok=true,state=state})end)
AddEventHandler('volia:ui:ready',requestState)
AddEventHandler('volia:player:character:spawned',function()ped=0;requestState()end)
AddEventHandler('volia:ui:screen:applied',function(screen)
 if screen and screen.id=='game'then requestState()
 else lifecycle=lifecycle+1;clearOwn();state={active=false};characterId=nil;revision=-1;publish()end
end)
AddEventHandler('volia:player:character:loading',function()lifecycle=lifecycle+1;clearOwn();state={active=false};characterId=nil;revision=-1;publish()end)
AddEventHandler('onClientResourceStop',function(resource)if resource==GetCurrentResourceName()then clearOwn()end end)
CreateThread(function()
 while true do
  if UI.isScreenActive('game')then
   local current=PlayerPedId()
   if current~=ped then
    ped=current;previousHealth=GetEntityHealth(current);damageEvidence=nil;fallingAt=nil;previousArmour=nil
    SetPlayerHealthRechargeMultiplier(PlayerId(),0.0)
    SetPedDiesWhenInjured(current,false)
   end
   if yes(IsPedFalling(current))then fallingAt=GetGameTimer()end
   if Volia.Vehicle and Volia.Vehicle.Impact then Volia.Vehicle.Impact.collisionEvidence(current)end
   local raw=GetEntityHealth(current)
   if not pendingLethal and previousHealth and raw<previousHealth then report()end
   if state.active and state.phase=='knocked'and(raw<=100 or yes(IsEntityDead(current)))then restoreDead()end
   if characterId and Volia.Clock.elapsed(lastGround)>=1000 then report()end
   if transitionUntil~=0 and Volia.Clock.elapsed(transitionUntil)<C.transitionProtectionMs then DisablePlayerFiring(PlayerId(),true);for _,key in ipairs({24,25,140,141,142,257,263,264})do DisableControlAction(0,key,true)end end
   if state.active then
    if state.phase=='knocked'then leaveKnockedVehicle(current)end
    if state.phase=='recovering'or yes(IsPedInAnyVehicle(current,true))then UI.blockGameplayControlsWithCamera()end
    -- Explicit controls for incapacitation; crawling axes and OOC stay available.
    for _,control in ipairs({21,22,23,24,25,37,44,45,47,58,140,141,142,143,257,263,264,69,70,75,91,92})do DisableControlAction(0,control,true)end
    DisablePlayerFiring(PlayerId(),true)
    local can=state.phase=='knocked'and math.max(0,(state.remainingMs or 0)-Volia.Clock.elapsed(received))<=0
    local resist=state.phase=='knocked'and(state.knockHealth or C.knockHealth)>0 and(state.knockHealth or C.knockHealth)<C.knockHealth and UI.isGameplayInputAvailable(nil,'injury')
    if resist then
     local pressed=yes(IsDisabledControlPressed(0,22))
     if pressed and not resistHeld then resistCount=math.min(C.resistRate,resistCount+1)end
     resistHeld=pressed
     if resistCount>0 and Volia.Clock.elapsed(lastResistSend)>=1000 then
      local count=resistCount;resistCount=0;lastResistSend=GetGameTimer();local episode=state.episodeId;local generation=lifecycle
      UI.requestServer('injury-resist',{episodeId=episode,count=count},function(result)
       if generation==lifecycle and state.episodeId==episode and result.ok and result.state then receive(result.state)end
      end)
     end
    else resistCount=0;resistHeld=false end
    if state.phase=='knocked'and UI.isGameplayInputAvailable(nil,'injury')then
     for _,control in ipairs({14,15})do
      DisableControlAction(0,control,true)
      if IsDisabledControlJustPressed(0,control)then UI.send({type='ui:injury-history-scroll',payload={direction=control==15 and -1 or 1}})end
     end
    end
    local enabled=can and UI.isGameplayInputAvailable(nil,'injury')
    if enabled then
     DisableControlAction(0,51,true)
     local pressed=yes(IsDisabledControlPressed(0,51))
     if pressed and not holding then
      holding=true
      local episode=state.episodeId
      UI.requestServer('injury-surrender',{episodeId=episode,held=true},function(result)
       if result.ok and holding and state.episodeId==episode then hold=GetGameTimer()end
      end)
     elseif not pressed and holding then
      holding=false;hold=nil;UI.requestServer('injury-surrender',{episodeId=state.episodeId,held=false},function()end)
     end
     if hold and Volia.Clock.elapsed(hold)>=C.surrenderHoldMs then
      hold=nil;holding=false;UI.consumeGameplayControl(51,0,true)
      UI.requestServer('injury-surrender',{episodeId=state.episodeId},function(result)if not result.ok then notify(result.error)end end)
     end
    elseif holding then
     hold=nil;holding=false
     UI.requestServer('injury-surrender',{episodeId=state.episodeId,held=false},function()end)
    end
    if Volia.Clock.elapsed(lastPublish)>=100 then lastPublish=GetGameTimer();publish()end
   end
   previousHealth=GetEntityHealth(PlayerPedId())
   Wait(0)
  else Wait(250)end
 end
end)

Volia.UI.callback('injury-recovery-dismiss',function(data,done,metadata)
 local generation=lifecycle
 UI.requestServer('injury-recovery-dismiss',data,function(result)
  if result.ok and result.state and generation==lifecycle then receive(result.state)end
  done(result)
 end,metadata)
end)

Volia.UI.serverCallback('injury-history')
