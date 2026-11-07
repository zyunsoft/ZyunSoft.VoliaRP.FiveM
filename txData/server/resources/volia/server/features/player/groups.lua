local G=Volia.Groups
local online,pings,lastDelivery={},{},{}
local sequence=0
local pendingRoster={}
G.onChanged(function(ids)for id in pairs(ids)do pendingRoster[id]=true end end)
local function actor(player)
 local character,connection=Volia.Player.Context.getPlaying(player)
 if not character then return end
 local ped=GetPlayerPed(player)
 if not ped or ped==0 then return end
 local exists=DoesEntityExist(ped);if exists~=true and exists~=1 then return end
 return {player=player,character=character,id=tostring(character.id),connection=connection,ped=ped,bucket=GetPlayerRoutingBucket(player),position=GetEntityCoords(ped)}
end
local function publish(player)
 local a=actor(player);if not a then return end
 G.ensure(a.character)
 TriggerClientEvent('volia:groups:state',player,G.snapshot(a.id,online))
end
local function near(a,b)return a and b and a.bucket==b.bucket and G.distanceSquared(a.position,b.position)<=25 end
local function notice(player,text)
 Volia.Player.Chat.notice(player,text,'Групи')
end
Volia.ConfirmationRequests.register('group-invite',{
 validate=function(request)
  local a,b=actor(request.initiator.player),actor(request.recipient.player)
  local group=G.get(request.data.groupId)
  return near(a,b) and group~=nil and group.owner==a.id and group.kind=='personal' and G.canJoin(group.id,b.id)
 end,
 complete=function(request,result)
  if result~='accepted'then return end
  local a,b=actor(request.initiator.player),actor(request.recipient.player)
  if not near(a,b) or not G.join(request.data.groupId,b.character)then return end
  notice(a.player,'Персонаж долучився до вашої групи.');notice(b.player,'Ви долучилися до групи: '..G.get(request.data.groupId).name..'.')
 end,
})
Volia.UI.Requests.register('groups-snapshot',function(player,_,done)
 if not Volia.Cooldowns.take('groups:snapshot',3,1,player)then return done({ok=false,cooldown=true})end
 local a=actor(player);if not a then return done({ok=false,error='Персонаж недоступний.'})end
 G.ensure(a.character);done({ok=true,state=G.snapshot(a.id,online)})
end)
Volia.UI.Requests.register('groups-invite',function(player,data,done)
 local a=actor(player)
 local target=type(data)=='table' and tonumber(data.playerServerId)
 local b=target and target>=1 and target<=65535 and target%1==0 and actor(target)
 if not near(a,b) or a.id==b.id then return done({ok=false,error='Підійдіть до персонажа.'})end
 if not Volia.Cooldowns.try('groups:invite',G.Config.inviteCooldownMs,player)then return done({ok=false,cooldown=true})end
 local group=G.ensure(a.character);G.ensure(b.character)
 local id,err=Volia.ConfirmationRequests.create('group-invite',{initiator=player,recipient=target,
  operationId='group:'..group.id,title='Запрошення до групи',message='Долучитися до групи «'..group.name..'»?',data={groupId=group.id}})
 if not id then return done({ok=false,error=err})end
 done({ok=true})
end)
Volia.UI.Requests.register('groups-remove',function(player,data,done)
 local a=actor(player);local group=type(data)=='table' and G.get(data.groupId)
 local member=a and type(data)=='table' and (data.leave==true and a.id or (type(data.memberId)=='string' and data.memberId))
 if not a or not group or not member or not group.members[a.id] or (member~=a.id and (group.owner~=a.id or group.kind~='personal'))then
  return done({ok=false,error='Немає доступу до цієї дії.'})
 end
 if not Volia.Cooldowns.take('groups:manage',4,2,player)then return done({ok=false,cooldown=true})end
 if not G.remove(group.id,member)then return done({ok=false,error='Неможливо видалити власника або відсутнього учасника.'})end
 notice(player,member==a.id and 'Ви залишили групу.' or 'Учасника видалено з групи.')
 if online[member] and member~=a.id then notice(online[member].player,'Вас видалено з групи: '..group.name..'.')end
 done({ok=true,state=G.snapshot(a.id,online)})
end)
Volia.UI.Requests.register('groups-preferences',function(player,data,done)
 if not Volia.Cooldowns.take('groups:manage',4,2,player)then return done({ok=false,cooldown=true})end
 local a=actor(player)
 if not a or not G.savePreferences(a.id,data)then return done({ok=false,error='Некоректні налаштування груп.'})end
 done({ok=true,state=G.snapshot(a.id,online)})
end)
local function pingMarker(a,ping)
 if ping.bucket~=a.bucket or G.distanceSquared(a.position,ping.point)>G.Config.radius^2 then return end
 local shared={}
 for _,groupId in ipairs(ping.groups)do
  if G.forCharacter(a.id)[groupId] and G.forCharacter(ping.author)[groupId]then shared[#shared+1]=groupId end
 end
 if #shared==0 then return end
 local _,color=G.preferred(shared,G.preferences(a.id))
 local marker={id=ping.id,kind='ping',publicId=ping.publicId,point=ping.point,color=color,
  radar=G.visible(a,ping,'radar'),hud=G.visible(a,ping,'hud'),compass=G.visible(a,ping,'compass'),
  remainingMs=G.Config.pingLifetimeMs-Volia.Clock.elapsed(ping.started)}
 if marker.radar or marker.hud or marker.compass then return marker end
end
local function deliver(a,markers)
 table.sort(markers,function(first,second)return first.id<second.id end)
 TriggerClientEvent('volia:groups:markers',a.player,{characterId=a.id,markers=markers})
 lastDelivery[a.player]={characterId=a.id,connection=a.connection,markers=markers,at=GetGameTimer()}
end
local function publishPing(author,ping)
 local recipients={[author.id]=true}
 for _,groupId in ipairs(ping.groups)do
  local group=G.get(groupId)
  if group then for id in pairs(group.members)do recipients[id]=true end end
 end
 for id in pairs(recipients)do
  local cached=id==author.id and author or online[id]
  local viewer=cached and actor(cached.player)
  -- A ping can arrive between roster ticks, after a recipient changes bucket/character.
  if viewer and viewer.id==id and viewer.connection==cached.connection then
   local marker=pingMarker(viewer,ping)
   local previous=lastDelivery[viewer.player]
   local hadPing=false
   if previous and previous.characterId==id and previous.connection==viewer.connection then
    for _,old in ipairs(previous.markers)do
     if old.kind=='ping' and old.publicId==ping.publicId then hadPing=true;break end
    end
   end
   if marker or hadPing then
    -- Only this author's ping changes. Other markers retain their coordinates and TTL;
    -- the regular full snapshots remain responsible for heartbeat and reconciliation.
    TriggerClientEvent('volia:groups:markers',viewer.player,{characterId=id,pingAuthor=ping.publicId,markers=marker and {marker} or {}})
   end
  end
 end
end
Volia.UI.Requests.register('groups-ping',function(player,data,done)
 local a=actor(player)
 local point=type(data)=='table' and data.point
 if not a or GetEntityHealth(a.ped)<=0 or not Volia.Player.Actions.allows('groups:ping',{player=player,character=a.character})
  or not G.point(point) or G.distanceSquared(a.position,point)>(G.Config.pingRange+5)^2 then
  return done({ok=false,error='Точка недоступна.'})
 end
 if not Volia.Cooldowns.try('groups:ping',G.Config.pingCooldownMs,player)then return done({ok=true,cooldown=true})end
 sequence=sequence+1
 G.ensure(a.character)
 local ids={};for id in pairs(G.forCharacter(a.id))do ids[#ids+1]=id end
 pings[a.id]={id='ping:'..sequence,author=a.id,publicId=player,connection=a.connection,bucket=a.bucket,point=point,groups=ids,started=GetGameTimer()}
 publishPing(a,pings[a.id])
 done({ok=true})
end)
local function vector(p)return {x=math.floor(p.x*10+0.5)/10,y=math.floor(p.y*10+0.5)/10,z=math.floor(p.z*10+0.5)/10}end
local function update()
 local nextOnline,changed={},{}
 for _,sourceId in ipairs(GetPlayers())do
  local a=actor(tonumber(sourceId))
  if a then
   nextOnline[a.id]=a
   if not online[a.id] or online[a.id].connection~=a.connection then G.ensure(a.character);changed[a.id]=true end
  end
 end
 for id in pairs(online)do if not nextOnline[id]then changed[id]=true end end
 online=nextOnline
 for player,delivery in pairs(lastDelivery)do
  local active=online[delivery.characterId]
  if not active or active.player~=player or active.connection~=delivery.connection then lastDelivery[player]=nil end
 end
 local affected=pendingRoster;pendingRoster={}
 for id in pairs(changed)do for groupId in pairs(G.forCharacter(id))do
  for memberId in pairs(G.get(groupId).members)do if online[memberId]then affected[memberId]=true end end
 end end
 for id in pairs(affected)do if online[id]then publish(online[id].player)end end
 for id,ping in pairs(pings)do
  local a=online[ping.author]
  if not a or a.connection~=ping.connection or a.bucket~=ping.bucket or Volia.Clock.elapsed(ping.started)>=G.Config.pingLifetimeMs then pings[id]=nil end
 end
 for id,a in pairs(online)do
  local markers,candidates={},{}
  for groupId in pairs(G.forCharacter(id))do
   for memberId in pairs(G.get(groupId).members)do
    candidates[memberId]=candidates[memberId] or {};candidates[memberId][#candidates[memberId]+1]=groupId
   end
  end
  local pref=G.preferences(id)
  for memberId,shared in pairs(candidates)do
   local b=memberId~=id and online[memberId]
   if b and a.bucket==b.bucket and G.distanceSquared(a.position,b.position)<=G.Config.radius^2 then
    local _,color=G.preferred(shared,pref)
    markers[#markers+1]={id='member:'..memberId,kind='member',publicId=b.player,name=b.character.firstName..' '..b.character.lastName,point=vector(b.position),color=color,radar=G.visible(a,b,'radar'),hud=G.visible(a,b,'hud'),compass=false}
   end
  end
  for author in pairs(candidates)do
   local ping=pings[author]
   local marker=ping and pingMarker(a,ping)
   if marker then markers[#markers+1]=marker end
  end
  for i=#markers,1,-1 do local m=markers[i];if not m.radar and not m.hud and not m.compass then table.remove(markers,i)end end
  table.sort(markers,function(a,b)return a.id<b.id end)
  local previous=lastDelivery[a.player]
  local changed=not previous or previous.characterId~=id or previous.connection~=a.connection or not G.sameMarkers(previous.markers,markers)
  if changed or (#markers>0 and Volia.Clock.elapsed(previous.at)>=1000)then
   deliver(a,markers)
  end
 end
end
CreateThread(function()while true do update();Wait(G.Config.updateMs)end end)
AddEventHandler('playerDropped',function()lastDelivery[tonumber(source)]=nil end)
