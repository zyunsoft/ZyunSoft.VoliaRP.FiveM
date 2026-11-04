local Runtime = dofile('tests/lua/runtime.lua')
local r=Runtime.new()
local e=r.env
local ragdoll
local suppressed=false
 e.Volia.Player.Protection={isRagdollSuppressed=function()return suppressed end,setCanRagdoll=function(ped,value)ragdoll={ped=ped,value=value}end}
r.load('shared/player/vehicle.lua')
r.load('client/features/vehicle/impact.lua')
e.Volia.Vehicle.Impact.prepareOccupant(12)
assert(ragdoll.ped==12 and ragdoll.value==true,'Ragdoll is prepared through the shared protection owner')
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

-- Exercise the real occupant update with world vectors, not a mocked crash predicate.
local velocity={x=0,y=25,z=0}
local grounded,canRagdoll=true,true
local detached,ragdollActive=false,false
local detachImmediately,acceptRagdoll=true,true
local moves,impulses,ragdolls,ignored={},{},0,{}
vehicle,model,body,hit=50,900,1000,false
e.GetVehiclePedIsIn=function()return detached and 0 or vehicle end
e.NetworkGetNetworkIdFromEntity=function()return 500 end
e.IsEntityDead=function()return false end
e.CanPedRagdoll=function()return canRagdoll end
e.GetEntityVelocity=function()return velocity end
e.GetEntityForwardVector=function()return {x=0,y=1,z=0} end
e.IsVehicleOnAllWheels=function()return grounded end
e.GetEntityCoords=function()return {x=2,y=3,z=4} end
e.ClearPedTasksImmediately=function()detached=detachImmediately end
e.SetEntityCoordsNoOffset=function(_,x,y,z)moves[#moves+1]={x=x,y=y,z=z}end
e.PopOutVehicleWindscreen=function(v)assert(v==50)end
e.SetEntityNoCollisionEntity=function(p,v,frame)assert(v==50 and frame);ignored[#ignored+1]=p end
e.IsPedRagdoll=function()return ragdollActive end
e.SetPedToRagdoll=function(_,_,_,kind)
 assert(kind==0);ragdolls=ragdolls+1
 if acceptRagdoll then ragdollActive=true end
 -- Even a successful native request does not prove the task is active.
 return true
end
e.SetEntityVelocity=function(p,x,y,z)impulses[#impulses+1]={ped=p,x=x,y=y,z=z}end
local function baseline(p,buckled)
 impact.reset();body=1000;hit=false;velocity={x=0,y=25,z=0};grounded=true;detached=false;ragdollActive=false
 impact.update(p or ped,vehicle,buckled==true)
 r.advance(50)
end
local function crash(p,buckled)
 velocity={x=0,y=1,z=0};hit=true
 impact.update(p or ped,vehicle,buckled==true)
end
baseline();crash()
assert(ragdolls==1 and #moves==1 and moves[1].x==2 and moves[1].y==3 and moves[1].z>4,
 'A sharp frontal collision detaches at the seat, never beyond the obstacle or under the car')
assert(impulses[1].y==25*0.85 and impulses[1].z>=2,'Flight retains pre-impact momentum, including upward clearance')
vehicle=0;assert(impact.collisionEvidence(ped).vehicle==50,'Scripted ejection retains fresh crash attribution after detaching');impact.update(ped,vehicle,nil)
assert(#ignored==2 and #impulses==1 and impact.isEjecting(),'Clearance continues without reapplying momentum after a possible world collision')
r.advance(401);impact.update(ped,vehicle,nil)
assert(not impact.isEjecting(),'Car collision exclusion expires; world collision is never disabled')
vehicle=50
baseline();velocity={x=0,y=21,z=0};hit=true;impact.update(ped,vehicle,false)
assert(ragdolls==1,'Ordinary braking and stale collision flags do not eject')
baseline();hit=false;velocity={x=0,y=0,z=0};impact.update(ped,vehicle,false)
assert(ragdolls==1,'A speed change without impact evidence does not eject')
baseline();grounded=false;velocity={x=0,y=25,z=-15};impact.reset();impact.update(ped,vehicle,false);r.advance(50);crash()
assert(ragdolls==1,'Landing after flight is not a frontal crash')
baseline(ped,true);crash(ped,true);assert(ragdolls==1,'A belt protects the occupant')
baseline();suppressed=true;crash();assert(ragdolls==1,'A protection lease is respected');suppressed=false
baseline();r.advance(181);crash();assert(ragdolls==1,'Stale samples cannot cause an ejection')
baseline();model=901;crash();assert(ragdolls==1,'Vehicle identity replacement invalidates samples');model=900
baseline(ped+1);crash(ped+1)
assert(ragdolls==2 and impulses[#impulses].ped==ped+1,'A local passenger ejects without owning the car or being its driver')
baseline();velocity={x=0,y=25,z=0};hit=false;body=990;impact.update(ped,vehicle,false)
assert(ragdolls==2,'Body damage alone (bullets) does not eject')
baseline();velocity={x=0,y=-5,z=0};body=980;hit=false;impact.update(ped,vehicle,false)
assert(ragdolls==3,'Frontal reversal with fresh damage works even before the collision flag arrives')
baseline();impact.update(ped,vehicle,true);crash(ped,false)
assert(ragdolls==3,'Buckling clears pre-impact history')
print('PASS: driver/passenger ejection, momentum, seat origin, clearance, belts, identity, braking, landings and protection')

baseline();canRagdoll=false;crash()
assert(ragdolls==4,'A seated CanPedRagdoll=false does not suppress ejection without a protection lease')

canRagdoll=true
baseline();velocity={x=0,y=21,z=0};hit=true;impact.update(ped,vehicle,false);r.advance(30)
velocity={x=0,y=12,z=0};impact.update(ped,vehicle,false)
assert(ragdolls==5 and impulses[#impulses].y==25*0.85,'A collision spanning multiple frames retains the velocity before impact')
baseline();velocity={x=0,y=25,z=0};hit=true;impact.update(ped,vehicle,false)
assert(ragdolls==5,'A side/rear collision without forward speed loss does not eject through the windscreen')
baseline();impact.reset();crash();assert(ragdolls==5,'Character lifecycle reset invalidates pre-impact samples')

assert(e.Volia.Vehicle.Windscreen.minimumSpeed==60/3.6,'Ejection starts at 60 km/h')
baseline();impact.reset();velocity={x=0,y=50/3.6,z=0};hit=false;impact.update(ped,vehicle,false);r.advance(50);crash()
assert(ragdolls==5,'A frontal crash at 50 km/h is below the increased threshold')
baseline();impact.reset();velocity={x=0,y=60/3.6,z=0};hit=false;impact.update(ped,vehicle,false);r.advance(50);crash()
assert(ragdolls==6,'A severe frontal crash at the 60 km/h boundary can eject')

-- Reproduce the seated flight: GTA may keep the seated task during detachment
-- or acknowledge a ragdoll request before the ragdoll actually becomes active.
local count=#impulses
local attempts=ragdolls
baseline();detachImmediately=false;crash()
assert(#impulses==count and ragdolls==attempts,'A seated ped receives neither a flight impulse nor an ineffective ragdoll request')
r.advance(16);impact.update(ped,vehicle,false)
assert(#impulses==count and ragdolls==attempts,'An unfinished detach is allowed to settle without launching the seated pose')
detached=true;acceptRagdoll=false
r.advance(16);impact.update(ped,0,nil)
assert(#impulses==count and ragdolls==attempts+1,'Native success without observed ragdoll does not launch the ped')
acceptRagdoll=true
r.advance(16);impact.update(ped,0,nil)
assert(#impulses==count+1 and ragdolls==attempts+2 and impulses[#impulses].y==25*0.85,
 'The next frame retries ragdoll and launches with the original crash momentum only once active')
r.advance(16);impact.update(ped,0,nil)
assert(#impulses==count+1 and ragdolls==attempts+2,'An active flight does not restart ragdoll or apply a second impulse')

detachImmediately=true;acceptRagdoll=false
count=#impulses
baseline();crash();attempts=ragdolls
r.advance(401);impact.update(ped,0,nil)
assert(not impact.isEjecting() and #impulses==count and ragdolls==attempts,'A rejected ragdoll expires without a late seated launch')
baseline();crash();suppressed=true;attempts=ragdolls
impact.update(ped,0,nil)
assert(not impact.isEjecting() and #impulses==count and ragdolls==attempts,'A new protection lease cancels the pending ragdoll transition')
suppressed=false
baseline();crash();impact.reset();acceptRagdoll=true
impact.update(ped,0,nil)
assert(not impact.isEjecting() and #impulses==count,'A lifecycle reset cannot launch a pending flight later')
print('PASS: delayed seat detachment, confirmed ragdoll, bounded retry, single impulse, protection and lifecycle cancellation')
