local Runtime=dofile('tests/lua/runtime.lua')
local function fixture()
 local r=Runtime.new();local e=r.env
 local state={vehicle=10,seat=-1,alive=true,speed=0,requests={},starts=0}
 e.PlayerPedId=function()return 1 end
 e.GetVehiclePedIsIn=function()return state.vehicle end
 e.NetworkGetEntityFromNetworkId=function(id)return id==44 and 10 or 0 end
 e.NetworkGetNetworkIdFromEntity=function()return 44 end
 e.GetEntityModel=function()return 123 end
 e.GetPedInVehicleSeat=function(_,seat)return seat==state.seat and 1 or 0 end
 e.IsEntityDead=function()return not state.alive end
 e.IsPlayerSwitchInProgress=function()return false end
 e.DoesEntityExist=function()return true end
 e.GetEntitySpeed=function()return state.speed end
 e.GetVehicleClass=function()return 0 end
 e.Volia.UI={isScreenActive=function()return true end,isGameplayInputAvailable=function()return true end,
  requestServer=function(name,data,done) state.requests[#state.requests+1]={name=name,data=data};done({ok=true}) end}
 e.Volia.ContextMenus={register=function()end,canAct=function()return false end,refresh=function()end}
 r.load('shared/player/vehicle.lua');r.load('shared/player/vehicle-presentation.lua');r.load('client/features/vehicle/presentation.lua')
 e.Volia.Vehicle.Seats={limit=function()return 2 end,isSeated=function(_,_,seat)return state.vehicle==10 and state.seat==seat end}
 e.Volia.Vehicle.Seatbelt={state=function()return state.belt end}
 e.Volia.Vehicle.Engine={captureEntry=function(vehicle,seat)
  if seat==-1 then assert(state.seat~=-1,'The engine snapshot must precede native driver placement')end
  state.captured={vehicle=vehicle,seat=seat}
 end}
 e.IsVehicleSeatFree=function(_,seat)return state.seat~=seat end
 e.SetPedIntoVehicle=function(_,_,seat)
  assert(state.captured and state.captured.seat==seat);state.seat=seat
 end
 e.Volia.Player.Actions={allows=function()return not state.knocked end}
 e.Volia.Minigames={start=function(kind,config,complete)
  assert(kind=='timed-action' and config.durationMs==2000);state.starts=state.starts+1;state.complete=complete;return 'progress'
 end,cancel=function()state.cancelled=true;state.complete('cancelled')end}
 r.load('client/features/vehicle/seat-transfers.lua')
 return r,e,state
end
local r,e,s
r,e,s=fixture();s.seat=0
r.emit('volia:vehicle:seat-transfer:step',65535,{id='step',sequence=1,networkId=44,model=123,from=0,target=-1});r.advance(1)
assert(s.seat==-1 and s.captured.vehicle==10,'A passenger-to-driver step captures engine state before native placement')
r,e,s=fixture();s.seat=0
local reply
e.Volia.UI.requestServer=function(_,_,done)reply=done end
r.emit('volia:vehicle:seat-transfer:step',65535,{id='late-step',sequence=1,networkId=44,model=123,from=0,target=-1});r.advance(1)
assert(reply)
e.Volia.UI.isGameplayInputAvailable=function()return false end
reply({ok=true})
assert(s.seat==0 and not s.captured,'Incapacitation while awaiting authorization cannot place the victim back into another seat')

local function step(r,source)
 r.emit('volia:vehicle:seat-transfer:step',source or 65535,{id='step',sequence=1,networkId=44,model=123,from=0,target=-1})
end
r,e,s=fixture();s.seat=0;step(r,1);r.advance(1);assert(s.seat==0 and #s.requests==0,'Untrusted events cannot move occupants')
for _,condition in ipairs({'belt','speed','death'})do
 r,e,s=fixture();s.seat=0
 if condition=='belt' then s.belt=true elseif condition=='speed' then s.speed=20 else s.alive=false end
 step(r);r.advance(1);assert(s.seat==0 and #s.requests==0,'Physical guards apply without a minigame: '..condition)
end
r,e,s=fixture();s.seat=0
local ready=false;e.Volia.UI.isGameplayInputAvailable=function()return ready end
step(r);r.advance(100);assert(#s.requests==0,'Wait for the closed menu to release input')
ready=true;r.advance(1);assert(s.seat==-1 and #s.requests==1,'Execute once the menu releases input')
for _,event in ipairs({'volia:player:character:loading','onClientResourceStop'})do
 r,e,s=fixture();s.seat=0;step(r);r.emit(event,0,'volia');r.advance(1)
 assert(s.seat==0 and #s.requests==0,'Lifecycle cancels queued steps')
end
print('PASS: authorized transfer steps, input handoff, physical checks and lifecycle cancellation')

local function beginProgress(r,source)
 r.emit('volia:vehicle:seat-transfer:progress',source or 65535,{id='progress',networkId=44,model=123,from=-1})
 r.advance(1)
end
r,e,s=fixture();beginProgress(r,1);assert(s.starts==0,'Only the server may start progress')
r,e,s=fixture();beginProgress(r);assert(s.starts==1 and s.seat==-1 and #s.requests==0)
beginProgress(r);assert(s.starts==1,'Repeated progress event cannot restart the timer')
s.complete('success');assert(s.requests[1].name=='vehicle-seat-transfer-progress' and s.requests[1].data.success and s.seat==-1,'Completion only requests the authorized step; it does not move the actor')
for _,reason in ipairs({'escape','knock','belt','speed','end','loading','stop'})do
 r,e,s=fixture();beginProgress(r)
 if reason=='escape' then s.complete('cancelled')
 elseif reason=='knock' then s.knocked=true
 elseif reason=='belt' then s.belt=true
 elseif reason=='speed' then s.speed=20
 elseif reason=='end' then r.emit('volia:vehicle:seat-transfer:end',65535,{id='progress'})
 elseif reason=='loading' then r.emit('volia:player:character:loading',0)
 else r.emit('onClientResourceStop',0,'volia')end
 r.advance(2)
 assert(s.seat==-1 and (reason=='escape' or s.cancelled),'Interrupted progress keeps the original seat: '..reason)
 assert(reason=='end' and #s.requests==0 or #s.requests==1 and s.requests[1].data.success==false,'Cancellation is reported once without echoing server completion')
 s.complete('success');assert(s.seat==-1 and #s.requests<=1,'Late completion cannot revive a cancelled progress')
end
print('PASS: timed transfer progress, duplicate/forged events, cancellation, knock and lifecycle cleanup')
