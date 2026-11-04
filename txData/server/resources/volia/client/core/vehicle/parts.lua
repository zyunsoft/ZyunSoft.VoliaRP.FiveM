-- Physical interaction anchors belong to the vehicle core, independently of menus.
local V=Volia.Vehicle
local Parts={};V.Parts=Parts
function Parts.point(vehicle,index)
 if not V.State.integer(index,0,5) or not V.State.hasIntactDoor(vehicle,index)then return end
 index=math.floor(index)
 if index<4 then
  -- Entry anchors stay beside the body when the door swings open.
  local point=GetEntryPositionOfDoor(vehicle,index)
  local center=GetEntityCoords(vehicle)
  if point and (point.x-center.x)^2+(point.y-center.y)^2+(point.z-center.z)^2<=64 then return point end
  return
 end
 local bone=GetEntityBoneIndexByName(vehicle,V.State.doorBones[index])
 local low,high=GetModelDimensions(GetEntityModel(vehicle))
 local front=index==4
 if bone>=0 then
  local point=GetWorldPositionOfEntityBone(vehicle,bone)
  local offset=GetOffsetFromEntityGivenWorldCoords(vehicle,point.x,point.y,point.z)
  -- Some valid lids lack a named bone or place its pivot at the model origin.
  -- In those cases use the conventional end, not an inaccessible/missing point.
  if math.abs(offset.y)>0.25 then front=offset.y>0 end
 end
 -- Reach a lid from the end of the body, not its hinge near the windscreen.
 -- Use its model position: rear engine covers need not be at the front.
 local edge=front and high.y or low.y
 return GetOffsetFromEntityInWorldCoords(vehicle,0.0,edge,low.z+0.5)
end

function Parts.interactionAnimation(index,open)
 if V.State.integer(index,0,3) and not open then
  local sides={[0]='ds',[1]='ps',[2]='rds',[3]='rps'}
  return {dictionary='veh@std@'..sides[index]..'@enter_exit',name='d_close_out'}
 end
 if index~=4 and index~=5 then return end
 return {dictionary='anim@scripted@hs4f@ig14_open_car_trunk@male@',
  name=open and 'open_trunk_rushed' or 'close_trunk'}
end
function Parts.inReach(ped,vehicle,index,clearance)
 local point=Parts.point(vehicle,index)
 if not point then return false end
 local at=GetEntityCoords(ped)
 if math.abs(at.z-point.z)>V.Doors.reachHeight then return false end
 if (at.x-point.x)^2+(at.y-point.y)^2<=V.Doors.reachDistance^2 then return true end
 if not clearance then return false end
 -- An authorized action may step beyond the menu radius to clear a wide
 -- moving panel. Allow only the narrow segment to its planned destination.
 local dx,dy=clearance.x-point.x,clearance.y-point.y
 local lengthSquared=dx*dx+dy*dy
 if lengthSquared<=0.000001 then return false end
 local t=math.max(0,math.min(1,((at.x-point.x)*dx+(at.y-point.y)*dy)/lengthSquared))
 return (at.x-point.x-dx*t)^2+(at.y-point.y-dy*t)^2<=0.35^2
end

-- Resolve direction from the actor's actual arrival position, not the planned
-- navigation destination: GTA may stop short or beside that destination.
function Parts.facingHeading(ped,vehicle,index,from)
 if not V.State.hasIntactDoor(vehicle,index)then return end
 local point
 if index<4 then
  local handles={[0]='handle_dside_f',[1]='handle_pside_f',[2]='handle_dside_r',[3]='handle_pside_r'}
  local bone=GetEntityBoneIndexByName(vehicle,handles[index])
  if bone>=0 then point=GetWorldPositionOfEntityBone(vehicle,bone)
  else
   local entry=GetEntryPositionOfDoor(vehicle,index)
   local offset=GetOffsetFromEntityGivenWorldCoords(vehicle,entry.x,entry.y,entry.z)
   point=GetOffsetFromEntityInWorldCoords(vehicle,0.0,offset.y,offset.z)
  end
 else point=Parts.point(vehicle,index)end
 if not point then return end
 from=from or GetEntityCoords(ped)
 local dx,dy=point.x-from.x,point.y-from.y
 if dx*dx+dy*dy>0.01 then return GetHeadingFromVector_2d(dx,dy)end
 local offset=GetOffsetFromEntityGivenWorldCoords(vehicle,point.x,point.y,point.z)
 local turn=index<4 and (index%2==0 and -90 or 90) or (offset.y>=0 and 180 or 0)
 return (GetEntityHeading(vehicle)+turn)%360
end
local function facingError(ped,heading)
 return math.abs((GetEntityHeading(ped)-heading+180)%360-180)
end
function Parts.face(ped,vehicle,index,alive,timeout)
 local started,requested=GetGameTimer(),nil
 timeout=timeout or 1500
 while alive()do
  local heading=Parts.facingHeading(ped,vehicle,index)
  if not heading then return end
  if facingError(ped,heading)<=5 then return heading end
  if Volia.Clock.elapsed(started)>=timeout then
   -- A navigation/turn task can stall beside an open panel or another car.
   -- Keep the physical position and collisions; settle only the facing angle.
   ClearPedTasks(ped)
   SetEntityHeading(ped,heading)
   Wait(0)
   if alive()then
    local current=Parts.facingHeading(ped,vehicle,index)
    if current and facingError(ped,current)<=5 then return current end
   end
   return
  end
  if not requested or math.abs((heading-requested+180)%360-180)>5 then
   TaskAchieveHeading(ped,heading,timeout);requested=heading
  end
  Wait(0)
 end
end
-- Called only while the feature's physical/action guards still allow its clip.
function Parts.maintainFacing(ped,vehicle,index)
 local heading=Parts.facingHeading(ped,vehicle,index)
 if heading and facingError(ped,heading)>5 then SetEntityHeading(ped,heading)end
end

-- Open a passenger door using GTA's ped task, without entering the vehicle.
function Parts.openDoor(ped,vehicle,index)
 if not V.State.integer(index,0,3) or not V.State.hasIntactDoor(vehicle,index)then return false end
 TaskOpenVehicleDoor(ped,vehicle,5000,math.floor(index)-1,1.0)
 return true
end
-- Keep the actor outside the body's moving panels before a native lid/close action.
function Parts.clearancePoint(vehicle,index)
 local point=Parts.point(vehicle,index)
 if not point then return end
 local offset=GetOffsetFromEntityGivenWorldCoords(vehicle,point.x,point.y,point.z)
 local low,high=GetModelDimensions(GetEntityModel(vehicle))
 -- Native vector3 components are read-only; construct the adjusted point.
 local x,y=offset.x,offset.y
 if index<4 then
  x=index%2==0 and math.min(x,low.x-1.2) or math.max(x,high.x+1.2)
 else
  y=y>=0 and high.y+0.65 or low.y-0.65
 end
 return GetOffsetFromEntityInWorldCoords(vehicle,x,y,offset.z)
end
