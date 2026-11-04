local Runtime=dofile('tests/lua/runtime.lua')
local function fixture()
 local r=Runtime.new();local e=r.env
 local s={alive=true,position={x=0,y=0,z=1},rotation={x=0,y=180,z=30},nodes={},entities={},calls=0,moves={},onWheels=false}
 e.GetEntityCoords=function(entity)return entity==10 and s.position or s.entities[entity].position end
 e.GetEntityRotation=function()return s.rotation end
 e.GetEntityModel=function()return 100 end
 e.GetModelDimensions=function()return {x=-1,y=-2,z=-1},{x=1,y=2,z=1}end
 e.GetGamePool=function(pool)local result={};for id,entity in pairs(s.entities)do if entity.pool==pool then result[#result+1]=id end end;return result end
 e.DoesEntityExist=function()return true end
 e.GetVehiclePedIsIn=function(ped)return s.entities[ped].occupant and 10 or 0 end
 e.GetWaterHeightNoWaves=function(x)return s.waterAt==x,2 end
 e.RequestCollisionAtCoord=function()end
 e.GetNthClosestVehicleNodeWithHeading=function(_,_,_,index)local n=s.nodes[index];return n~=nil,n,n and n.heading end
 e.SetEntityCoordsNoOffset=function(_,x,y,z)s.position={x=x,y=y,z=z};s.moves[#s.moves+1]=s.position end
 e.SetEntityRotation=function(_,x,y,z)s.rotation={x=x,y=y,z=z}end
 e.SetEntityVelocity=function(_,x,y,z)assert(x==0 and y==0 and z==0)end
 e.ActivatePhysics=function()end
 e.GetEntitySpeed=function()return s.speed or 0 end
 e.GetEntityUprightValue=function()return s.upright or (s.onWheels and 0.95 or 0.5) end
 e.IsVehicleOnAllWheels=function()return s.onWheels and not s.noContact and e.GetGameTimer()>=(s.contactAt or 0) end
 e.SetVehicleOnGroundProperly=function()
  s.calls=s.calls+1
  if s.cancel then s.alive=false end
  s.onWheels=not s.failAll and (not s.failOrigin or s.position.x~=0)
  if s.onWheels then s.rotation.x=12;s.rotation.y=3 end
  return s.onWheels and not s.nativeFailure
 end
 -- Recovery must not depend on transient shape-test handles or disable world physics.
 e.StartShapeTestLosProbe=function()error('Unexpected terrain scan')end
 e.StartShapeTestBox=function()error('Unexpected box scan')end
 e.SetEntityCollision=function()error('Do not disable collisions')end
 e.FreezeEntityPosition=function()error('Do not freeze recovered vehicles')end
 r.load('shared/player/vehicle.lua');r.load('client/features/vehicle/placement.lua')
 function s.run()
  r.call(function()s.success,s.reason=e.Volia.Vehicle.placeOnWheels(10,function()return s.alive end);s.done=true end)
 end
 return r,e,s
end
local r,e,s=fixture();s.run();r.advance(300)
assert(s.success and s.calls==1 and #s.moves==0,'Recover on the spot without relocating a supported car')
assert(s.rotation.x==12 and s.rotation.y==3,'Let GTA align wheels with the actual slope')

r,e,s=fixture();s.upright=0.65
s.run();r.advance(300)
assert(s.success and #s.moves==0,'All-wheel support on a slope is valid without forcing a nearly horizontal body')
r,e,s=fixture();s.upright=-0.5
s.run();r.advance(1000)
assert(not s.success,'An inverted vehicle cannot count as recovered')

r,e,s=fixture();s.nativeFailure=true;s.contactAt=300
s.run();r.advance(250)
assert(not s.done,'Wait for actual wheel contact after an unsuccessful native return')
r.advance(350)
assert(s.success and s.calls==1 and #s.moves==0,'Settled recovery succeeds despite a false native return, without relocation or rollback')

r,e,s=fixture();s.nativeFailure=true;s.noContact=true
s.run();r.advance(1000)
assert(s.done and not s.success and s.reason=='wheel_support','False native return without wheel support remains a failure')

r,e,s=fixture();s.failOrigin=true
s.nodes={{x=20,y=0,z=1,heading=90},{x=8,y=0,z=1,heading=45}}
s.run();r.advance(1000)
assert(s.success and s.calls==2 and s.position.x==8,'An unsupported gully relocates to the nearest road candidate')
assert(s.rotation.z==45,'Use the road direction when recovering on a road')

for _,pool in ipairs({'CPed','CVehicle'})do
 r,e,s=fixture();s.failOrigin=true
 s.nodes={{x=8,y=0,z=1,heading=0},{x=20,y=0,z=1,heading=90}}
 s.entities[20]={pool=pool,position={x=8,y=0,z=1}}
 s.run();r.advance(1000)
 assert(s.success and s.position.x==20,'Do not relocate onto '..pool)
end
r,e,s=fixture();s.failOrigin=true;s.waterAt=8
s.nodes={{x=8,y=0,z=1,heading=0},{x=20,y=0,z=1,heading=0}}
s.run();r.advance(1000)
assert(s.success and s.position.x==20,'Skip flooded road points')

r,e,s=fixture();s.failAll=true
s.nodes={{x=100,y=0,z=1,heading=0},{x=10,y=0,z=50,heading=0}}
s.run();r.advance(1000)
assert(not s.success and s.calls==1 and s.position.x==0 and s.rotation.y==180,'Keep authorization bounds and restore a failed recovery')

r,e,s=fixture();s.noContact=true
s.run();r.advance(1000)
assert(s.done and not s.success and s.reason=='wheel_support','Grounding success without actual wheel contact is not recovery')
r,e,s=fixture();s.cancel=true;s.nodes={{x=8,y=0,z=1,heading=0}}
s.run();r.advance(1000)
assert(not s.success and s.calls==1 and #s.moves==0,'Cancellation prevents subsequent relocation and rollback mutations')

r,e,s=fixture();s.noContact=true
for i=1,8 do s.nodes[i]={x=i*6,y=0,z=1,heading=0}end
s.run();r.advance(6000)
assert(s.done and not s.success and s.calls<=9,'Unsupported recovery has a bounded duration and candidate count')
print('PASS: native wheel placement, slopes, nearest road, occupied and flooded points, bounds, confirmation and cancellation')
