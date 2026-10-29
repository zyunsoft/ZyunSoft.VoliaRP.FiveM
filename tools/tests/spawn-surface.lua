local function noop() end
local origin, hit, floorZ, water, waterZ, wet, ground, placement, clock, focusCleared
local function reset(z, floor, waterLevel, inWater)
  origin={x=10,y=20,z=z};hit=floor~=nil;floorZ=floor;water=waterLevel~=nil;waterZ=waterLevel;wet=inWater
  ground=false;placement=nil;clock=0;focusCleared=0
end
Volia={Player={}}
GetGameTimer=function() return clock end
Wait=function(ms) clock=clock+math.max(ms,10) end
GetEntityCoords=function() return origin end
GetWaterHeight=function() return water,waterZ end
IsEntityInWater=function() return wet end
GetGroundZFor_3dCoord=function() return ground,floorZ end
RequestCollisionAtCoord=noop
SetFocusPosAndVel=noop
ClearFocus=function() focusCleared=focusCleared+1 end
ClearPedTasksImmediately=noop
SetEntityVelocity=noop
StartShapeTestLosProbe=function(x,y,z,xx,yy,zz)
  assert(x==xx and y==yy and zz<z-9999, 'Surface searches must remain vertical and cover airborne saves')
  return 1
end
GetShapeTestResult=function() return 2,hit,{x=10,y=20,z=floorZ},{z=1} end
SetEntityCoords=function(_,x,y,z)
  assert(x==origin.x and y==origin.y and z<=origin.z, 'Land correction must preserve XY and never raise the ped to a roof')
  placement={kind='land',z=z}
end
SetEntityCoordsNoOffset=function(_,x,y,z)
  assert(x==origin.x and y==origin.y, 'Water correction must preserve XY')
  placement={kind='water',z=z}
end
dofile('txData/server/resources/volia/shared/core/clock.lua')
assert(loadfile('txData/server/resources/volia/client/features/player/spawn-surface.lua'))()
local function place() return Volia.Player.SpawnSurface.place(7,function() return true end) end
reset(900,20,nil,false);ground=true
assert(place() and placement.kind=='land' and placement.z==20 and focusCleared==1, 'An airborne save must immediately descend to the floor')
reset(900,50,0,false)
assert(place() and placement.kind=='land' and placement.z==50, 'A bridge above water must win over the sea')
reset(-80,-100,0,true)
assert(place() and placement.kind=='water' and placement.z==0, 'Submerged spawns must rise to the water level')
reset(900,-100,0,false)
assert(place() and placement.kind=='water' and placement.z==0, 'Airborne spawns over water must stop at its surface')
reset(-10,-11,0,false)
assert(place() and placement.kind=='land' and placement.z==-11, 'Dry underwater interiors must retain their floor')
reset(100,110,nil,false)
assert(not place() and placement==nil, 'A surface above the saved altitude must not be selected')
reset(100,nil,0,false)
assert(not place() and placement==nil, 'Unloaded geometry must not allow a jump through an unknown bridge')
reset(900,20,nil,false)
hit=false
local originalFocus=SetFocusPosAndVel
local lowerFocus=false
SetFocusPosAndVel=function(x,y,z)
  assert(x==origin.x and y==origin.y)
  if z<=400 then lowerFocus=true;hit=true end
end
assert(place() and placement.z==20 and lowerFocus, 'Unknown terrain must be streamed below the original airborne location')
SetFocusPosAndVel=originalFocus
reset(900,20,nil,false);ground=true
local originalResult=GetShapeTestResult
GetShapeTestResult=function() error('Injected probe failure') end
assert(not pcall(place) and focusCleared==1, 'A native failure must release the temporary streaming focus')
GetShapeTestResult=originalResult
reset(900,20,nil,false);ground=true
GetShapeTestResult=function() return 1 end
assert(not Volia.Player.SpawnSurface.place(7,function() return clock<1 end) and focusCleared==1,
  'Cancelling a pending probe must restore normal focus')
GetShapeTestResult=originalResult
print('PASS: airborne floors, roofs, bridges, water, underwater interiors, fixed XY, no unknown-surface teleport')
