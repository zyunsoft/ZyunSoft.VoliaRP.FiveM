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

-- Occupant collision attribution is observational, bounded, and independent of
-- the native windscreen mechanism above.
local ped,vehicle,model,body,speed,hit=12,50,900,1000,20,false
e.GetVehiclePedIsIn=function()return vehicle end
e.DoesEntityExist=function()return true end
e.GetEntityModel=function()return model end
e.GetVehicleBodyHealth=function()return body end
e.GetEntitySpeed=function()return speed end
e.HasEntityCollidedWithAnything=function()return hit end
local impact=e.Volia.Vehicle.Impact
assert(not impact.collisionEvidence(ped),'Simply sitting in a vehicle is not evidence of a crash')
body=990
assert(not impact.collisionEvidence(ped,true),'Body damage without a collision could be a bullet')
hit=true;body=980
assert(impact.collisionEvidence(ped,true).vehicle==50,'A fresh collision and body damage identify an occupant crash')
r.advance(201)
assert(not impact.collisionEvidence(ped,true),'Collision flags that remain set cannot extend an old impact')
speed=10
assert(impact.collisionEvidence(ped,true),'A native collision and sharp deceleration also work with an intact body')
vehicle=0
assert(impact.collisionEvidence(ped),'Immediate ejection retains only the fresh crash context')
r.advance(201)
assert(not impact.collisionEvidence(ped),'Leaving a car does not attribute later injuries to it')
vehicle=50;hit=false;body=1000;speed=20;impact.collisionEvidence(ped,true)
hit=true;body=990;assert(impact.collisionEvidence(ped,true))
assert(not impact.collisionEvidence(ped+1,true),'Replacement peds cannot inherit crash evidence')
hit=true;body=980;assert(impact.collisionEvidence(ped+1,true))
model=901
assert(not impact.collisionEvidence(ped+1,true),'Reused entity handles cannot inherit crash evidence')
print('PASS: bounded occupant collision evidence, body damage/deceleration, ejection, stale flags and identity changes')
