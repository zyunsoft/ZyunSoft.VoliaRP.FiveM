local Runtime=dofile('tests/lua/runtime.lua')
local r=Runtime.new();local e=r.env
local s={screen='game',allowed=true,driver=1,occupied=10,owner=1,model=100,networkId=42,streamed=true,mask=0,calls=0,requests={},states={}}
r.load('shared/player/vehicle.lua');r.load('shared/player/vehicle-signals.lua')
local Signals=e.Volia.Vehicle.Signals
local change,cacheChange
local bagReads=0
e.AddStateBagChangeHandler=function(key,filter,callback)
 if key==nil then cacheChange=callback;return 8 end
 assert(key==Signals.stateKey and filter==nil);change=callback;return 9 end
e.RemoveStateBagChangeHandler=function(id)assert(id==9 or id==8);s.removed=true end
e.GetEntityFromStateBagName=function()return s.streamed and 10 or 0 end
e.GetGamePool=function(name)assert(name=='CVehicle');return s.streamed and {10}or{}end
e.NetworkGetEntityIsNetworked=function()return true end
e.Entity=function()return {state=setmetatable({},{__index=function(_,key)bagReads=bagReads+1;return s.states[key]end})}end
e.DoesEntityExist=function()return s.streamed end
e.IsEntityAVehicle=function()return true end
e.GetEntityModel=function()return s.model end
e.NetworkGetNetworkIdFromEntity=function()return s.networkId end
e.NetworkGetEntityOwner=function()return s.owner end
e.GetVehicleIndicatorLights=function()return s.mask end
e.SetVehicleIndicatorLights=function(vehicle,side,on)
 assert(vehicle==10);s.calls=s.calls+1
 local bit=side==1 and 1 or 2
 s.mask=on and(s.mask|bit)or(s.mask&(~bit))
end
e.PlayerPedId=function()return 1 end
e.GetVehiclePedIsIn=function()return s.occupied end
e.GetPedInVehicleSeat=function()return s.driver end
e.IsEntityDead=function()return false end
e.Volia.UI.isScreenActive=function(id)return s.screen==id end
e.Volia.UI.isGameplayInputAvailable=function()return s.allowed end
e.Volia.UI.requestServer=function(name,data,done)
 assert(name=='vehicle-signals-toggle');s.requests[#s.requests+1]=data;s.reply=done
end
e.Volia.Cooldowns={notifyBlocked=function()s.cooldown=true end}
r.load('shared/vehicle/state.lua');r.load('shared/vehicle/synchronization.lua');r.load('client/core/vehicle/registry.lua')
r.load('client/core/vehicle/state-cache.lua');r.load('client/features/vehicle/signals.lua')
local function replicate(mode)
 s.states[Signals.stateKey]=mode;cacheChange('entity:42',Signals.stateKey,mode);change('entity:42',Signals.stateKey,mode)
end
r.advance(1);assert(s.calls==0,'Unmanaged vehicles retain their native indicators')
replicate('left');assert(s.mask==1)
local calls=s.calls;r.advance(1000);assert(s.calls==calls,'Steady state never restarts native blinking')
local steadyReads=bagReads;r.advance(1500);assert(bagReads==steadyReads,'Indicator reconciliation reuses the event-invalidated cache')
replicate('right');assert(s.mask==2)
replicate('hazards');assert(s.mask==3)
replicate('off');assert(s.mask==0)
s.streamed=false;r.advance(500);replicate('hazards');calls=s.calls
assert(s.calls==calls,'A state bag can precede its entity')
s.streamed=true;r.advance(500);assert(s.mask==3 and s.calls==calls+2,'Newly streamed entities apply the existing state')
s.owner=2;calls=s.calls;r.advance(500);assert(s.calls==calls+2,'Ownership migration reapplies the authoritative mode')
s.mask=0;r.advance(500);assert(s.mask==3,'Native resets are reconciled without network messages')
replicate(nil);assert(s.mask==0)
s.mask=2;r.advance(500);assert(s.mask==2,'A cleared bag stops managing the vehicle')
replicate('left');s.model=200;s.networkId=43;s.states={};s.mask=2;r.advance(500)
assert(s.mask==2,'A recycled handle never inherits the former vehicle mode')
s.model=100;s.networkId=42
for _,signal in ipairs({'left','right','hazards'})do
 r.emit('volia:vehicle:signals:'..signal,0)
 assert(s.requests[#s.requests].signal==signal and s.requests[#s.requests].networkId==42)
 local count=#s.requests;r.emit('volia:vehicle:signals:'..signal,0);assert(#s.requests==count,'Only one toggle can be pending')
 s.reply({ok=true});assert(s.mask==2,'Replies cannot replay an older visual state over newer replication')
end
local count=#s.requests
s.allowed=false;r.emit('volia:vehicle:signals:left',0);s.allowed=true
s.driver=2;r.emit('volia:vehicle:signals:left',0);s.driver=1
s.occupied=0;r.emit('volia:vehicle:signals:left',0);s.occupied=10
s.screen='inventory';r.emit('volia:vehicle:signals:left',0);s.screen='game'
assert(#s.requests==count,'Menus, passengers, walking and other screens cannot toggle signals')
r.emit('volia:vehicle:signals:left',0);local stale=s.reply
r.emit('volia:player:character:loading',0)
r.emit('volia:vehicle:signals:right',0);stale({ok=false,error='stale'})
assert(#r.sent==0,'Old character replies cannot notify or unlock a new pending request')
s.reply({ok=true})
r.emit('onClientResourceStop',0,'volia');calls=s.calls
r.advance(1000);replicate('left');assert(s.removed and s.calls==calls,'Stopped observers and loops cannot mutate entities')
print('PASS: signal replication, stream-in, migration, native reset, handle reuse, input policy and lifecycle')

-- Exercise the real shared key-binding dispatcher, including menu focus and foot context.
do
 local r=Runtime.new();local e=r.env
 local vehicle,available,game,key=true,true,true,nil
 local events={}
 e.RegisterCommand=function()end;e.RegisterKeyMapping=function()end
 e.PlayerPedId=function()return 1 end
 e.IsPedInAnyVehicle=function()return vehicle end
 e.IsPedGettingIntoAVehicle=function()return false end
 e.DisableControlAction=function()end
 e.IsDisabledControlJustPressed=function(_,control)return key==control end
 e.IsDisabledControlJustReleased=function()return false end
 e.TriggerEvent=function(event)events[#events+1]=event end
 e.Volia.UI={isScreenActive=function()return game end,isGameplayInputAvailable=function()return available end,
  isGameplayControlConsumed=function()return false end}
 r.load('client/core/ui/key-bindings.lua')
 for control,signal in pairs({[174]='left',[175]='right',[173]='hazards'})do
  key=control;r.advance(1);key=nil;r.advance(1)
  assert(events[#events]=='volia:vehicle:signals:'..signal)
 end
 local count=#events
 available=false;key=174;r.advance(1);key=nil
 assert(#events==count,'Chat/menu focus prevents arrow bindings from reaching vehicle features')
 available=true;vehicle=false;key=175;r.advance(1);key=nil
 assert(#events==count,'Arrow keys on foot cannot dispatch vehicle signals')
 game=false;vehicle=true;key=173;r.advance(1);key=nil
 assert(#events==count,'Other screens cannot dispatch vehicle signals')
 print('PASS: production arrow bindings and shared input context')
end
