local Runtime=dofile('tests/lua/runtime.lua')
local r=Runtime.new();local e=r.env
r.load('shared/player/vehicle.lua')
local states,pool,caps={},{},{}
for i=1,1000 do states[i]={owned=i==1,id=i};pool[i]=i end
local scans,samples,current=0,{},0
local screen=true
e.Volia.UI={isScreenActive=function()return screen end}
e.GetEntitySpeed=function()return 0 end
e.PlayerPedId=function()return 1001 end;e.GetVehiclePedIsIn=function()return current end
e.GetGamePool=function()scans=scans+1;return pool end
e.DoesEntityExist=function(v)return states[v]~=nil end;e.IsEntityAVehicle=function()return true end
e.GetEntityModel=function()return 1 end;e.NetworkGetNetworkIdFromEntity=function(v)return states[v].id end
e.NetworkGetEntityIsNetworked=function()return true end;e.NetworkHasControlOfEntity=function(v)return states[v].owned end
e.IsThisModelACar=function()return true end;e.IsThisModelABike=function()return false end;e.IsThisModelAQuadbike=function()return false end
e.GetVehicleEstimatedMaxSpeed=function(v)samples[v]=(samples[v]or 0)+1;return 50 end
e.SetVehicleMaxSpeed=function(v,value)assert(states[v].owned);caps[v]=value end
r.load('client/core/vehicle/speed-limits.lua')
local limits=e.Volia.Vehicle.SpeedLimits
limits.register('test',function(context)return states[context.vehicle].limit end)
r.advance(751)
assert(scans==1 and samples[1]==4 and not samples[2],'Four fast updates should scan the pool once and only sample owned vehicles')
states[2].owned=true;current=2;states[2].limit=10;r.advance(250)
assert(caps[2]==10,'Local vehicle switches are sampled on the next fast tick')
local previous=scans
states[3].owned=true;states[3].limit=8;r.advance(1000)
assert(caps[3]==8 and scans==previous+1,'Ownership migration outside the current ride is discovered within one second')
states[2].owned=false;local old=samples[2];current=0;r.advance(500)
assert(samples[2]==old,'A lost owner must not keep sampling wheel rules')
states[1].limit=7;r.advance(250);assert(caps[1]==7,'Owned unattended/NPC vehicles retain the same rules')
screen=false;r.advance(250);assert(caps[1]==0 and caps[3]==0)
local stoppedScans=scans;r.advance(2000);assert(scans==stoppedScans,'Hidden gameplay performs no pool scans')
r.emit('onClientResourceStop',0,'volia')
print('PASS: vehicle discovery 1 Hz, owned vehicle rules 4 Hz, immediate local ride selection, ownership migration and cleanup')
