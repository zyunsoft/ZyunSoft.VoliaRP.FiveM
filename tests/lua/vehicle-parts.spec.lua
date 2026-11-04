local Runtime=dofile('tests/lua/runtime.lua')
local r=Runtime.new();local e=r.env
r.load('shared/player/vehicle.lua');r.load('shared/vehicle/state.lua')
local V=e.Volia.Vehicle
local origin={x=100,y=200,z=10};local angle=0;local at;local missing,broken;local rearEngine=false
local unnamed,centered=false,false
local function world(x,y,z)
 local c,s=math.cos(angle),math.sin(angle)
 return{x=origin.x+x*c-y*s,y=origin.y+x*s+y*c,z=origin.z+z}
end
e.GetEntityCoords=function(entity)return entity==1 and at or origin end
e.GetEntityModel=function()return 100 end
e.GetIsDoorValid=function(_,index)return index~=missing end
e.IsVehicleDoorDamaged=function(_,index)return index==broken end
e.GetEntryPositionOfDoor=function(_,index)
 assert(math.type(index)=='integer')
 return world(index%2==0 and -1.2 or 1.2,index<2 and 0.8 or -0.8,-0.5)
end
e.GetEntityBoneIndexByName=function(_,name)
 if unnamed and (name=='boot' or name=='bonnet')then return -1 end
 for index,bone in pairs(V.State.doorBones)do if name==bone then return index==missing and -1 or index end end
 return -1
end
e.GetWorldPositionOfEntityBone=function(_,index)return world(0,centered and 0 or (index==4 and (rearEngine and -1.0 or 1.0) or -1.5),1)end
e.GetModelDimensions=function()return{x=-1,y=-2.6,z=-0.5},{x=1,y=2.8,z=1.2}end
e.GetOffsetFromEntityGivenWorldCoords=function(_,x,y,z)
 local dx,dy=x-origin.x,y-origin.y;local c,s=math.cos(angle),math.sin(angle)
 return setmetatable({},{__index={x=dx*c+dy*s,y=-dx*s+dy*c,z=z-origin.z},
  __newindex=function()error('Native vector3 components are read-only')end})
end
e.GetOffsetFromEntityInWorldCoords=function(_,x,y,z)return world(x,y,z)end
r.load('client/core/vehicle/parts.lua')
for _,heading in ipairs({0,math.pi/2,math.pi})do
 angle=heading
 for index=0,3 do
  at=e.GetEntryPositionOfDoor(20,index)
  assert(V.Parts.inReach(1,20,index+0.0),'Actual door entry point remains reachable at every heading')
  assert(not V.Parts.inReach(1,20,index%2==0 and index+1 or index-1),'Opposite-side door cannot be reached through the body')
 end
 at=world(0,3.2,0);assert(V.Parts.inReach(1,20,4) and not V.Parts.inReach(1,20,5),'Front position offers hood only')
 at=world(0,-3.0,0);assert(V.Parts.inReach(1,20,5) and not V.Parts.inReach(1,20,4),'Rear position offers boot only')
 at=world(0,-3.0,3);assert(not V.Parts.inReach(1,20,5),'An actor on another vertical level cannot reach the boot')
end
rearEngine=true;at=world(0,-3,0)
assert(V.Parts.inReach(1,20,4),'Rear-mounted bonnet follows model geometry instead of a front-only assumption')
missing=5;assert(not V.Parts.inReach(1,20,5),'Missing part has no interaction anchor')
broken=4;assert(not V.Parts.inReach(1,20,4),'Broken part has no interaction anchor')
assert(not V.Parts.inReach(1,20,7),'Unmapped alias is not interactable')
print('PASS: model-specific part reach, vehicle rotation, opposite sides, rear engine, height and unavailable parts')

missing,broken=nil,nil
local calls={}
e.TaskOpenVehicleDoor=function(ped,vehicle,timeout,seat,speed)
 assert(ped==1 and vehicle==20 and timeout==5000 and speed==1.0 and math.type(seat)=='integer')
 calls[#calls+1]=seat
end
for index=0,3 do assert(V.Parts.openDoor(1,20,index+0.0));assert(calls[#calls]==index-1)end
assert(not V.Parts.openDoor(1,20,4) and not V.Parts.openDoor(1,20,5),'Lids never pass through the seat-based GTA task')
for index=0,5 do
 local point=V.Parts.clearancePoint(20,index)
 assert(point)
 local offset=e.GetOffsetFromEntityGivenWorldCoords(20,point.x,point.y,point.z)
 if index<4 then assert(math.abs(offset.x)>=2.2)else assert(math.abs(offset.y)>3)end
end
print('PASS: native door task seat mapping and clearance outside moving panels')
for _,heading in ipairs({0,math.pi/2,math.pi})do
 angle=heading;unnamed=true
 at=world(0,-3,0)
 assert(V.Parts.inReach(1,20,5),'A native-valid boot without a named bone remains reachable behind the car')
 at=world(0,3.2,0)
 assert(V.Parts.inReach(1,20,4),'A native-valid bonnet without a named bone remains reachable at the front')
 unnamed=false;centered=true;at=world(0,-3,0)
 assert(V.Parts.inReach(1,20,5),'A boot pivot at the origin cannot move its interaction to the front')
 centered=false
end
assert(V.Parts.interactionAnimation(4,true).name=='open_trunk_rushed' and V.Parts.interactionAnimation(5,false).name=='close_trunk')
assert(not V.Parts.interactionAnimation(0,true),'Passenger doors keep the native seat task')
print('PASS: native-valid unnamed lids, centered boot pivots and stock lid clips')

for _,heading in ipairs({0,math.pi/2,math.pi})do
 angle=heading
 local clearance=world(-3.0,0.8,-0.5)
 at=world(-2.7,0.8,-0.5)
 assert(not V.Parts.inReach(1,20,0),'The menu radius is not expanded for distant actors')
 assert(V.Parts.inReach(1,20,0,clearance),'The active action permits its planned clearance path at every heading')
 at=world(-2.7,1.6,-0.5)
 assert(not V.Parts.inReach(1,20,0,clearance),'Walking sideways off the clearance path remains an interruption')
 at=world(-3.5,0.8,-0.5)
 assert(not V.Parts.inReach(1,20,0,clearance),'Walking beyond the clearance destination remains an interruption')
end
print('PASS: bounded clearance path, unchanged menu reach and off-path cancellation')

for index,side in pairs({[0]='ds',[1]='ps',[2]='rds',[3]='rps'})do
 local clip=V.Parts.interactionAnimation(index,false)
 assert(clip.dictionary=='veh@std@'..side..'@enter_exit' and clip.name=='d_close_out','Each passenger door has the matching stock exterior closing clip')
end
