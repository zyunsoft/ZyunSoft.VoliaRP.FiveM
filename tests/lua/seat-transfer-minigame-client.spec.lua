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
 e.Volia.Minigames={start=function(kind,config,complete)
  assert(kind=='button-mash' and config.control==51 and config.increment>0 and config.decay>0)
  state.starts=state.starts+1;state.complete=complete;return 'game-'..state.starts
 end,cancel=function()state.cancels=(state.cancels or 0)+1;state.complete('cancelled')end}
 r.load('client/features/vehicle/seat-transfers.lua')
 function state.begin(id,source)r.emit('volia:vehicle:seat-transfer:minigame',source or 65535,{id=id or 'op',networkId=44,model=123,from=-1,target=1})end
 return r,e,state
end
local r,e,s=fixture();s.begin('op',0);assert(s.starts==0,'Local events cannot initiate a challenge')
s.begin();assert(s.starts==1 and #s.requests==0 and s.seat==-1)
s.begin();assert(s.starts==1,'Duplicate active delivery does not reset progress')
s.complete('success');assert(#s.requests==1 and s.requests[1].name=='vehicle-seat-transfer-minigame' and s.requests[1].data.success)
assert(s.seat==-1,'Minigame completion alone cannot move a ped without server authorization')
s.begin();assert(s.starts==1 and #s.requests==1,'A repeated completed challenge never restarts the game')
r,e,s=fixture();s.begin();s.alive=false;r.advance(101)
assert(s.cancels==1 and #s.requests==1 and s.requests[1].data.success==false,'Death cancels once and reports failure')
r,e,s=fixture();s.begin();s.speed=20;r.advance(101)
assert(s.cancels==1 and s.requests[1].data.success==false,'Unsafe speed cancels')
r,e,s=fixture();s.begin();r.emit('volia:vehicle:seat-transfer:end',65535,{id='op'})
assert(s.cancels==1 and #s.requests==0,'Server cleanup cancels owned game without sending a stale result')
r,e,s=fixture();s.begin();r.emit('onClientResourceStop',0,'volia');assert(s.cancels==1 and #s.requests==0)
print('PASS: transfer minigame ownership, dedup, trusted source, success, death, speed, server end and restart')
r,e,s=fixture();s.seat=0
r.emit('volia:vehicle:seat-transfer:step',65535,{id='step',sequence=1,networkId=44,model=123,from=0,target=-1})
assert(s.seat==-1 and s.captured.vehicle==10,'A passenger-to-driver step captures engine state before native placement')
