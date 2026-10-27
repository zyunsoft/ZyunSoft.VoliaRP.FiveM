local Runtime = dofile('tests/lua/runtime.lua')
local r = Runtime.new()
local e = r.env
local vehicle, belt, speed, collided, active = 10, false, 0, false, true
local ejections, ragdolls, pedVelocity = 0, 0, nil
e.Volia.Vehicle = {Seatbelt={state=function() return belt end}}
e.Volia.UI = {isScreenActive=function() return active end}
e.PlayerPedId=function() return 1 end
e.GetVehiclePedIsIn=function() return vehicle end
e.GetEntityVelocity=function() return {x=0,y=speed,z=0} end
e.GetEntityForwardVector=function() return {x=0,y=1,z=0} end
e.HasEntityCollidedWithAnything=function() return collided end
e.GetEntityCoords=function() return {x=0,y=0,z=0} end
e.GetOffsetFromEntityGivenWorldCoords=function() return {x=-0.5,y=0,z=0.5} end
e.GetModelDimensions=function() return {x=-1,y=-2,z=-1}, {x=1,y=2,z=1} end
e.GetEntityModel=function() return 42 end
e.GetOffsetFromEntityInWorldCoords=function(_,x,y,z) return {x=x,y=y,z=z} end
e.SetEntityCoords=function(_,x,y,z)
	assert(x==-0.5 and y==2.4 and z==0.6)
	ejections=ejections+1; vehicle=0
end
e.SetPedToRagdoll=function() ragdolls=ragdolls+1 end
e.SetEntityVelocity=function(_,x,y,z) pedVelocity={x=x,y=y,z=z} end
r.load('client/features/vehicle/impact.lua')
speed=25; r.advance(10)
speed=2; collided=true; r.advance(2)
assert(ejections==1 and ragdolls==1 and pedVelocity.y==16.25, 'Сильний удар без паска викидає персонажа з інерцією')
r.advance(300); assert(ejections==1, 'Одне зіткнення не повторюється')
vehicle=10; belt=true; speed=25; collided=false; r.advance(100)
speed=2; collided=true; r.advance(100)
assert(ejections==1, 'Пристебнутий пасажир залишається в авто')
belt=false; collided=false; speed=25; r.advance(100)
speed=2; r.advance(2)
assert(ejections==1, 'Гальмування без зіткнення не викидає')
r.advance(300); speed=10; r.advance(2); speed=0; collided=true; r.advance(2)
assert(ejections==1, 'Низька швидкість не викидає')
belt=nil; speed=25; r.advance(100); speed=1; r.advance(100)
assert(ejections==1, 'Непідтримуваний транспорт не використовує пасок')
print('PASS: сильне зіткнення, пасок, гальмування, низька швидкість і повторне спрацювання')
