local G,UI=Volia.Groups,Volia.UI
local markers,blips={},{}
local busy,stopped=false,false
local drawn=false
local lastPresentation
local draw,drawTimer
local function schedule(delay)
 if stopped then return end
 if drawTimer then ClearTimeout(drawTimer);drawTimer=nil end
 if delay==nil then return end
 drawTimer=SetTimeout(math.max(1,delay),function()
  drawTimer=nil
  if not stopped then schedule(draw())end
 end)
end
local loading,generation=false,0
local function yes(value)return value==true or value==1 end
local function available()
 return not loading and UI.isScreenActive('game') and UI.isGameplayHudVisible() and not yes(IsPauseMenuActive())
end
local function remove(id)
 if blips[id]then RemoveBlip(blips[id]);blips[id]=nil end
end
local function clear()
 markers={};for id in pairs(blips)do remove(id)end
 UI.send({type='ui:group-markers',payload={markers={}}});drawn=false;lastPresentation=nil
end
local function state(value)
 if loading or type(value)~='table' or value.characterId~=Volia.Player.CharacterSession.getId() or not UI.isScreenActive('game')then return false end
 UI.send({type='ui:groups',payload=value});return true
end
local function finishState(result,done,requestedGeneration)
 if requestedGeneration~=generation then return done({ok=false,cancelled=true})end
 if result.ok and not state(result.state)then return done({ok=false,error='Персонаж уже змінився.'})end
 done(result)
end
RegisterNetEvent('volia:groups:state',function(value)if source==65535 then state(value)end end)
RegisterNetEvent('volia:groups:markers',function(packet)
 if loading or source~=65535 or not UI.isScreenActive('game') or type(packet)~='table' or packet.characterId~=Volia.Player.CharacterSession.getId() or type(packet.markers)~='table'then return end
 local author=packet.pingAuthor
 if author~=nil and (type(author)~='number' or author%1~=0 or author<1 or author>65535)then return end
 local values=packet.markers
 local next={};local now=GetGameTimer()
 if author then
  for id,item in pairs(markers)do
   if item.kind~='ping' or item.publicId~=author then next[id]=item end
  end
 end
 for _,value in ipairs(values)do
  if type(value)=='table' and type(value.id)=='string' and G.color(value.color) and G.point(value.point)
   and (not author or (value.kind=='ping' and value.publicId==author))then
   local old=markers[value.id]
   value.from=old and old.drawn or value.point
   value.blipColor=old and old.blipColor
   value.blipPoint=old and old.blipPoint
   value.received=now
   if value.kind=='ping'then value.lifetimeMs=math.max(0,math.min(G.Config.pingLifetimeMs,tonumber(value.remainingMs) or 0))end
   next[value.id]=value
  end
 end
 for id in pairs(markers)do if not next[id]then remove(id)end end
 markers=next
 schedule(0)
end)
Volia.UI.callback('groups-snapshot',function(_,done)local requestedGeneration=generation;Volia.UI.requestServer('groups-snapshot',{},function(result)finishState(result,done,requestedGeneration)end)end)
Volia.UI.callback('groups-preferences',function(data,done)local requestedGeneration=generation;Volia.UI.requestServer('groups-preferences',data,function(result)finishState(result,done,requestedGeneration)end)end)
Volia.UI.callback('groups-remove',function(data,done)local requestedGeneration=generation;Volia.UI.requestServer('groups-remove',data,function(result)finishState(result,done,requestedGeneration)end)end)
Volia.UI.callback('groups-invite',function(data,done)
 if not Volia.ContextMenus.canAct('target-player') then return done({ok=false,error='Меню персонажа вже закрито.'})end
 if not Volia.Cooldowns.tryAction('groups:invite',G.Config.inviteCooldownMs)then return done({ok=false,cooldown=true})end
 Volia.UI.requestServer('groups-invite',data,done)
end)
AddEventHandler('volia:groups:ping',function()
 if busy or not available() or not UI.isGameplayInputAvailable() or yes(IsEntityDead(PlayerPedId())) or not Volia.Player.Actions.allows('groups:ping')then return end
 if not Volia.Cooldowns.try('groups:ping',G.Config.pingCooldownMs)then return end
 busy=true
 CreateThread(function()
  local ped=PlayerPedId();local startedGeneration=generation
  local ok,trace=pcall(Volia.Aiming.trace,G.Config.pingRange)
  if not ok then busy=false;Volia.Logger.error('Group ping trace failed: '..tostring(trace));return end
  if trace and startedGeneration==generation and ped==PlayerPedId() and available() and UI.isGameplayInputAvailable()
   and not yes(IsEntityDead(ped)) and Volia.Player.Actions.allows('groups:ping')then
   local point=trace.point;local origin=GetEntityCoords(ped)
   local delta=point-origin
   if #delta>G.Config.pingRange then point=origin+delta/#delta*G.Config.pingRange end
   Volia.UI.requestServer('groups-ping',{point={x=point.x,y=point.y,z=point.z}},function()end)
  end
  busy=false
 end)
end)
draw=function()
 if not available()then
  for id in pairs(blips)do remove(id)end
  if drawn then UI.send({type='ui:group-markers',payload={markers={}}});drawn=false;lastPresentation=nil end;return next(markers) and 200 or nil
 end
 if not next(markers)then
  if drawn then UI.send({type='ui:group-markers',payload={markers={}}});drawn=false;lastPresentation=nil end
  return nil
 end
 local origin=GetEntityCoords(PlayerPedId());local rotation=GetGameplayCamRot(2)
 local heading=(-rotation.z)%360
 local result={}
 for id,item in pairs(markers)do
  if (item.lifetimeMs and Volia.Clock.elapsed(item.received)>=item.lifetimeMs) or Volia.Clock.elapsed(item.received)>2000 then
   markers[id]=nil;remove(id)
  else
   local t=math.min(1,Volia.Clock.elapsed(item.received)/G.Config.updateMs)
   local point={x=item.from.x+(item.point.x-item.from.x)*t,y=item.from.y+(item.point.y-item.from.y)*t,z=item.from.z+(item.point.z-item.from.z)*t}
   -- Use streamed peds at render time; server coordinates cover the rest of 500 m.
   if item.kind=='member'then
    local player=GetPlayerFromServerId(item.publicId)
    if player~=-1 and yes(NetworkIsPlayerActive(player))then
     local ped=GetPlayerPed(player)
     if ped~=0 and yes(DoesEntityExist(ped))then local p=GetEntityCoords(ped);point={x=p.x,y=p.y,z=p.z}end
    end
   end
   item.drawn=point
   local distance=math.sqrt(G.distanceSquared(origin,point))
   if distance<=G.Config.radius then
    if item.radar then
     local blip=blips[id]
     if not blip then
      blip=AddBlipForCoord(point.x,point.y,point.z);blips[id]=blip;item.blipColor=nil
      SetBlipSprite(blip,item.kind=='ping' and 162 or 1);SetBlipScale(blip,item.kind=='ping' and 0.7 or 0.6)
      SetBlipAsShortRange(blip,true)
      BeginTextCommandSetBlipName('STRING');AddTextComponentString((item.kind=='ping' and 'Мітка #' or (item.name or 'Учасник')..' #')..item.publicId);EndTextCommandSetBlipName(blip)
     end
     local old=item.blipPoint
     if not old or old.x~=point.x or old.y~=point.y or old.z~=point.z then
      SetBlipCoords(blip,point.x,point.y,point.z);item.blipPoint={x=point.x,y=point.y,z=point.z}
     end
     if item.blipColor~=item.color then SetBlipColour(blip,tonumber(item.color:sub(2)..'ff',16));item.blipColor=item.color end
    else remove(id)end
    if item.hud or item.compass then
    local onScreen,x,y=false,0,0
    if item.hud then onScreen,x,y=GetScreenCoordFromWorldCoord(point.x,point.y,point.z+(item.kind=='member' and 1.15 or 0.2))end
    local bearing=math.deg(math.atan(point.x-origin.x,point.y-origin.y))%360
    local delta=(bearing-heading+180)%360-180
    result[#result+1]={id=id,kind=item.kind,publicId=item.publicId,color=item.color,distance=math.floor(distance),x=x or 0,y=y or 0,
     onScreen=yes(onScreen) and item.hud==true,compass=item.compass==true,delta=delta}
    end
   else remove(id)end
  end
 end
 table.sort(result,function(a,b)return a.id<b.id end)
 if (#result>0 or drawn) and not G.sameMarkers(lastPresentation,result)then
  UI.send({type='ui:group-markers',payload={markers=result}});lastPresentation=result
 end
 drawn=#result>0
 return next(markers) and 0 or nil
end

AddEventHandler('volia:player:character:loading',function()loading=true;generation=generation+1;clear();UI.send({type='ui:groups',payload={groups={}}})end)
AddEventHandler('volia:player:character:spawned',function()loading=false end)
AddEventHandler('volia:ui:screen:applied',function()if not UI.isScreenActive('game')then clear()end;schedule(0)end)
AddEventHandler('onClientResourceStop',function(resource)if resource==GetCurrentResourceName()then stopped=true;if drawTimer then ClearTimeout(drawTimer);drawTimer=nil end;clear()end end)
