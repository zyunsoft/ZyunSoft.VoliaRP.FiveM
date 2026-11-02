local Runtime=dofile('tests/lua/runtime.lua')
local function fixture()
 local r=Runtime.new();local e=r.env
 local s={alive=true,handles={},peds={},occupants={},probes=0}
 e.GetEntityCoords=function(entity)return s.peds[entity] or {x=0,y=0,z=1}end
 e.GetEntityHeading=function()return 0 end
 e.GetNthClosestVehicleNodeWithHeading=function(_,_,_,index)
 local node=s.nodes and s.nodes[index]
 return node~=nil,node,node and node.heading
 end
 e.RequestCollisionAtCoord=function()s.streaming=(s.streaming or 0)+1 end
 e.GetEntityModel=function()return 100 end
 e.GetModelDimensions=function()return {x=-1,y=-2,z=-1},{x=1,y=2,z=1}end
 e.DoesEntityExist=function()return true end
 e.GetVehiclePedIsIn=function(ped)return s.occupants[ped] and 10 or 0 end
 e.GetGamePool=function()local p={};for id in pairs(s.peds)do p[#p+1]=id end;return p end
 e.GetWaterHeightNoWaves=function()return s.water,0.5 end
 local function handle(value)value.created=r.now;s.probes=s.probes+1;s.handles[s.probes]=value;return s.probes end
 e.StartShapeTestLosProbe=function(x,y,top,_,_,bottom)return handle({ground=true,x=x,y=y,top=top,bottom=bottom})end
 e.StartShapeTestBox=function(x,y,z,_,_,_,_,_,_,_,flags)return handle({x=x,y=y,z=z,flags=flags})end
 e.GetShapeTestResult=function(id)
  local p=s.handles[id]
  if s.pending or(s.async and r.now-p.created<16)then return 1 end
  if s.cancelOnProbe then s.alive=false end
  if p.ground then
   local groundZ=s.terrainHeight and s.terrainHeight(p.x,p.y) or s.roadHeight and (p.x>15 and (s.roadHeight+(s.roadSlope or 0)*p.y+(s.roadStep and p.y>0 and 2 or 0)) or 0) or 0
   local hit=not s.noGround and not(s.noTerrain and p.top>20) and groundZ<=p.top and groundZ>=p.bottom
   return 2,hit,{x=p.x,y=p.y,z=groundZ},{x=0,y=0,z=s.normalZ or 1}
  end
  if p.flags==2 then return 2,s.dropVehicle or false end
  return 2,s.blockAll or (s.blockAt and s.blockAt(p.x,p.y)) or (s.blockRadius and p.x*p.x+p.y*p.y<s.blockRadius*s.blockRadius) or false
 end
 r.load('shared/player/vehicle.lua');r.load('client/features/vehicle/placement.lua')
 function s.search()
  r.call(function()s.target=e.Volia.Vehicle.findFlipPlacement(10,function()return s.alive end);s.done=true end)
 end
 return r,e,s
end
local r,e,s=fixture();s.search();r.advance(200)
assert(s.target and s.target.x==0 and s.target.y==0,'Keep a clear original position')
r,e,s=fixture();s.blockRadius=1.5;s.search();r.advance(200)
assert(s.target and math.abs(s.target.x-2)<0.001 and s.target.y==0,'Search the closest rings before farther positions')
for _,flag in ipairs({'blockAll','noGround','water','dropVehicle'})do
 r,e,s=fixture();s[flag]=true;s.search();r.advance(500)
 assert(s.done and not s.target,'No unverified placement: '..flag)
end
r,e,s=fixture();s.normalZ=0.4;s.search();r.advance(500);assert(not s.target,'Reject steep support')
r,e,s=fixture();s.peds[1]={x=0,y=0,z=1};s.search();r.advance(200)
assert(s.target and math.abs(s.target.x)>=2,'Never place the body on a nearby pedestrian')
r,e,s=fixture();s.peds[1]={x=0,y=0,z=1};s.occupants[1]=true;s.search();r.advance(200)
assert(s.target and s.target.x==0,'Passengers in the same vehicle do not block placement')
r,e,s=fixture();s.pending=true;s.search();r.advance(6000)
assert(s.done and not s.target and s.probes<300,'Unfinished physics probes have a bounded deadline and workload')
r,e,s=fixture();s.cancelOnProbe=true;s.search();r.advance(200)
assert(s.done and not s.target,'Ownership or lifecycle loss cancels the search')
print('PASS: nearest safe placement, original position, collision, water, slope, pedestrians, passengers, deadlines and cancellation')

r,e,s=fixture();s.noTerrain=true;s.blockRadius=14;s.roadHeight=10;s.nodes={{x=20,y=0,z=10,heading=90},{x=40,y=0,z=10,heading=0}}
s.search();r.advance(500)
assert(s.target and s.target.x==20 and s.target.heading==90 and s.target.z>10,'A road above a gully uses its own height and heading beyond the local radius')
r,e,s=fixture();s.noTerrain=true;s.blockRadius=14;s.nodes={{x=100,y=0,z=0,heading=0}}
s.search();r.advance(500);assert(not s.target,'Never teleport beyond the authorized rescue range')
r,e,s=fixture();s.noTerrain=true;s.blockRadius=14;s.nodes={{x=20,y=0,z=40,heading=0}}
s.search();r.advance(500);assert(not s.target,'Reject road nodes on an excessive vertical level')

r,e,s=fixture();s.noTerrain=true;s.blockRadius=14;s.roadHeight=10;s.roadSlope=0.3;s.nodes={{x=20,y=0,z=10,heading=0}}
s.search();r.advance(500)
assert(s.target and s.target.x==20,'A smooth road incline is not rejected by the flat-ground tolerance')
r,e,s=fixture();s.noTerrain=true;s.blockRadius=14;s.roadHeight=10;s.roadStep=true;s.nodes={{x=20,y=0,z=10,heading=0}}
s.search();r.advance(500);assert(not s.target,'A discontinuous rock ledge does not pass as a road incline')


-- A gully need not have a road node. Nearby safe terrain may sit above the car.
r,e,s=fixture();s.blockRadius=14
s.terrainHeight=function(x,y)return x*x+y*y>14*14 and 10 or 0 end
s.search();r.advance(1000)
assert(s.target and s.target.z>10 and s.streaming>0,'Search surrounding terrain above the original ray height without road nodes')
assert(s.target.x*s.target.x+s.target.y*s.target.y<=e.Volia.Vehicle.flipPlacementSearchRadius^2)
-- Prefer the close flat shelf when everything directly below/around the vehicle is blocked.
r,e,s=fixture();s.blockRadius=14
s.terrainHeight=function(x,y)return x*x+y*y>14*14 and 10 or 0 end
s.blockAll=true;s.search();r.advance(1000)
assert(s.done and not s.target,'Off-road rescue never bypasses solid-volume clearance')
r,e,s=fixture();s.blockRadius=14;s.terrainHeight=function(x,y)return 2*y end
s.search();r.advance(1000)
assert(s.done and not s.target,'A steep gully is not a safe parking surface')
print('PASS: collision streaming and off-road elevated terrain rescue with bounded safe placement')

r,e,s=fixture();s.blockRadius=14;s.async=true
e.Wait=function(ms)return coroutine.yield(ms==0 and 16 or ms)end
s.terrainHeight=function(x,y)return x*x+y*y>14*14 and 10 or 0 end
s.search();r.advance(6000)
assert(s.done and s.target and s.target.z>10,'A realistic asynchronous 60 FPS search reaches elevated terrain before its shared deadline')
print('PASS: off-road recovery fits the bounded real-frame asynchronous search budget')


-- Nearby support must not disappear just because it is above the old ray origin.
r,e,s=fixture();s.blockAt=function(x,y)return x<3.5 end;s.nodes={{x=20,y=0,z=4,heading=0}}
s.terrainHeight=function(x,y)return x>2.5 and 4 or 0 end
s.search();r.advance(1000)
assert(s.target and math.abs(s.target.x-4)<0.001 and math.abs(s.target.y)<0.001,
 'A shelf four metres away is preferred over a far rescue road even when it is above the overturned car')

r,e,s=fixture();s.terrainHeight=function(x,y)return 3+0.4*x end
s.search();r.advance(1000)
assert(s.target and s.target.x==0 and s.target.y==0,
 'A continuous mountain incline with higher footprint corners can be flipped in place')

r,e,s=fixture();s.blockRadius=8.5;s.async=true
e.Wait=function(ms)return coroutine.yield(ms==0 and 16 or ms)end
s.terrainHeight=function(x,y)return x*x+y*y>8.5*8.5 and 4 or 0 end
s.nodes={{x=20,y=0,z=4,heading=0}}
s.search();r.advance(6000)
assert(s.done and s.target and s.target.x*s.target.x+s.target.y*s.target.y<=10.01^2,
 'At real-frame probe latency the search still checks nearby shelves before jumping past the former local-phase deadline')
assert(r.now>=e.Volia.Vehicle.flipPlacementSearchMilliseconds,'Test advances past the complete bounded search window')
print('PASS: nearby elevated mountain shelves, in-place inclines and distance ordering at realistic probe latency')
