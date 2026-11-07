local Runtime=dofile('tests/lua/runtime.lua')
local r=Runtime.new();local e=r.env;local calls=0;local amount=0;local engine,body,tank=180,300,400
r.load('shared/player/vehicle.lua');r.load('shared/vehicle/state.lua');r.load('client/core/vehicle/native-state.lua')
local N=e.Volia.Vehicle.State.Native
local S=e.Volia.Vehicle.State
local doorBroken=false
 e.GetEntityModel=function()return 100 end
 e.GetModelDimensions=function()return{x=-1,y=-2,z=-0.5},{x=1,y=2,z=1}end
 e.GetVehicleDeformationAtPos=function()return{x=amount,y=0,z=0}end
 e.GetVehicleEngineHealth=function()return engine end;e.SetVehicleEngineHealth=function(_,v)engine=v end
 e.GetVehicleBodyHealth=function()return body end;e.SetVehicleBodyHealth=function(_,v)body=v end
 e.GetVehiclePetrolTankHealth=function()return tank end;e.SetVehiclePetrolTankHealth=function(_,v)tank=v end
 e.GetIsDoorValid=function(_,i)return i==0 and 1 or false end;e.IsVehicleDoorDamaged=function()return doorBroken and 1 or false end
 e.IsVehicleWindowIntact=function()return false end;e.IsVehicleTyreBurst=function()return false end
 e.GetVehicleNumberOfWheels=function()return 4 end;e.GetVehicleWheelHealth=function()return 900 end;e.IsVehicleWheelBrokenOff=function(_,index)return index==1 and 1 or false end
 e.IsVehicleBumperBrokenOff=function(_,front)return front and 1 or false end
 e.SetVehicleDoorBroken=function()doorBroken=true end
 e.SetVehicleDamage=function()calls=calls+1;amount=amount+0.03;engine=engine-10;body=body-10;tank=tank-10 end
local saved=N.condition(10)
assert(S.hasIntactDoor(10,0) and not S.isDoorMissing(10,-1),'Numeric native validity supports intact doors')
assert(not S.hasIntactDoor(10,1) and not S.isDoorMissing(10,0),'A model without a door is neither intact nor damaged')
assert(saved.body==300 and #saved.deformation==18 and #saved.wheels==4 and saved.wheels[2].broken and saved.frontBumper)
assert(saved.oil==nil and saved.dirt==nil,'Unavailable getters do not invent pristine values')
saved.deformation={{at={x=-1,y=2,z=0.3},value={x=0.15,y=0,z=0}}};saved.doors[1].broken=true
local done
r.call(function()done=N.applyCondition(10,saved,function()return true end)end);r.advance(100)
assert(done and calls>0 and calls<=64 and engine==180 and body==300 and tank==400 and doorBroken)
assert(not S.hasIntactDoor(10,0) and S.isDoorMissing(10,-1),'Detached driver doors permit access but cannot be lockpicked')
local before=calls;r.call(function()N.applyCondition(10,saved,function()return true end)end);r.advance(100)
assert(calls==before,'Already restored dents are not applied again')
amount=0;calls=0;local active=true
r.call(function()done=N.applyCondition(10,saved,function()return active end)end)
active=false;body=120;r.advance(100)
assert(not done and calls==1 and body==120,'Cancellation preserves a real collision instead of healing from a stale pre-yield snapshot')
amount=0;calls=0;e.SetVehicleDamage=function()calls=calls+1 end
saved.deformation={};for i=1,18 do saved.deformation[i]={at={x=1,y=2,z=0},value={x=1,y=0,z=0}}end
r.call(function()N.applyCondition(10,saved,function()return true end)end);r.advance(1000);assert(calls==64,'Unresponsive models have a hard bounded work budget')
local roof,gear,lights
 e.LowerConvertibleRoof=function()roof='down'end;e.RaiseConvertibleRoof=function()roof='up'end
 e.ControlLandingGear=function(_,v)gear=v end;e.SetVehicleLights=function(_,v)lights=v end
N.applySimple(10,'equipment',{roof=1,landingGear=3,lights=false});assert(roof=='down' and gear==0 and lights==4)
N.applySimple(10,'equipment',{roof=3,landingGear=1});assert(roof=='up' and gear==3)
print('PASS: native snapshot coverage, bounded/idempotent dent replay, health preservation, interruption and GTA roof/gear/light enums')

local ratio,opened,closed,instant=0,0,0,nil
doorBroken=false
e.GetVehicleDoorAngleRatio=function()return ratio end
e.SetVehicleDoorOpen=function(_,index,loose,now)assert(index==0 and loose==false);opened=opened+1;ratio=1;instant=now end
e.SetVehicleDoorShut=function(_,index,now)assert(index==0);closed=closed+1;ratio=0;instant=now end
N.applySimple(10,'doorMotion',{id='observe',index=0,open=true,task=true});assert(opened==0,'A task observation marker never replaces the actor GTA task with a setter')
N.applySimple(10,'doorMotion',{id='open',index=0,open=true});assert(opened==1 and ratio==1 and instant==false)
N.applySimple(10,'doorMotion',{id='close',index=0,open=false});assert(closed==1 and ratio==0 and instant==false)
local openState={doors={{index=0,broken=false,ratio=1}}}
assert(N.applyCondition(10,openState,function()return true end) and ratio==1 and instant==true,'Restore the actual saved open door')
N.applyCondition(10,openState,function()return true end);assert(opened==2,'Unrelated damage does not restart a matching door task')
N.applyCondition(10,{doors={{index=0,broken=false,ratio=0}}},function()return true end);assert(ratio==0 and instant==true)
doorBroken=true;N.applySimple(10,'doorMotion',{id='broken',index=0,open=true});assert(opened==2,'Commands cannot resurrect a torn-off door')
print('PASS: animated door commands, persisted open/closed restoration and detached-door safety')

-- Network/JSON numbers may arrive as floats. Emulate the raw native ABI:
-- only an integer argument identifies a door; a float must never reach it.
local ratios={};local selected
local bones={door_dside_f=10,door_pside_f=11,door_dside_r=12,door_pside_r=13,bonnet=14,boot=15}
e.GetEntityBoneIndexByName=function(_,name)return bones[name] or -1 end
e.GetIsDoorValid=function(_,index)assert(math.type(index)=='integer');return index==0 or index==1 or index==7 end
e.IsVehicleDoorDamaged=function(_,index)assert(math.type(index)=='integer');return false end
e.GetVehicleDoorAngleRatio=function(_,index)assert(math.type(index)=='integer');return ratios[index] or 0 end
e.SetVehicleDoorOpen=function(_,index)assert(math.type(index)=='integer');selected=index;ratios[index]=1 end
e.SetVehicleDoorShut=function(_,index)assert(math.type(index)=='integer');selected=index;ratios[index]=0 end
for _,index in ipairs({0.0,1.0,2.0,3.0,4.0,5.0})do
 assert(S.hasIntactDoor(10,index),'Model bones include hood/trunk even when the validity getter omits them')
 N.applySimple(10,'doorMotion',{id='part',index=index,open=true});assert(selected==index and ratios[index]==1)
 N.applySimple(10,'doorMotion',{id='part',index=index,open=false});assert(selected==index and ratios[index]==0)
 N.applyCondition(10,{doors={{index=index,broken=false,ratio=1}}},function()return true end)
 assert(selected==index and ratios[index]==1,'Saved state uses the same native door index')
end
assert(not S.doorExists(10,6),'No invented extra panel without native support')
local parts=N.condition(10).doors;assert(#parts==6,'Snapshot and menu share model-aware part detection')
bones.door_dside_r=nil;bones.door_pside_r=nil
assert(not S.hasIntactDoor(10,2) and not S.hasIntactDoor(10,3),'Two-door models omit rear doors')
print('PASS: fractional wire indices are normalized, every supported part is distinct, model bones and exclusion of unverified aliases')

doorBroken=false
local prior=selected
for _,index in ipairs({6,7})do
 assert(not S.doorExists(10,index) and not S.hasIntactDoor(10,index),'Native validity alone cannot prove a distinct extra panel')
 N.applySimple(10,'doorMotion',{id='alias',index=index,open=true})
 N.applyCondition(10,{doors={{index=index,broken=true,ratio=1}}},function()return true end)
 assert(selected==prior and not doorBroken,'Old extra-panel state cannot move or destroy a regular door')
end
print('PASS: duplicate indices excluded from commands, snapshots and old damage replay')
local repairs=0
e.SetVehicleFixed=function()repairs=repairs+1;doorBroken=false end
e.SetVehicleDeformationFixed=function()amount=0 end
r.call(function()N.applyCondition(10,{engine=1000,body=1000,tank=1000,repairRevision=1},function()return true end,true)end)
assert(repairs==1 and engine==1000 and body==1000 and not doorBroken and amount==0)
print('PASS: explicit repair restores detached parts and clears deformation through native state adapter')
