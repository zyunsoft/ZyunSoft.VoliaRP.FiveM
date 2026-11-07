local Runtime=dofile('tests/lua/runtime.lua');local r=Runtime.new();local e=r.env
local saved={};local function copy(v)if type(v)~='table'then return v end;local c={};for k,x in pairs(v)do c[k]=copy(x)end;return c end
e.Volia.Persistence={Snapshots={read=function(owner,id)return copy(saved[owner..id])end,write=function(owner,id,v)saved[owner..id]=copy(v)end}}
r.load('shared/player/actions.lua');r.load('shared/player/vehicle.lua');r.load('shared/vehicle/state.lua');r.load('shared/player/groups.lua')
r.load('server/core/groups/repository.lua');r.load('server/core/groups/service.lua')
local G=e.Volia.Groups
local chars={};local connections={};local positions={};local buckets={}
for i=1,4 do chars[i]={id='char'..i,firstName='Ім’я '..i,lastName='Тест',status=2};connections[i]={};positions[i]={x=0,y=0,z=0};buckets[i]=0;r.players[i]='P'..i end
local g1,g2=G.ensure(chars[1]),G.ensure(chars[2]);G.ensure(chars[3]);G.ensure(chars[4])
assert(g1.id~=g2.id and G.ensure(chars[1])==g1)
assert(G.join(g1.id,chars[2]) and G.join(g2.id,chars[1]))
assert(not G.join(g1.id,chars[2]) and not G.remove(g1.id,'char1'))
assert(G.savePreferences('char1',{order={g2.id,g1.id},colors={[g1.id]='#ff0000',[g2.id]='#0000ff'}}))
local _,color=G.preferred(G.common('char1','char2'),G.preferences('char1'));assert(color=='#0000ff')
assert(not G.savePreferences('char1',{order={g1.id,g1.id},colors={}}))
assert(not G.savePreferences('char1',{order={'outsider'},colors={}}))
assert(not G.savePreferences('char1',{order={},colors={[g1.id]='red'}}))
assert(G.Repository.load()[g1.id].members.char2 and G.Repository.preferences('char1').order[1]==g2.id,'Durable adapter retains membership and personal priority')
G.registerType('faction');assert(G.create('faction:police','faction','char3','Поліція'))
local handlers={};local confirmation
 e.Volia.UI.Requests={register=function(name,fn)handlers[name]=fn end}
 e.Volia.Player.Context={getPlaying=function(player)return chars[player],connections[player]end}
 e.Volia.Player.Chat={notice=function()end}
 e.Volia.ConfirmationRequests={register=function(_,definition)confirmation=definition end,create=function()return 'invitation' end}
 r.load('shared/core/cooldowns.lua')
 e.GetPlayerPed=function(player)return player end;e.DoesEntityExist=function(entity)return chars[entity]~=nil end
 e.GetEntityHealth=function()return 200 end;e.GetEntityCoords=function(entity)return positions[entity]end
 e.GetPlayerRoutingBucket=function(player)return buckets[player]end
r.load('server/features/player/groups.lua')
local function request(name,player,data)local result;handlers[name](player,data,function(v)result=v end);return result end
local function last(player)
 for i=#r.sent,1,-1 do local item=r.sent[i];if item.event=='volia:groups:markers' and item.player==player then return item.args[1].markers end end
end
r.advance(1)
assert(#last(1)==1 and last(1)[1].publicId==2 and last(1)[1].color=='#0000ff')
assert(#last(3)==0,'Outsiders never receive positions')
positions[2].x=501;r.advance(500);assert(#last(1)==0,'500 m membership visibility boundary')
positions[2].x=5;buckets[2]=1;r.advance(500);assert(#last(1)==0,'Routing buckets remain isolated')
buckets[2]=0
assert(not request('groups-remove',2,{groupId=g1.id,memberId='char1'}).ok,'Member cannot remove owner')
assert(not request('groups-remove',3,{groupId=g1.id,memberId='char2'}).ok,'Outsider cannot remove another member')
assert(not request('groups-ping',1,{point={x=400,y=0,z=0}}).ok,'Server rejects remote forged ping')
assert(not request('groups-ping',1,{point={x=0/0,y=0,z=0}}).ok)
positions[2].x=600
assert(request('groups-ping',1,{point={x=250,y=0,z=0}}).ok)
local immediate=false;for _,marker in ipairs(last(1))do if marker.kind=='ping'then immediate=true end end
assert(immediate,'Accepted pings are delivered immediately without waiting for the 500 ms roster sampler')
assert(request('groups-ping',1,{point={x=250,y=0,z=0}}).cooldown,'Shared ping cooldown blocks repeated packets')
r.advance(500)
assert(#last(2)==1 and last(2)[1].kind=='ping','Ping radius is measured from point, not sender')
assert(#last(3)==0)
r.advance(5000);assert(#last(2)==0,'Pings expire without refresh extending lifetime')
positions[2].x=5
local release=G.registerVisibilityPolicy('concealment',function(_,target,channel)return target.id~='char2' or channel~='radar' end)
r.advance(500);assert(last(1)[1].radar==false and last(1)[1].hud==true,'Radar-only concealment remains server-owned')
release()
assert(request('groups-remove',2,{groupId=g1.id,leave=true}).ok)
assert(G.forCharacter('char2')[g2.id] and not G.forCharacter('char2')[g1.id],'Leaving preserves own group')
assert(request('groups-remove',2,{groupId=g2.id,memberId='char1'}).ok)
r.advance(500);assert(#last(1)==0,'Membership revocation removes positions')
assert(not confirmation.validate({initiator={player=1},recipient={player=3},data={groupId=g2.id}}),'Only owner can invite')
print('PASS: durable character groups, multiple memberships, priorities, authorization, radius, routing, ping expiry and visibility policy')

-- Core membership changes must refresh OOC rosters without going through NUI handlers.
local sent=#r.sent
assert(G.join(g1.id,chars[2]));r.advance(500)
local refreshed=false
for i=sent+1,#r.sent do if r.sent[i].event=='volia:groups:state' and r.sent[i].player==2 then refreshed=true end end
assert(refreshed,'Core changes publish updated rosters')
assert(G.savePreferences('char2',{order={g1.id},colors={[g1.id]='#abcdef'}}))
assert(G.remove(g1.id,'char2'))
assert(G.preferences('char2').colors[g1.id]==nil,'Leaving removes stale per-group preferences')
assert(G.join(g1.id,chars[2]));r.advance(500)
assert(request('groups-ping',1,{point={x=10,y=0,z=0}}).ok);r.advance(500)
local function deliveries()
 local n=0;for _,item in ipairs(r.sent)do if item.event=='volia:groups:markers' and item.player==1 then n=n+1 end end;return n
end
local delivered=deliveries();r.advance(500)
assert(deliveries()==delivered,'TTL countdown alone does not force a network packet')
r.advance(500);assert(deliveries()==delivered+1,'Unchanged markers retain a one-second heartbeat')
-- Disjoint groups should not compare each viewer against every active ping.
for i=5,104 do
 chars[i]={id='char'..i,firstName='Тест',lastName=tostring(i)};connections[i]={};positions[i]={x=0,y=0,z=0};buckets[i]=0;r.players[i]='P'..i
 G.ensure(chars[i]);assert(request('groups-ping',i,{point={x=10,y=0,z=0}}).ok)
end
local comparisons=0;local distance=G.distanceSquared
G.distanceSquared=function(a,b)comparisons=comparisons+1;return distance(a,b)end
r.advance(500)
assert(comparisons<400,'Disjoint ping work is proportional to shared memberships, not all player pairs')
G.distanceSquared=distance
assert(G.point({x=0,y=0,z=0}) and not G.point({x=0,y=0,z=0,payload={}}))
assert(not G.point({x=math.huge,y=0,z=0}))
print('PASS: core roster notifications, preference cleanup, TTL heartbeat and bounded candidate work')
local limit=G.Config.maxGroups;G.Config.maxGroups=2
local fresh={id='fresh',firstName='Новий',lastName='Гравець'}
assert(G.create('faction:fresh','faction',fresh.id,'Нова фракція'))
assert(not G.create('faction:extra','faction',fresh.id,'Друга фракція'),'Reserve one membership for the personal group')
assert(G.ensure(fresh) and not G.canJoin(g1.id,fresh.id),'Personal group survives the maximum membership boundary')
G.Config.maxGroups=limit
print('PASS: core creation and join enforce the same membership limit')

r.advance(1001);buckets[2]=9
local beforePing=#r.sent
assert(request('groups-ping',1,{point={x=10,y=0,z=0}}).ok)
for i=beforePing+1,#r.sent do
 local packet=r.sent[i]
 if packet.event=='volia:groups:markers' and packet.player==2 then
  assert(#packet.args[1].markers==0,'A changed bucket may clear an old ping but cannot receive new coordinates from the periodic cache')
 end
end
buckets[2]=0
assert(request('groups-ping',2,{point={x=10,y=0,z=0}}).ok)
local partial
for i=#r.sent,1,-1 do local packet=r.sent[i]
 if packet.event=='volia:groups:markers' and packet.player==1 then partial=packet.args[1];break end
end
assert(partial.pingAuthor==2 and #partial.markers==1 and partial.markers[1].publicId==2,'Immediate delivery carries only the changed author, leaving other TTLs and heartbeat unchanged')
print('PASS: immediate ping delivery checks fresh dimensions and sends one author per packet')
