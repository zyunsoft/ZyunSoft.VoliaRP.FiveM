local Runtime = dofile('tests/lua/runtime.lua')
local r = Runtime.new()
local e = r.env
local game, vehicle, blocked = true, false, 0
e.Volia.UI = {isScreenActive=function(name) return name=='game' and game end}
e.PlayerPedId = function() return 1 end
e.IsPedInAnyVehicle = function() return vehicle end
e.DisableControlAction = function(group, control, disabled)
	assert(group==0 and control==21 and disabled)
	blocked=blocked+1
end
r.load('client/features/player/sprint-policy.lua')
local sprint = e.Volia.Player.Sprint
assert(sprint.canSprint(1)==true, 'Default sprint policy allows sprint')
r.advance(1); assert(blocked==0)
sprint.canSprint=function() return false end
r.advance(1); assert(blocked>0, 'Denied sprint blocks the native sprint action')
local previous=blocked
vehicle=true; r.advance(1); assert(blocked==previous, 'Sprint policy does not intercept vehicle input')
vehicle=false; game=false; r.advance(1); assert(blocked==previous)
game=true; r.advance(250); assert(blocked>previous, 'Policy applies again after returning to the game')
io.write('PASS: default sprint policy, native denial, vehicle isolation and screen lifecycle\n')
