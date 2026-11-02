local C=Volia.Player.Combat.groundKick
local controls={24,140,141,142,263,264}
local active,sequence,stopped=nil,0,false
local loading=false
local seen={}
local function yes(v)return v==true or v==1 end
local function grounded(ped)
 if not DoesEntityExist(ped)or yes(IsEntityDead(ped))or yes(IsPedInAnyVehicle(ped,true))
  or yes(IsEntityInWater(ped))or yes(IsEntityInAir(ped))then return false end
 if ped==PlayerPedId()and Volia.Player.Stance.get()=='prone'then return true end
 if yes(IsPedRagdoll(ped))or yes(IsPedProne(ped))then return true end
 for _,clip in ipairs({'onfront_fwd','onfront_bwd'})do
  if yes(IsEntityPlayingAnim(ped,'move_crawl',clip,3))then return true end
 end
 return false
end
local function near(a,b)
 local p,q=GetEntityCoords(a),GetEntityCoords(b)
 return (p.x-q.x)^2+(p.y-q.y)^2+(p.z-q.z)^2<=C.range^2
end
local function inFront(ped,target)
 local p,q=GetEntityCoords(ped),GetEntityCoords(target)
 local forward=GetEntityForwardVector(ped);local dx,dy=q.x-p.x,q.y-p.y
 return dx*forward.x+dy*forward.y>=C.facingDot*math.sqrt(dx*dx+dy*dy)
end
local function canAttack(ped)
 return not stopped and not loading and Volia.UI.isScreenActive('game')and Volia.UI.isGameplayInputAvailable(active and active.token)
  and Volia.World.Zones.canLocalAttack()and Volia.Player.Actions.allows('combat')
  and Volia.Animations.isAvailable(ped)and Volia.Player.Stance.get()=='standing'
  and GetSelectedPedWeapon(ped)%4294967296==GetHashKey('WEAPON_UNARMED')%4294967296
end
local function valid(s)
 return active==s and PlayerPedId()==s.ped and canAttack(s.ped)and grounded(s.target)and near(s.ped,s.target)
  and NetworkGetNetworkIdFromEntity(s.target)==s.networkId and Volia.Targeting.hasClearPath(s.ped,s.target)
end
local function finish(s)
 if active~=s then return end
 active=nil
 if s.scope then s.scope:release()end
 if s.releaseInput then s.releaseInput()end
end
RegisterNetEvent('volia:combat:ground-kick:denied',function(request)
 if source~=65535 and source~='65535' then return end
 if active and active.request==request then finish(active)end
end)
RegisterNetEvent('volia:combat:ground-kick:ready',function(request,id,networkId)
 if source~=65535 and source~='65535' then return end
 local s=active
 if not s or s.id or s.request~=request or s.networkId~=networkId or type(id)~='string'or not valid(s)then return end
 s.id=id
 CreateThread(function()
  s.scope=Volia.Animations.acquire(s.ped,'ground-kick',function()finish(s)end)
  if not s.scope then return finish(s)end
  if not s.scope:load('dict',C.dictionary,function()return valid(s)end)or not valid(s)then return finish(s)end
  s.token={};s.releaseInput=Volia.UI.acquireGameplayInput(s.token)
  if not s.releaseInput then return finish(s)end
  local p,q=GetEntityCoords(s.ped),GetEntityCoords(s.target)
  SetEntityHeading(s.ped,GetHeadingFromVector_2d(q.x-p.x,q.y-p.y))
  if not s.scope:play(C.dictionary,C.animation,nil,{flags=0,duration=C.durationMs,blendIn=4.0,blendOut=4.0})then return finish(s)end
  local started=GetGameTimer();local hit=false
  local observed=false
  while valid(s)and Volia.Clock.elapsed(started)<C.durationMs do
   Volia.UI.blockGameplayControlsWithCamera()
   local playing=s.scope:isAnimationPlaying()
   if playing then observed=true
   elseif observed or Volia.Clock.elapsed(started)>=250 then break end
   if not hit and Volia.Clock.elapsed(started)>=C.impactMs then
    if not playing then break end
    hit=true;TriggerServerEvent('volia:combat:ground-kick:hit',s.id)
   end
   Wait(0)
  end
  finish(s)
 end)
end)
RegisterNetEvent('volia:combat:ground-kick:receive',function(data)
 if stopped or loading or source~=65535 and source~='65535'or type(data)~='table'or type(data.id)~='string'or seen[data.id]then return end
 local ped=PlayerPedId();local state=Volia.Player.Injuries.getLocal()
 if tostring(state.characterId)~=data.characterId or NetworkGetNetworkIdFromEntity(ped)~=data.ped or not grounded(ped)then return end
 local attacker=type(data.attacker)=='number'and NetworkGetEntityFromNetworkId(data.attacker)or 0
 if attacker==0 or not DoesEntityExist(attacker)or not near(attacker,ped)or not Volia.Targeting.hasClearPath(attacker,ped)then return end
 seen[data.id]=true;SetTimeout(5000,function()seen[data.id]=nil end)
 Volia.Player.Injuries.applyGroundKick(C.damage,attacker)
end)
CreateThread(function()
 local candidate,checked=nil,nil
 while not stopped do
  local ped=PlayerPedId()
  if active and not valid(active)then finish(active)end
  if active then for _,control in ipairs(controls)do DisableControlAction(0,control,true)end end
  if not active and canAttack(ped)then
   if not checked or Volia.Clock.elapsed(checked)>=100 then
    candidate=nil;checked=GetGameTimer();local distance
    local p=GetEntityCoords(ped);local forward=GetEntityForwardVector(ped)
    for _,player in ipairs(GetActivePlayers())do
     local target=GetPlayerPed(player)
     if target~=ped and grounded(target)and near(ped,target)and Volia.Targeting.hasClearPath(ped,target)then
      local q=GetEntityCoords(target);local dx,dy=q.x-p.x,q.y-p.y
      local d=dx*dx+dy*dy
      if dx*forward.x+dy*forward.y>=C.facingDot*math.sqrt(d)and(not distance or d<distance)then
       candidate={ped=target,player=GetPlayerServerId(player)};distance=d
      end
     end
    end
   end
   if candidate and grounded(candidate.ped)and near(ped,candidate.ped)and inFront(ped,candidate.ped)
    and Volia.Targeting.hasClearPath(ped,candidate.ped)then
    local pressed=false
    for _,control in ipairs(controls)do
     DisableControlAction(0,control,true)
     pressed=pressed or yes(IsControlJustPressed(0,control))or yes(IsDisabledControlJustPressed(0,control))
    end
    if pressed and Volia.Cooldowns.try('combat:ground-kick',C.cooldownMs)then
     sequence=sequence+1
     local s={ped=ped,target=candidate.ped,networkId=NetworkGetNetworkIdFromEntity(candidate.ped),request=tostring(sequence)}
     active=s
     TriggerServerEvent('volia:combat:ground-kick:start',s.request,candidate.player)
     SetTimeout(4000,function()finish(s)end)
    end
   end
  end
  Wait((active or candidate)and 0 or 50)
 end
end)
AddEventHandler('volia:player:character:loading',function()loading=true;if active then finish(active)end end)
AddEventHandler('volia:player:character:spawned',function()loading=false end)
AddEventHandler('onClientResourceStop',function(resource)
 if resource~=GetCurrentResourceName()then return end
 stopped=true;if active then finish(active)end;seen={}
end)
