local I=Volia.Player.Injuries;local C=I.Config
local operations,actors,targets,holds={},{},{},{}
local sequence=0
local careReports={}
function I.cancelCareReport(player) careReports[player]=nil end
function I.reportCareCompletion(completion)
 local op=careReports[completion.actorPlayer]
 if not op or op.id~=completion.id then return end
 careReports[completion.actorPlayer]=nil
 if not I.current(op.actor) or not I.current(op.target) or op.actor.bucket~=op.target.bucket
  or GetVehiclePedIsIn(op.actor.ped,false)~=0 or Volia.Clock.elapsed(op.completedAt)>10000 then return end
 local a,b=GetEntityCoords(op.actor.ped),GetEntityCoords(op.target.ped)
 if (a.x-b.x)^2+(a.y-b.y)^2+(a.z-b.z)^2>C.interactionRange^2 then return end
 I.chat(op.actor.player,'try','надати першу медичну допомогу пораненому персонажу.','success',op.id)
 I.chat(op.actor.player,'do','Першу допомогу надано, стан пораненого стабілізовано.',nil,op.id..':state')
end
local chanceProvider=function()return 100 end
local permission=function()return true end
function I.setFirstAidChanceProvider(provider)assert(type(provider)=='function');chanceProvider=provider end
function I.setInteractionPolicy(provider)assert(type(provider)=='function');permission=provider end
function I.interactionStatus(characterId)
 local op=targets[characterId]
 return op and {action=op.action,id=op.id}or nil
end
local function stop(op,result)
 if op.result then return end
 op.result={ok=true,status=result};op.finishedAt=GetGameTimer()
 if actors[op.actor.player]==op then actors[op.actor.player]=nil end
 if targets[op.target.characterId]==op then targets[op.target.characterId]=nil end
 -- State is released before best-effort delivery, so a broken recipient cannot retain a reservation.
 if I.current(op.actor)then pcall(TriggerClientEvent,'volia:injuries:interaction-ended',op.actor.player,{id=op.id,status=result})end
 if I.current(op.target)then pcall(I.publish,op.target.player)end
 SetTimeout(Volia.UI.Contracts.transport.retentionMs,function()if operations[op.id]==op then operations[op.id]=nil end end)
end
function I.cancelActor(player,reason)
 careReports[player]=nil
 local op=actors[player]
 if op then stop(op,reason or 'cancelled')end
 for _,item in pairs(operations)do if not item.result and item.target.player==player then stop(item,reason or 'cancelled')end end
 holds[player]=nil
end
function I.cancelTarget(characterId,reason,exceptId)
 local op=targets[characterId]
 if op and op.id~=exceptId then stop(op,reason or 'cancelled')end
end
local function permitted(actor,target,action)
 if action~='firstAid'or actor.player==target.player or not I.current(actor)or not I.current(target)or actor.bucket~=target.bucket
  or I.isKnocked(actor.player)or GetEntityHealth(actor.ped)<=100
  or GetVehiclePedIsIn(actor.ped,false)~=0 or GetVehiclePedIsIn(target.ped,false)~=0 then return false end
 local e=I.record(target).episode
 if not e or e.phase~='knocked'or(e.knockHealth or C.knockHealth)<=0 or I.now()>=e.startedAt+C.maximumKnockSeconds*1000 then return false end
 local a,b=GetEntityCoords(actor.ped),GetEntityCoords(target.ped)
 if (a.x-b.x)^2+(a.y-b.y)^2+(a.z-b.z)^2>C.interactionRange^2 then return false end
 local surface=I.contexts and I.contexts[target.player]
 if not surface or surface.ped~=target.ped or not surface.ground or Volia.Clock.elapsed(surface.at)>2500 then return false end
 local ok,allowed=pcall(permission,action,actor,target)
 return ok and allowed==true
end
I.canInteract=permitted
local function valid(op)
 local record=I.record(op.target);local e=record.episode
 return not op.result and I.current(op.actor)and I.current(op.target)and e and e.id==op.episodeId and e.phase=='knocked'
  and permitted(op.actor,op.target,op.action)
end
Volia.UI.Requests.register('injury-interaction-start',function(player,data,done)
 local actor=I.actor(player);local target=type(data.target)=='number' and I.actor(data.target)
 local action=data.action
 if not actor or not target or action~='firstAid'or data.clearLos~=true then return done({ok=false,error='Взаємодія недоступна.'})end
 local record=I.record(target);local e=record.episode
 if not e or e.phase~='knocked'or data.episodeId~=e.id or not permitted(actor,target,action)then return done({ok=false,error='Поранений недоступний для цієї дії.'})end
 if actors[player]or targets[target.characterId]then return done({ok=false,error='Інша взаємодія з пораненим ще триває.'})end
 if not Volia.Cooldowns.try('injuries:interaction',C.startCooldownMs,player)then return done({ok=false,error='Зачекайте перед наступною взаємодією.'})end
 sequence=sequence+1
 local op={id=('care:%x:%d'):format(GetGameTimer(),sequence),action=action,actor=actor,target=target,episodeId=e.id,startedAt=GetGameTimer()}
 careReports[player]=nil
 operations[op.id]=op;actors[player]=op;targets[target.characterId]=op
 I.chat(player,'me',tonumber(actor.character.gender)==2 and 'приготувалася надати першу допомогу пораненому.' or 'приготувався надати першу допомогу пораненому.',nil,op.id..':start')
 I.publish(target.player)
 local function watch()
  if op.result then return end
  local ok,current=pcall(valid,op)
  if not ok or not current or Volia.Clock.elapsed(op.startedAt)>=C.interactionTimeoutMs then stop(op,'cancelled');return end
  SetTimeout(100,watch)
 end
 SetTimeout(100,watch)
 done({ok=true,id=op.id,episodeId=e.id,target=target.player,action=action,minimumMs=C.interactions[action].durationMs})
end)
local function owned(player,data)
 local op=type(data.id)=='string' and operations[data.id]
 local actor=I.actor(player)
 if not op or not actor or op.actor.player~=player or op.actor.connection~=actor.connection
  or op.actor.characterId~=actor.characterId then return end
 return op
end
Volia.UI.Requests.register('injury-interaction-cancel',function(player,data,done)
 local op=owned(player,data)
 if not op then return done({ok=false,error='Сесія взаємодії недоступна.'})end
 if not op.result then stop(op,'cancelled')end
 done(op.result)
end)
Volia.UI.Requests.register('injury-interaction-result',function(player,data,done)
 local op=owned(player,data)
 if not op then return done({ok=false,error='Сесія взаємодії недоступна.'})end
 if op.result then return done(op.result)end
 if data.success~=true then stop(op,'cancelled');return done(op.result)end
 if not valid(op)or data.clearLos~=true or Volia.Clock.elapsed(op.startedAt)<C.interactions[op.action].durationMs then
  stop(op,'cancelled');return done({ok=false,error='Умови або тривалість взаємодії змінилися.'})
 end
 if op.action=='firstAid' then
  local ok,chance=pcall(chanceProvider,op.actor,op.target,{episodeId=op.episodeId})
  if not ok or type(chance)~='number'or chance~=chance or chance<0 or chance>100 then stop(op,'cancelled');return done({ok=false,error='Не вдалося визначити результат ПМД.'})end
  -- Default aid succeeds after validation. Only an explicit chance policy rolls.
  op.success=chance==100 or (chance>0 and math.random()*100<chance)
  if not op.success then
   stop(op,'failure')
   I.chat(player,'try','надати першу медичну допомогу пораненому персонажу.','failure',op.id,false)
   I.chat(player,'do','Стан пораненого не вдалося стабілізувати.',nil,op.id..':state',
    {type='error',title='Перша допомога',message='Стан пораненого не вдалося стабілізувати.'})
   return done(op.result)
  end
 end
 local completion={id=op.id,action=op.action,actorPlayer=player,actorIdentity=Volia.Player.Identity.capture(player,op.actor.character)}
 local accepted,error=I.recover(op.target,'firstAid',completion)
 if not accepted then stop(op,'cancelled');return done({ok=false,error=error})end
 -- recover cancels the target reservation as part of the same non-yielding transition.
 op.completedAt=GetGameTimer();careReports[player]=op
 SetTimeout(10000,function()if careReports[player]==op then careReports[player]=nil end end)
 stop(op,'committed')
 done(op.result)
end)
Volia.UI.Requests.register('injury-surrender',function(player,data,done)
 local actor=I.actor(player);local record=actor and I.record(actor);local e=record and record.episode
 if not e or e.id~=data.episodeId or e.phase~='knocked'then return done({ok=false,error='Епізод поранення змінився.'})end
 if I.now()<e.deadline then return done({ok=false,error='Ще зарано втрачати свідомість.'})end
 if data.held==false then holds[player]=nil;return done({ok=true})end
 if data.held==true then
  if not holds[player]or holds[player].episodeId~=e.id then holds[player]={actor=actor,episodeId=e.id,started=GetGameTimer()}end
  return done({ok=true})
 end
 local hold=holds[player];holds[player]=nil
 if not hold or hold.episodeId~=e.id or not I.current(hold.actor)or Volia.Clock.elapsed(hold.started)<C.surrenderHoldMs then return done({ok=false,error='Утримуйте клавішу, щоб підтвердити дію.'})end
 local ok,error=I.loseConsciousness(actor,'surrender')
 done({ok=ok,error=error})
end)
AddEventHandler('volia:injuries:knocked',function(player)
 I.cancelActor(player,'knocked')
 Volia.ConfirmationRequests.cancelForPlayer(player)
end)
AddEventHandler('txAdmin:events:playerHealed',function(data)
 if type(data)~='table'or type(data.target)~='number'then return end
 if data.target==-1 then for _,player in ipairs(GetPlayers())do I.adminHeal(tonumber(player))end
 else I.adminHeal(data.target)end
end)
AddEventHandler('onResourceStop',function(resource)
 if resource~=GetCurrentResourceName()then return end
 for _,op in pairs(operations)do if not op.result then stop(op,'cancelled')end end
end)

Volia.UI.Requests.register('injury-target',function(player,data,done)
 local actor=I.actor(player);local target=type(data.target)=='number'and I.actor(data.target)
 if not actor or not target or actor.bucket~=target.bucket then return done({ok=false,error='Персонаж недоступний.'})end
 local a,b=GetEntityCoords(actor.ped),GetEntityCoords(target.ped)
 if (a.x-b.x)^2+(a.y-b.y)^2+(a.z-b.z)^2>64 then return done({ok=false,error='Персонаж надто далеко.'})end
 local identity=Volia.Player.Identity.visible(Volia.Player.Identity.capture(target.player,target.character),actor.characterId)
 local e=I.record(target).episode
 local unreserved=not actors[player]and not targets[target.characterId]
 done({ok=true,targetLabel=identity.label..' #'..target.player,injury=e and {episodeId=e.id,phase=e.phase,firstAid=unreserved and permitted(actor,target,'firstAid')}or nil})
end)

Volia.UI.Requests.register('injury-resist',function(player,data,done)
 local actor=I.actor(player);local record=actor and I.record(actor);local e=record and record.episode;local count=data.count
 if not e or e.phase~='knocked'or data.episodeId~=e.id or type(count)~='number'or count%1~=0 or count<1 or count>C.resistRate
  or(e.knockHealth or C.knockHealth)<=0 or I.now()>=e.startedAt+C.maximumKnockSeconds*1000 then return done({ok=false,error='Ця дія зараз недоступна.'})end
 local accepted=0
 for _=1,count do if Volia.Cooldowns.take('injuries:resist',C.resistRate,C.resistRate,player)then accepted=accepted+1 end end
 local previous=e.knockHealth or C.knockHealth
 e.knockHealth=math.min(C.knockHealth,previous+accepted*C.resistGain)
 if e.knockHealth~=previous then record.version=record.version+1;I.markDirty(actor);I.publish(player)end
 done({ok=true,state=I.snapshot(player)})
end)
