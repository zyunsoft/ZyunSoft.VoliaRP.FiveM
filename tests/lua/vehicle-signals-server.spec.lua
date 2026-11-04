local Runtime=dofile('tests/lua/runtime.lua')
local r=Runtime.new();local e=r.env
local s={driver=11,occupied=20,health=200,bucket=0,screen='game',allowed=true,selected='char',writes=0}
r.load('shared/player/vehicle.lua');r.load('shared/player/vehicle-signals.lua')
r.load('shared/core/cooldowns.lua');r.load('server/core/cooldowns.lua')
local Signals=e.Volia.Vehicle.Signals
local state={set=function(self,key,value,replicate)assert(key==Signals.stateKey and replicate);self[key]=value;s.writes=s.writes+1 end}
e.Entity=function(entity)assert(entity==20);return {state=state}end
e.Volia.ServiceClient={Server={PlayerConnection={get=function()return {characters={{id='char',status=2}}}end}}}
e.Volia.Player.State={getSelectedCharacterId=function()return s.selected end}
e.Volia.Player.Actions={allows=function()return s.allowed end}
e.Volia.UI.Screens={get=function()return {id=s.screen}end}
e.GetPlayerPed=function()return 11 end
e.NetworkGetEntityFromNetworkId=function(id)return id==42 and 20 or 0 end
e.DoesEntityExist=function(entity)return entity==11 or entity==20 end
e.GetEntityHealth=function()return s.health end
e.GetEntityType=function()return 2 end
e.GetPlayerRoutingBucket=function()return 0 end
e.GetEntityRoutingBucket=function()return s.bucket end
e.GetVehiclePedIsIn=function()return s.occupied end
e.GetPedInVehicleSeat=function()return s.driver end
r.load('server/core/player/context.lua');dofile('tests/lua/vehicle-state-fixture.lua')(r,'server');r.load('server/features/vehicle/signals.lua')
local function call(signal,id)
 local result;e.Volia.UI.Requests.handlers['vehicle-signals-toggle'](1,{signal=signal,networkId=id or 42},function(value)result=value end)
 return result
end
for _,step in ipairs({{'left','left'},{'left','off'},{'right','right'},{'left','left'},{'hazards','hazards'},{'hazards','off'},{'hazards','hazards'},{'right','right'}})do
 r.advance(250);local result=call(step[1]);assert(result.ok and result.mode==step[2] and state[Signals.stateKey]==step[2])
end
local before=s.writes
for _,bad in ipairs({'off','bad',{},3})do assert(not call(bad).ok)end
assert(not call('left',0).ok and not call('left',42.5).ok and not call('left',0/0).ok)
for key,bad in pairs({driver=12,occupied=0,health=0,bucket=1,screen='inventory',allowed=false,selected='other'})do
 local previous=s[key];s[key]=bad;assert(not call('left').ok,key..' must be rejected');s[key]=previous
end
assert(s.writes==before,'Invalid input, passengers, other dimensions, dead/knocked and inactive characters cannot change signals')
r.advance(1000)
for _=1,4 do assert(call('left').ok)end
assert(call('left').cooldown,'Server rate limit bounds repeated changes')
local retained=state[Signals.stateKey]
s.driver=12;s.occupied=0
assert(state[Signals.stateKey]==retained,'Lights belong to the vehicle after the driver leaves')
print('PASS: authoritative signal transitions, driver checks, account/screen/bucket restrictions and rate limiting')
