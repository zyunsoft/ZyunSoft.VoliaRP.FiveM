local Runtime=dofile('tests/lua/runtime.lua')
local r=Runtime.new();local e=r.env
local vector={}
vector.__sub=function(a,b)return setmetatable({x=a.x-b.x,y=a.y-b.y,z=(a.z or 0)-(b.z or 0),kind='vector3'},vector)end
vector.__len=function(a)return math.sqrt(a.x*a.x+a.y*a.y+(a.z or 0)^2)end
e.vec3=function(x,y,z)return setmetatable({x=x,y=y,z=z,kind='vector3'},vector)end
e.vec2=function(x,y)return {x=x,y=y,kind='vector2'}end
e.type=function(value)return type(value)=='table' and (value.kind=='vector2' or value.kind=='vector3') and value.kind or type(value)end
e.Volia.Map={}
local coords=e.vec3(0,0,0)
local exists,hidden,paused=true,false,false
local island,radarWrites,bigmap={},0,{}
e.GetCurrentResourceName=function()return 'volia-assets'end
e.PlayerPedId=function()return 1 end;e.DoesEntityExist=function()return exists end
e.GetEntityCoords=function()return coords end;e.NetworkIsSessionStarted=function()return true end
e.IsRadarHidden=function()return hidden end;e.IsPauseMenuActive=function()return paused end
e.GetHashKey=function(value)return value end
e.SetUseIslandMap=function(value)island[#island+1]=value end
e.SetBigmapActive=function(a,b)bigmap={a,b}end
e.SetRadarAsExteriorThisFrame=function()end
e.SetRadarAsInteriorThisFrame=function(hash,x,y,heading,zoom)
 assert(hash=='interior' and x==0 and y==0 and heading==10 and zoom==2,'Invalid dynamic values fall back to the registered profile')
 radarWrites=radarWrites+1
end
assert(loadfile('txData/server/resources/volia-assets/client/core/map.lua','t',e))()
local map=e.Volia.Map
assert(not map.register({name='bad',kind='island',center=e.vec3(0/0,0,0)}))
assert(map.register({name='ship',kind='radar',center=e.vec3(0,0,0),interior='interior',enterRadius=10,exitRadius=20,heading=370,zoom=2,
 getZoom=function()return math.huge end,getRadarOrigin=function()return e.vec2(0/0,0)end}))
assert(map.register({name='island',kind='island',center=e.vec3(100,0,0),enterRadius=10,exitRadius=20}))
r.advance(251);assert(map.getActiveProfile()=='ship' and radarWrites>0)
coords=e.vec3(15,0,0);r.advance(500);assert(map.getActiveProfile()=='ship','Exit radius avoids boundary flicker')
hidden=true;local before=radarWrites;r.advance(500);assert(radarWrites==before,'Hidden radar skips interior frame calls')
hidden=false;paused=true;r.advance(500);assert(radarWrites==before,'Pause map skips interior frame calls')
paused=false;r.advance(500);assert(radarWrites>before)
coords=e.vec3(100,0,0);r.advance(500);assert(map.getActiveProfile()=='island' and island[#island]==true)
exists=false;r.advance(500);assert(map.getActiveProfile()==nil and island[#island]==false,'Missing ped clears stale island mode')
exists=true;r.advance(500);assert(map.getActiveProfile()=='island')
r.emit('onClientResourceStop',0,'volia-assets');before=#island;r.advance(1000)
assert(#island==before and island[#island]==false,'A suspended profile poll cannot reactivate the island after shutdown')
assert(not bigmap[1] and not bigmap[2])
assert(not map.register({name='late',kind='island',center=e.vec3(0,0,0)}))
print('PASS: map profile validation, finite dynamic values, hysteresis, hidden/pause cost, missing ped and restart lifecycle')
