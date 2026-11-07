local Runtime=dofile('tests/lua/runtime.lua');local r=Runtime.new();local e=r.env
local mt={};mt.__sub=function(a,b)return setmetatable({x=a.x-b.x,y=a.y-b.y,z=a.z-b.z},mt)end;mt.__len=function(a)return math.sqrt(a.x*a.x+a.y*a.y+a.z*a.z)end
local function vec(x)return setmetatable({x=x,y=0,z=0},mt)end
local range,armed,aiming,dead,los,distance=50,1,1,false,1,20
local result={entity=2,hit=true,point=vec(20)}
e.PlayerPedId=function()return 1 end;e.PlayerId=function()return 10 end
e.IsPedArmed=function()return armed end;e.IsPlayerFreeAiming=function()return aiming end;e.IsAimCamActive=function()return false end
e.GetSelectedPedWeapon=function()return 123 end
e.GetMaxRangeOfCurrentPedWeapon=function()return range end
e.GetEntityCoords=function(id)return vec(id==1 and 0 or distance)end
e.DoesEntityExist=function(id)return id==2 and 1 or false end;e.IsEntityAPed=function()return 1 end
e.IsEntityDead=function()return dead end;e.HasEntityClearLosToEntity=function()return los end
e.GetEntityPlayerIsFreeAimingAt=function()return 1,2 end
r.load('client/core/aiming/service.lua');local A=e.Volia.Aiming;A.trace=function()return result end
assert(A.isAiming() and A.livingTarget(),'Numeric native booleans support living targets, including animals')
dead=1;assert(not A.livingTarget());dead=false
range=10;assert(not A.livingTarget());range=50
los=false;assert(not A.livingTarget());los=1
result={entity=0,hit=true,point=vec(5)};assert(not A.livingTarget(),'Camera obstacle blocks a distant free-aim candidate')
result={entity=0,hit=false,point=vec(50)};assert(A.livingTarget(),'Native aim query covers distant peds absent from ray result')
armed=false;assert(not A.isAiming());armed=1;aiming=false;assert(not A.livingTarget())
print('PASS: aiming range, living peds, obstacles, numeric native booleans and distant native aim fallback')

aiming=1
A.trace=function()e.GetSelectedPedWeapon=function()return 456 end;return result end
assert(not A.livingTarget(),'Weapon change during asynchronous trace discards previous range result')
print('PASS: aiming trace identity guard')
