local Runtime=dofile('tests/lua/runtime.lua');local r=Runtime.new();local e=r.env
local vectorTag={}
e.type=function(value)if type(value)=='table'and getmetatable(value)==vectorTag then return 'vector3'end;return type(value)end
local function vector(x,y,z)return setmetatable({x=x,y=y,z=z},vectorTag)end
e.Volia.World={WaterSurfaces={{0,10,0,10,5}}}
r.load('server/core/player/spawn-position.lua')
local validate=e.Volia.Player.SpawnPosition.validate
local saved={x=50,y=50,z=30}
assert(validate(saved,vector(50,50,30)),'Native server vector3 coordinates are valid')
assert(validate(saved,vector(51,50,30),vector(51,50,30)),'Confirmed native coordinates are supported')
assert(not validate(saved,vector(60,50,30)),'Horizontal range remains enforced')
assert(not validate(saved,vector(50,50,40)),'Unexpected elevation remains rejected')
assert(not validate(saved,vector(50,50,30),true),'Malformed confirmation is rejected safely')
assert(not validate(saved,vector(0/0,50,30)),'Nonfinite coordinates are rejected')
assert(validate({x=5,y=5,z=0},vector(5,5,5)),'Known water placement remains supported')
print('PASS: server native vectors, confirmation, distance, elevation, water and malformed positions')
