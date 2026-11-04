local Runtime=dofile('tests/lua/runtime.lua')
local r=Runtime.new();local e=r.env
r.load('shared/world/zones.lua')
local Zones=e.Volia.World.Zones
Zones.isLocalGhost=function()return false end
local players,pool={},{}
e.GlobalState={}
for i=1,20 do players[#players+1]=i;e.GlobalState[Zones.StatePrefix..i]={type='green'}end
for i=1,1020 do pool[#pool+1]=i end
local reads,pairsByFrame=0,{}
e.PlayerId=function()return 0 end;e.PlayerPedId=function()return 2000 end
e.GetActivePlayers=function()return players end;e.GetPlayerServerId=function(id)return id end;e.GetPlayerPed=function(id)return id end
e.GetGamePool=function(kind)return kind=='CPed'and pool or{}end
e.DoesEntityExist=function(entity)return entity~=0 end
e.GetEntityCoords=function(entity)
 reads=reads+1
 if entity<=20 then return{x=entity-1,y=0,z=0}end
 if entity==21 then return{x=99,y=0,z=0}end
 if entity==22 then return{x=100,y=0,z=0}end
 if entity==23 then return{x=0,y=0,z=101}end
 return{x=entity*1000,y=0,z=0}
end
e.IsEntityAPed=function()return true end;e.GetVehiclePedIsIn=function()return 0 end
e.SetEntityNoCollisionEntity=function(a,b,frameOnly)
 assert(frameOnly and a~=b)
 local frame=r.now;local seen=pairsByFrame[frame]or{};pairsByFrame[frame]=seen
 local key=a..':'..b;assert(not seen[key],'A directed collision pair must only be written once per frame');seen[key]=true
end
r.load('client/features/zones/ghost.lua');r.advance(1)
assert(reads==1020,'A scan must sample each entity once, independent of the number of Green actors')
for _,pairs in pairs(pairsByFrame)do
 assert(pairs['1:21']and not pairs['1:22']and not pairs['1:23'],'Spatial buckets must preserve exact 3D distance and the 100 m boundary')
end
local before=reads;r.advance(100);assert(reads==before,'Collision frames must not rescan entity positions')
r.emit('onClientResourceStop',0,'volia')
print('PASS: 20 Green actors / 1020 entities use 1020 position reads per scan; exact distances and unique collision pairs preserved')
