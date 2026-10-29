local Runtime=dofile('tests/lua/runtime.lua');local r=Runtime.new();local e=r.env
local s={requests=0,writes={},released=0};e.Volia.Map={}
e.GetCurrentResourceName=function()return'volia-assets'end
e.PlayerPedId=function()return 1 end;e.GetEntityHealth=function()return 150 end;e.GetEntityMaxHealth=function()return 200 end
e.SetHealthHudDisplayValues=function(value,capacity,added)assert(capacity==100 and added==false);s.writes[#s.writes+1]=value end
assert(loadfile('txData/server/resources/volia-assets/client/core/map-health.lua','t',e))()
r.advance(100);assert(s.requests==0,'No native loop or scaleform request without an override')
r.emit('volia:map:health-override',0,'volia:injuries',1);r.advance(2)
assert(s.writes[#s.writes]==1,'Only the native display is zeroed; ped health is untouched')
r.emit('volia:map:health-override',0,'other:feature',40);r.advance(1)
assert(s.writes[#s.writes]==1,'Another override cannot overwrite the more restrictive health display')
r.emit('volia:map:health-override',0,'volia:injuries',nil);r.advance(1)
assert(s.writes[#s.writes]==40)
r.emit('onClientResourceStop',0,'other');r.advance(1)
assert(s.writes[#s.writes]==50,'Owner shutdown restores actual health display')
local writes=#s.writes;r.advance(100);assert(#s.writes==writes)
assert(not e.Volia.Map.setHealthOverride('bad',-1))
print('PASS: centralized native health display, minimum composition, on-demand loop and owner/resource cleanup')
