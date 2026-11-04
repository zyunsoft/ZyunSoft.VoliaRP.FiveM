local Runtime=dofile('tests/lua/runtime.lua')
local r=Runtime.new();local e=r.env
r.load('shared/player/vehicle.lua');r.load('shared/player/vehicle-tyres.lua');r.load('shared/player/vehicle-offroad.lua')
local O=e.Volia.Vehicle.Offroad
local function near(actual,expected)assert(actual and math.abs(actual-expected)<0.000001,tostring(actual)..' ~= '..tostring(expected))end
local base=200/3.6
assert(O.speedLimit(base,'road',{4,1,12,15})==nil,'Asphalt, concrete and paving are not offroad')
assert(O.speedLimit(base,'road',{0,255})==nil,'Unknown materials must not become mud')
near(O.speedLimit(base,'road',{47,47,47,47})*3.6,55)
near(O.speedLimit(base,'suv',{47,47,47,47})*3.6,90)
near(O.speedLimit(base,'offroad',{47,47,47,47})*3.6,110)
near(O.speedLimit(base,'road',{35,35,35,35})*3.6,80)
near(O.speedLimit(base,'road',{18,18,18,18})*3.6,35)
near(O.speedLimit(base,'road',{38,38,38,38})*3.6,20)
near(O.speedLimit(base,'road',{9,9,9,9})*3.6,25)
near(O.speedLimit(base,'road',{4,4,47,47})*3.6,127.5)
near(O.speedLimit(base,'road',{47,47,47,47,47,47})*3.6,55)
near(O.speedLimit(40/3.6,'road',{47})*3.6,18)
assert(O.speedLimit(base,'road',{})==nil and O.speedLimit(0/0,'road',{47})==nil)
local s={materials={4,4,4,4},compression={1,1,1,1},health={1000,1000,1000,1000},class=0,model=100,owned=true,base=base,screen=true,calls=0}
local hashes={};local nextHash=1000
e.GetHashKey=function(name)if not hashes[name]then nextHash=nextHash+1;hashes[name]=nextHash end;return hashes[name]end
e.Volia.UI={isScreenActive=function()return s.screen end}
e.GetEntitySpeed=function()return 0 end
e.PlayerPedId=function()return 1 end;e.GetVehiclePedIsIn=function()return 0 end
e.GetGamePool=function()return{10}end
e.DoesEntityExist=function()return true end;e.IsEntityAVehicle=function()return true end
e.GetEntityModel=function()return s.model end;e.NetworkGetNetworkIdFromEntity=function()return 99 end
e.NetworkGetEntityIsNetworked=function()return true end;e.NetworkHasControlOfEntity=function()return s.owned end
e.IsThisModelACar=function()return not s.aircraft end;e.IsThisModelABike=function()return false end
e.IsThisModelAQuadbike=function()return s.quad end
e.GetVehicleEstimatedMaxSpeed=function()return s.base end
e.GetVehicleNumberOfWheels=function()return #s.materials end
e.GetVehicleClass=function()return s.class end;e.IsEntityInAir=function()return s.air end
e.GetVehicleWheelSuspensionCompression=function(_,index)return s.compression[index+1]end
e.GetVehicleWheelSurfaceMaterial=function(_,index)
 assert(s.compression[index+1]>0,'Do not read stale contact material from airborne wheels')
 return s.materials[index+1]
end
local wheelBones={wheel_lf=1,wheel_rf=2,wheel_lr=3,wheel_rr=4}
local tyreIndices={[0]=1,[1]=2,[4]=3,[5]=4}
e.GetEntityBoneIndexByName=function(_,bone)return wheelBones[bone] or -1 end
e.GetTyreHealth=function(_,id)return s.health[tyreIndices[id]] or 0 end
e.IsVehicleTyreBurst=function(_,id,onRim)
 local health=s.health[assert(tyreIndices[id],'No middle wheels on this vehicle')]
 return onRim and health==0 or not onRim and health>0 and health<1000
end
e.SetVehicleMaxSpeed=function(_,value)assert(s.owned);s.cap=value;s.calls=s.calls+1 end
r.load('client/core/vehicle/speed-limits.lua');r.load('client/features/vehicle/tyres.lua');r.load('client/features/vehicle/offroad.lua')
local L=e.Volia.Vehicle.SpeedLimits
L.update(true);assert(s.cap==0,'Intact tyres on asphalt must leave the native maximum unrestricted')
s.materials={1,1,1,1};L.update(true);assert(s.cap==0,'Concrete bridges also leave intact tyres unrestricted')
s.materials={47,47,47,47};L.update(true);near(s.cap*3.6,55)
local calls=s.calls;L.update(true);assert(calls==s.calls,'No compounding or repeated native writes')
s.health={0,0,0,1000};L.update(true);near(s.cap*3.6,50)
s.health={0,0,0,0};L.update(true);near(s.cap*3.6,15)
s.health={1000,1000,1000,1000};L.update(true);near(s.cap*3.6,55)
s.materials={4,4,47,47};s.compression={1,1,0,0};L.update(true);assert(s.cap==0,'Raised wheels cannot keep an offroad penalty')
s.compression={0,0,0,0};L.update(true);assert(s.cap==0)
s.compression={1,1,1,1};s.materials={47,47,47,47};s.air=true;L.update(true);assert(s.cap==0)
s.air=false;s.class=2;L.update(true);near(s.cap*3.6,90)
s.class=9;L.update(true);near(s.cap*3.6,110)
s.class=8;s.model=hashes.sanchez;L.update(true);near(s.cap*3.6,110)
s.model=100;s.class=0;s.quad=true;L.update(true);near(s.cap*3.6,110)
s.quad=false;s.owned=false;s.materials={4,4,4,4};calls=s.calls;L.update(true);assert(s.calls==calls)
s.owned=true;L.update(true);assert(s.cap==0,'New owner resolves the current road surface')
s.materials={47,47,47,47};L.update(true);s.aircraft=true;L.update(true);assert(s.cap==0,'Aircraft do not inherit offroad caps')
s.aircraft=false;L.update(true);s.air=true;L.update(true);near(s.cap*3.6,55)
r.advance(1100);L.update(true);assert(s.cap==0,'Expired contact history cannot restrict a prolonged flight')
s.air=false;L.update(true);s.screen=false;L.update(true);assert(s.cap==0)
s.screen=true;L.update(true);r.emit('onClientResourceStop',0,'volia');assert(s.cap==0)
print('PASS: terrain profiles, mixed contact, real wheel count, airborne/stale materials, tyre composition, repair, ownership and cleanup')

-- Railway ballast remains restrictive when other wheels touch unmapped metal rails.
near(O.speedLimit(base,'road',{34,57,57,57})*3.6,55)
near(O.speedLimit(base,'suv',{34,34,57,57})*3.6,90)
