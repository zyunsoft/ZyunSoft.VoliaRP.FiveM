local Runtime=dofile('tests/lua/runtime.lua')
local r=Runtime.new();local e=r.env
r.load('shared/player/vehicle.lua');r.load('shared/player/vehicle-tyres.lua')
local T=e.Volia.Vehicle.Tyres
local function near(actual,expected)assert(actual and math.abs(actual-expected)<0.000001,tostring(actual)..' ~= '..tostring(expected))end
assert(T.speedLimit(200/3.6,4,0)==nil,'Intact tyres leave the stock maximum untouched')
for punctured,kmh in ipairs({150,100,50,15})do near(T.speedLimit(200/3.6,4,punctured)*3.6,kmh)end
near(T.speedLimit(40/3.6,4,3)*3.6,15)
near(T.speedLimit(180/3.6,6,1)*3.6,150)
near(T.speedLimit(180/3.6,6,3)*3.6,90)
near(T.speedLimit(120/3.6,2,1)*3.6,60)
near(T.speedLimit(120/3.6,2,2)*3.6,15)
for _,args in ipairs({{50,0,0},{50,4,5},{50,4,-1},{50,4,0/0},{0,4,1},{0/0,4,1},{math.huge,4,1},{50,4.5,1}})do
 assert(T.speedLimit(table.unpack(args))==nil,'Invalid samples cannot generate an invalid cap')
end
local states={
 [10]={model=100,id=10,health={1000,1000,1000,1000},base=200/3.6,owned=true},
 [20]={model=200,id=20,health={0,0},base=120/3.6,owned=false},
 [30]={model=300,id=30,health={0,0,0},base=300/3.6,owned=true,aircraft=true},
}
local pool={10,20,30};local screen=true;local calls={}
e.Volia.UI={isScreenActive=function()return screen end}
e.GetEntitySpeed=function()return 0 end
e.PlayerPedId=function()return 1 end;e.GetVehiclePedIsIn=function()return 0 end
e.GetGamePool=function()return pool end
e.DoesEntityExist=function(vehicle)return states[vehicle]~=nil end
e.IsEntityAVehicle=function()return true end
e.GetEntityModel=function(vehicle)return states[vehicle].model end
e.NetworkGetNetworkIdFromEntity=function(vehicle)return states[vehicle].id end
e.NetworkGetEntityIsNetworked=function()return true end
e.NetworkHasControlOfEntity=function(vehicle)return states[vehicle].owned end
e.IsThisModelACar=function(model)return model~=200 and model~=300 end
e.IsThisModelABike=function(model)return model==200 end
e.IsThisModelAQuadbike=function()return false end
e.GetVehicleEstimatedMaxSpeed=function(vehicle)return states[vehicle].base end
e.GetVehicleNumberOfWheels=function(vehicle)return #states[vehicle].health end
-- Model the native's sparse IDs independently of the physical CWheel array.
local boneIds={wheel_lf=0,wheel_rf=1,wheel_lm1=2,wheel_rm1=3,wheel_lr=4,wheel_rr=5}
local physicalIndices={ [2]={[0]=1,[4]=2}, [4]={[0]=1,[1]=2,[4]=3,[5]=4}, [6]={[0]=1,[1]=2,[2]=3,[3]=4,[4]=5,[5]=6} }
local function wheelIndex(vehicle,id)return (physicalIndices[#states[vehicle].health] or {})[id]end
e.GetEntityBoneIndexByName=function(vehicle,bone)return wheelIndex(vehicle,boneIds[bone]) or -1 end
e.GetTyreHealth=function(vehicle,id)
 local index=wheelIndex(vehicle,id)
 return index and states[vehicle].health[index] or 0
end
e.IsVehicleTyreBurst=function(vehicle,id,onRim)
 local index=assert(wheelIndex(vehicle,id),'Absent wheel positions must not be sampled')
 local health=states[vehicle].health[index]
 return onRim and health==0 or not onRim and health>0 and health<1000
end
e.SetVehicleMaxSpeed=function(vehicle,value)
 assert(states[vehicle].owned,'Only the physics owner writes the limit')
 calls[#calls+1]={vehicle=vehicle,value=value};states[vehicle].cap=value
end
r.load('client/core/vehicle/speed-limits.lua');r.load('client/features/vehicle/tyres.lua')
local L=e.Volia.Vehicle.SpeedLimits
-- These absent middle tyres caused the old contiguous sampler to impose a 50% cap.
assert(e.GetTyreHealth(10,2)==0 and e.GetTyreHealth(10,3)==0)
local total,punctured=T.count(10);assert(total==4 and punctured==0)
-- Every real corner, including both rear wheels, contributes exactly once.
for index=1,4 do
 states[10].health[index]=350
 total,punctured=T.count(10);assert(total==4 and punctured==1)
 states[10].health[index]=1000
end
states[40]={health={1000,1000,350,0,1000,0}}
total,punctured=T.count(40);assert(total==6 and punctured==3)
states[40]=nil
states[20].health={1000,350};total,punctured=T.count(20);assert(total==2 and punctured==1)
states[20].health={0,0}
-- Native BOOLs may be numeric; zero is truthy in Lua and must remain intact.
local burst=e.IsVehicleTyreBurst
e.IsVehicleTyreBurst=function(...)return burst(...) and 1 or 0 end
total,punctured=T.count(10);assert(punctured==0)
states[10].health[4]=0;total,punctured=T.count(10);assert(punctured==1)
states[10].health[4]=1000;e.IsVehicleTyreBurst=burst
L.update(true);assert(states[10].cap==0 and states[20].cap==nil and states[30].cap==nil)
local count=#calls;L.update(true);assert(#calls==count,'Stable limits are not rewritten every tick')
states[10].health[4]=350;L.update(true);near(states[10].cap*3.6,150)
L.update(true);near(states[10].cap*3.6,150);assert(#calls==count+1,'The penalty does not compound')
states[10].health={0,350,0,1000};L.update(true);near(states[10].cap*3.6,50)
states[10].base=240/3.6;L.update(true);near(states[10].cap*3.6,60)
states[10].health={0,0,0,0};L.update(true);near(states[10].cap*3.6,15)
local release=L.register('another-limit',function()return 5/3.6 end)
L.update(true);near(states[10].cap*3.6,5);release();L.update(true);near(states[10].cap*3.6,15)
states[10].health={1000,1000,1000,1000};L.update(true);assert(states[10].cap==0,'Repairs reset the native override')
states[10].health[1]=0;L.update(true);local old=states[10].cap
states[10].owned=false;states[20].owned=true;count=#calls;L.update(true)
assert(states[10].cap==old);near(states[20].cap*3.6,15)
states[10].health[1]=1000;states[10].owned=true;L.update(true);assert(states[10].cap==0,'Reacquisition clears a stale cap after repair elsewhere')
states[10].health[1]=0;L.update(true);states[10]={model=100,id=99,health={1000,1000,1000,1000},base=50,owned=true}
L.update(true);assert(states[10].cap==0,'Recycled handles do not inherit a previous vehicle limit')
screen=false;L.update(true);assert(states[20].cap==0)
screen=true;L.update(true);near(states[20].cap*3.6,15)
-- One transient native/rule error must not kill reconciliation for the whole pool.
local failSample=true
local releaseFault=L.register('fault-injection',function(context)
 if context.vehicle==10 and failSample then error('wheel sample unavailable') end
end)
states[20].health={1000,1000};r.advance(250)
assert(states[20].cap==0,'Other vehicles still reconcile when one sample fails')
local logged=#r.logs;r.advance(500)
assert(logged>0 and #r.logs==logged,'A persistent sample error is diagnosed without flooding the log')
failSample=false;states[10].health[1]=0;r.advance(250)
near(states[10].cap,states[10].base*0.75)
releaseFault()
states[20].health={0,0};L.update(true)
local writeCap=e.SetVehicleMaxSpeed
e.SetVehicleMaxSpeed=function(vehicle,value)
 if vehicle==10 and value==0 then error('temporary native reset failure') end
 writeCap(vehicle,value)
end
screen=false;L.update(true)
assert(states[20].cap==0 and states[10].cap>0,'One failed reset must not strand the other vehicles')
e.SetVehicleMaxSpeed=writeCap;r.advance(250)
assert(states[10].cap==0,'Failed cleanup remains tracked for the next reconciliation')
r.emit('onClientResourceStop',0,'volia');assert(states[20].cap==0)
count=#calls;r.advance(1000);assert(#calls==count,'Resource stop releases caps and stops reconciliation')
print('PASS: tyre fractions and 15 km/h floor, sparse tyre IDs, absent middle wheels, bike aliases, six wheels, repairs, tuning, ownership migration, cap composition and cleanup')
