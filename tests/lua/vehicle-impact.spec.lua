local Runtime = dofile('tests/lua/runtime.lua')
local r = Runtime.new()
local e = r.env
local vehicle, belt, speed, collided, active = 10, false, 0, false, true
local ejections, ragdolls, pedVelocity = 0, 0, nil
local hits, probes, lastExit, pendingProbe, canRagdoll = {}, 0, nil, false, true
local position={x=0,y=0,z=0}
e.Volia.Vehicle = {Seatbelt={state=function() return belt end}}
e.Volia.UI = {isScreenActive=function() return active end}
e.PlayerPedId=function() return 1 end
e.DoesEntityExist=function() return true end
e.CanPedRagdoll=function() return canRagdoll end
e.GetVehiclePedIsIn=function() return vehicle end
e.GetEntityVelocity=function() return {x=0,y=speed,z=0} end
e.GetEntityForwardVector=function() return {x=0,y=1,z=0} end
e.HasEntityCollidedWithAnything=function() return collided end
e.GetEntityCoords=function() return {x=position.x,y=position.y,z=position.z} end
e.GetOffsetFromEntityGivenWorldCoords=function() return {x=-0.5,y=0,z=0.5} end
e.GetModelDimensions=function() return {x=-1,y=-2,z=-1}, {x=1,y=2,z=1} end
e.GetEntityModel=function() return 42 end
e.GetOffsetFromEntityInWorldCoords=function(_,x,y,z) return {x=x+position.x,y=y+position.y,z=z+position.z} end
e.StartShapeTestCapsule=function(_,_,_,_,_,_,radius,flags,ignored)
	assert(radius==0.3 and flags==19 and ignored==10); probes=probes+1; return probes
end
e.GetShapeTestResult=function(probe) if pendingProbe then return 1, false end; return 2, hits[probe] == true end
e.SetEntityCoords=function(_,x,y,z)
	lastExit={x=x,y=y,z=z}
	ejections=ejections+1; vehicle=0
end
e.SetPedToRagdoll=function() ragdolls=ragdolls+1 end
e.SetEntityVelocity=function(_,x,y,z) pedVelocity={x=x,y=y,z=z} end
r.load('client/features/vehicle/impact.lua')
speed=25; r.advance(10)
speed=2; collided=true; r.advance(2)
assert(ejections==1 and ragdolls==1 and pedVelocity.y==16.25, 'Сильний удар без паска викидає персонажа з інерцією')
assert(lastExit.x==-0.5 and lastExit.y==2.4 and lastExit.z==0.6, 'Вільний шлях використовує лобове скло')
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
vehicle=10; belt=false; speed=25; collided=false; r.advance(100)
hits[probes+1]=true
speed=0; collided=true; r.advance(3)
assert(ejections==2 and ragdolls==2 and lastExit.x==-1.5 and lastExit.y==0, 'При стіні попереду обирається безпечний бік')
assert(pedVelocity.x<0 and math.abs(pedVelocity.y)<0.001, 'Інерція спрямована від стіни')
vehicle=10; speed=25; collided=false; r.advance(300)
hits[probes+1], hits[probes+2], hits[probes+3]=true,true,true
speed=0; collided=true; r.advance(3)
assert(ejections==2, 'За відсутності вільного шляху персонаж не переноситься крізь геометрію')
speed=25; collided=false; r.advance(300); pendingProbe=true
speed=0; collided=true; r.advance(3)
belt=true; r.advance(3); pendingProbe=false
assert(ejections==2, 'Зміна стану паска скасовує незавершену перевірку')
belt=false; canRagdoll=false; speed=25; collided=false; r.advance(300)
speed=0; collided=true; r.advance(3)
assert(ejections==2, 'Захист, що забороняє ragdoll, не залишає персонажа стояти після перенесення')
canRagdoll=true; belt=false; vehicle=0; collided=false; speed=0; r.advance(300)
vehicle=10; speed=25; r.advance(300)
speed=30; r.advance(1); r.advance(250)
speed=0; collided=true; r.advance(3)
assert(ejections==3, 'Сильний удар на межі вікна вимірювання не пропускається')
vehicle=0; collided=false; speed=0; r.advance(300)
vehicle=10; speed=25; r.advance(300)
speed=0; r.advance(20)
assert(ejections==3, 'Саме уповільнення без зіткнення не спричиняє виліт')
collided=true; r.advance(3)
assert(ejections==4, 'Зіткнення, отримане після уповільнення, враховується')
vehicle=0; collided=false; speed=0; r.advance(300)
vehicle=10; speed=25; r.advance(300); pendingProbe=true
speed=0; collided=true; r.advance(3)
local previousProbes=probes
position={x=0.5,y=0,z=0}; pendingProbe=false; r.advance(3)
assert(ejections==5 and probes>previousProbes, 'Зміщення під час перевірки повторно перевіряє шлях із нової позиції')
print('PASS: сильне зіткнення, пасок, гальмування, низька швидкість і повторне спрацювання')
