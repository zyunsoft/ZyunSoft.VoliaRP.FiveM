local Runtime=dofile('tests/lua/runtime.lua')
local r=Runtime.new();local e=r.env;local definition
e.Volia.Minigames={register=function(_,value)definition=value end}
r.load('client/features/minigames/button-mash.lua')
local function game(extra)
 local config={increment=40,decay=10,timeout=20,holdThreshold=70,holdDuration=3}
 for key,value in pairs(extra or{})do config[key]=value end
 return definition.create(config)
end
local g=game()
g:update(1,true);g:update(1,true)
assert(g.value==70 and g.heldSeconds==0,'Reaching the threshold cannot credit the past interval')
g:update(1,true);assert(g.value==100 and g.heldSeconds==0)
assert(g:update(2,false)==nil and g.heldSeconds==2 and g.value==80,'Reaching maximum does not bypass hold duration')
assert(g:update(1,false)=='success' and g.heldSeconds==3)
g=game({initial=80})
g:update(3,false)
assert(g.heldSeconds==1 and g.value==50,'Crossing below the threshold credits only the supported fraction of the frame')
g:update(1,false);assert(g.heldSeconds==1,'Below threshold pauses the timer')
g:update(0,true);assert(g.value==80 and g.heldSeconds==1)
g:update(1,false);assert(g.heldSeconds==2,'New presses resume accumulated time')
g=game({timeout=3,holdDuration=3,initial=70,decay=0})
assert(g:update(5,false)=='success' and g.heldSeconds==3,'Exact success at the deadline wins')
g=game({timeout=3,holdDuration=3})
assert(g:update(10,true)=='failure' and g.heldSeconds==0,'A late press cannot bypass the deadline')
for _,extra in ipairs({{holdDuration=0},{holdDuration=-1},{holdDuration=0/0},{holdDuration=21},{holdThreshold=0},{holdThreshold=101},{holdThreshold=100}})do
 assert(not pcall(game,extra),'Invalid hold configuration must be rejected')
end
g=definition.create({increment=100,decay=0})
assert(g:update(0,true)=='success' and g.holdDuration==nil,'Existing fill-only interactions keep their behavior')
print('PASS: threshold crossing, pause/resume, precise held time, timeout and backwards compatibility')
