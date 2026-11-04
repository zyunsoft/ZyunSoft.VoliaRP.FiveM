local Injuries={};Volia.Player.Injuries=Injuries
Injuries.Config={knockSeconds=120,maximumKnockSeconds=600,damageAttributionWindowMs=200,historyLimit=64,displayLimit=4,technicalHealth=200,
 interactionRange=2.5,interactionTimeoutMs=30000,startCooldownMs=3000,minimumInteractionMs=3000,knockHealth=100,episodeHistoryLimit=4096,resistGain=0.35,resistRate=6,
 surrenderHoldMs=1500,transitionProtectionMs=2000,
 minigames={firstAid={increment=12,decay=28,timeout=22,holdThreshold=70,holdDuration=3}},
 animations={firstAid={dictionary='mini@cpr@char_a@cpr_str',name='cpr_pumpchest'}}}
Injuries.Health={base=100}
function Injuries.Health.percent(raw,maximum)
 return math.max(0,math.min(100,(raw-100)/math.max(1,(maximum or 200)-100)*100))
end
function Injuries.Health.raw(percent,maximum)
 return 100+math.floor(math.max(0,math.min(100,percent))*math.max(1,(maximum or 200)-100)/100+0.5)
end
Injuries.Causes={unknown='Невідоме ушкодження',weapon='Ушкодження зброєю',fall='Падіння',vehicle='ДТП',fire='Опіки',water='Утоплення',explosion='Вибух',melee='Удар',electric='Ураження струмом',animal='Напад тварини',bleeding='Кровотеча',exhaustion='Виснаження',water_cannon='Удар водометом',gas='Отруєння газом',impact='Удар предметом',extinguisher='Ураження вогнегасником',sedative='Дія транквілізатора',vehicle_weapon='Озброєння транспорту'}
--- Register a feature-owned reason, e.g. `survival.hunger`. Returns an idempotent disposer.
---@param owner string
---@param id string
---@param label string
---@return function
function Injuries.registerCause(owner,id,label)
 assert(type(owner)=='string'and owner~='', 'Причина потребує власника')
 assert(type(id)=='string'and #id<=64 and id:match('^[%w_.-]+$'), 'Некоректний ID причини')
 assert(type(label)=='string'and label~=''and #label<=240, 'Причина потребує назви')
 assert(Injuries.Causes[id]==nil, 'Причина вже зареєстрована: '..id)
 Injuries.Causes[id]=label
 local disposed=false
 return function()if disposed then return end;disposed=true;Injuries.Causes[id]=nil end
end
-- Hash once for both classification and names; signed/unsigned native hashes
-- identify the same source. The native ledger is sampled only after actual loss.
local sourceHashFunction,sourceIndex,nativeHashes
local function sources()
 if sourceHashFunction~=GetHashKey then
  sourceHashFunction=GetHashKey;sourceIndex={};nativeHashes={}
  for name,definition in pairs(Volia.Player.DamageSources)do
   local hash=GetHashKey(name)%4294967296
   if hash~=0 then
    if not sourceIndex[hash]then nativeHashes[#nativeHashes+1]=hash end
    sourceIndex[hash]=definition
   end
  end
 end
 return sourceIndex
end
function Injuries.cause(weapon)
 if type(weapon)~='number'or weapon%1~=0 or weapon==0 then return 'unknown' end
 local definition=sources()[weapon%4294967296]
 return definition and definition[1]or'weapon'
end
function Injuries.observedWeapon(ped)
 if type(HasEntityBeenDamagedByWeapon)~='function'then return end
 sources()
 local found
 for _,hash in ipairs(nativeHashes)do
  local hit=HasEntityBeenDamagedByWeapon(ped,hash,0)
  if hit==true or hit==1 then if found then return end;found=hash end
 end
 return found
end
function Injuries.weaponLabel(hash)
 if type(hash)~='number'or hash%1~=0 or hash==0 then return end
 local definition=sources()[hash%4294967296]
 if definition then return definition[2]end
 return ('Зброя #%08X'):format(hash%4294967296)
end
function Injuries.damageLabel(item)
 local detail=Injuries.weaponLabel(item.weaponHash)
 if item.sourceLabel and item.sourceLabel~=detail then detail=detail and detail..' · '..item.sourceLabel or item.sourceLabel end
 local label=item.causeLabel or Injuries.Causes[item.category]or Injuries.Causes.unknown
 local result=detail and detail~=label and label..' · '..detail or label
 local part=Injuries.bodyPart(item.bone)
 if part and(item.category=='weapon'or item.category=='melee')then result=result..' · '..part end
 return result
end
local passive={['operation:ui-ready']=true,['operation:ui-screen-displayed']=true,['operation:ui-screen-error']=true,
 ['operation:ui-interaction-state']=true,['operation:chat-send']=true,['operation:chat-rollback']=true,['operation:injury-state']=true,['operation:injury-report']=true,['operation:injury-surrender']=true,
 ['operation:injury-history']=true,['operation:injury-resist']=true,['operation:injury-recovery-ack']=true,['operation:injury-interaction-cancel']=true,
 ['operation:user-setting-update']=true,['operation:player-setting-update']=true,['operation:air-alert-location-select']=true,
 ['operation:air-alert-settings-request']=true,['operation:chat-context']=true,['operation:context-menu-state']=true,
 ['operation:confirmation-state']=true,['operation:confirmation-snapshot']=true,['operation:minigame-state']=true}
function Injuries.allowedWhileKnocked(action)
 return passive[action]==true or action=='crawl' or action=='injury' or action=='overlay:injury-recovery' or action=='overlay:game-menu' or action=='overlay:chat-composer' or action=='chat'
  or action:match('^operation:two%-factor%-')~=nil
end

function Injuries.allowedWithRecoveryNotice(action)
 return action=='overlay:injury-recovery'or action=='operation:injury-recovery-dismiss'or action=='operation:injury-history'
  or action=='operation:injury-state'or action=='operation:injury-report'or action:match('^operation:ui%-')~=nil
end

local boneParts={
 [31086]='Голова',[39317]='Шия',[11816]='Таз',[23553]='Спина',[24816]='Тулуб',[24817]='Груди',[24818]='Груди',
 [45509]='Ліва рука',[61163]='Ліва рука',[18905]='Ліва кисть',[40269]='Права рука',[28252]='Права рука',[57005]='Права кисть',
 [58271]='Ліва нога',[63931]='Ліва нога',[14201]='Ліва стопа',[2108]='Ліва стопа',[51826]='Права нога',[36864]='Права нога',[52301]='Права стопа',[20781]='Права стопа',
}
function Injuries.bodyPart(bone)return boneParts[bone]end
