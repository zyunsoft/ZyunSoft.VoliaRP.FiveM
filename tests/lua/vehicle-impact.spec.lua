local Runtime = dofile('tests/lua/runtime.lua')
local r=Runtime.new()
local e=r.env
local calls={}
local ragdoll
 e.Volia.Player.Protection={setCanRagdoll=function(ped,value)ragdoll={ped=ped,value=value}end}
local resets=0
e.ResetFlyThroughWindscreenParams=function()resets=resets+1 end
e.SetFlyThroughWindscreenParams=function(a,b,c,d) calls[#calls+1]={a,b,c,d};return true end
r.load('shared/player/vehicle.lua')
r.load('client/features/vehicle/impact.lua')
assert(#calls==1 and calls[1][1]==25/3.6 and calls[1][4]>0,'Windscreen thresholds are configured through the native engine')
r.advance(10000);assert(#calls==1,'No per-frame teleport, collision probing or impulse loop')
r.emit('onClientResourceStop',0,'other');assert(#calls==1)
assert(e.Volia.Vehicle.Impact.prepareOccupant(12));assert(ragdoll.ped==12 and ragdoll.value==true,'Occupants request ragdoll through the shared protection owner');assert(#calls==2 and calls[2][3]==17,'Entry/unbuckling can reapply the configured native thresholds')
r.emit('onClientResourceStop',0,'volia');assert(resets==1,'Resource stop uses native reset rather than guessed defaults')
r.emit('onClientResourceStop',0,'volia');assert(resets==1)
local failed=Runtime.new();local f=failed.env
f.SetFlyThroughWindscreenParams=function() return false end
failed.load('shared/player/vehicle.lua');failed.load('client/features/vehicle/impact.lua');failed.advance(10000)
assert(#failed.logs==1,'Unsupported native tuning falls back to engine defaults and warns once')
print('PASS: native windscreen parameters, bounded lifecycle and unsupported tuning')
