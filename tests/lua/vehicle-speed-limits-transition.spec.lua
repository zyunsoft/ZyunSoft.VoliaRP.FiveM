local Runtime=dofile('tests/lua/runtime.lua')
local r=Runtime.new();local e=r.env
r.load('shared/player/vehicle.lua')
local s={speed=150/3.6,id=1,owned=true,screen=true,writes=0}
e.Volia.UI={isScreenActive=function()return s.screen end}
e.PlayerPedId=function()return 1 end;e.GetVehiclePedIsIn=function()return 10 end
e.GetGamePool=function()return {10}end
e.DoesEntityExist=function()return true end;e.IsEntityAVehicle=function()return true end
e.GetEntityModel=function()return 100 end;e.NetworkGetNetworkIdFromEntity=function()return s.id end
e.NetworkGetEntityIsNetworked=function()return true end;e.NetworkHasControlOfEntity=function()return s.owned end
e.IsThisModelACar=function()return true end
e.GetVehicleEstimatedMaxSpeed=function()return 200/3.6 end
e.GetEntitySpeed=function()return s.speed end
e.SetVehicleMaxSpeed=function(_,value)
 assert(s.owned);s.cap=value;s.writes=s.writes+1
 -- A worst-case native which immediately clamps velocity must still be gentle.
 if value>0 then s.speed=math.min(s.speed,value)end
end
r.load('client/core/vehicle/speed-limits.lua')
local L=e.Volia.Vehicle.SpeedLimits
L.register('terrain',function()return s.terrain end)
L.register('tyres',function()return s.tyres end)
local function near(actual,expected)assert(math.abs(actual-expected)<0.00001,tostring(actual)..' ~= '..tostring(expected))end
local function tick(ms)r.now=r.now+ms;L.update(true)end
L.update();assert(s.cap==0)
s.terrain=55/3.6;tick(250);near(s.cap*3.6,150)
assert(L.status(10).limitKmh==55 and L.status(10).percent==73,'HUD reports the resolved target while the ceiling is still easing')
tick(250);near(s.cap*3.6,147.5)
local writes=s.writes;L.update();assert(s.writes==writes,'Repeated calls at the same time cannot accelerate the transition')
tick(100);near(s.cap*3.6,146.5)
tick(150);near(s.cap*3.6,145)
for _=1,36 do tick(250)end
near(s.cap*3.6,55);near(s.speed*3.6,55)
tick(250) -- Allow floating-point rounding at the exact target boundary to settle.
writes=s.writes;tick(250);assert(s.writes==writes,'Settled caps do not keep writing the native')
s.tyres=15/3.6;tick(250);near(s.cap*3.6,52.5)
tick(10000);near(s.cap*3.6,50,'Stalls must not accumulate abrupt braking')
s.speed=10/3.6;tick(250);near(s.cap*3.6,15);near(s.speed*3.6,10)
s.terrain=nil;s.tyres=nil;tick(250);assert(s.cap==0,'Asphalt and intact tyres immediately remove the override')
near(s.speed*3.6,10)
assert(L.status(10)==nil,'No debuff remains after the last rule clears')
s.speed=150/3.6;s.tyres=100/3.6;tick(250);near(s.cap*3.6,150)
tick(250);near(s.cap*3.6,147.5)
s.tyres=nil;tick(250);assert(s.cap==0,'Repair cancels an ongoing transition')
s.terrain=55/3.6;s.speed=150/3.6;tick(250);tick(250)
s.owned=false;writes=s.writes;tick(250);assert(s.writes==writes)
assert(L.status(10)==nil,'Do not show stale owner telemetry')
s.owned=true;s.speed=180/3.6;tick(250);near(s.cap*3.6,180)
s.id=2;s.speed=200/3.6;tick(250);near(s.cap*3.6,200,'Recycled handles cannot inherit a previous transition')
s.screen=false;tick(250);assert(s.cap==0)
s.screen=true;s.speed=150/3.6;tick(250);near(s.cap*3.6,150)
r.emit('onClientResourceStop',0,'volia');assert(s.cap==0)
print('PASS: gradual caps, elapsed time, stalls, braking, tyre/terrain composition, repair, ownership, handle reuse and cleanup')
