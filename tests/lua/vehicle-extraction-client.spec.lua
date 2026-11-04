local Runtime=dofile('tests/lua/runtime.lua')
local function fixture()
 local r=Runtime.new();local e=r.env;local s={callbacks={},requests={},sent={},input=0,flags={[26]=true,[27]=true},policies={}}
 r.load('shared/player/vehicle.lua');r.load('shared/player/vehicle-extraction.lua')
 e.PlayerPedId=function()return s.localVictim and 2 or 1 end
 e.GetVehiclePedIsIn=function(ped)return ped==1 and s.seated and 30 or ped==2 and not s.outside and 30 or 0 end
 e.GetPedInVehicleSeat=function(_,seat)return seat==-1 and s.driver and 1 or seat==0 and (s.replaced and 3 or 2) or 0 end
 e.DoesEntityExist=function()return true end;e.IsEntityAVehicle=function()return true end;e.IsEntityDead=function()return false end
 e.IsPedAPlayer=function()return not s.npc end
 e.GetEntityModel=function(entity)return entity+100 end
 e.NetworkGetNetworkIdFromEntity=function(entity)return entity==30 and 20 or entity==2 and 22 or 23 end
 e.NetworkGetEntityFromNetworkId=function(id)return id==20 and 30 or id==22 and 2 or 0 end
 e.NetworkHasControlOfEntity=function()return not s.noControl end
 e.GetVehicleSpeed=function()return 0 end;e.GetEntitySpeed=function()return s.speed or 0 end
 e.GetIsDoorValid=function(_,door)return door>=0 and door<=3 end
 e.GetVehicleDoorLockStatus=function()return s.locked and 2 or 1 end
 e.IsVehicleDoorDamaged=function(_,door)return s.missingDoor==door end
 e.GetPedConfigFlag=function(_,flag)return s.flags[flag]end
 e.SetPedCanBeDraggedOut=function(ped,value)assert(ped==2);s.flags[26]=not value end
 e.SetPedConfigFlag=function(ped,flag,value)assert(ped==2);s.flags[flag]=value end
 e.TaskLeaveVehicle=function(ped,vehicle,flags)assert(ped==2 and vehicle==30 and flags==4160);s.bailouts=(s.bailouts or 0)+1 end
 e.Volia.Vehicle.Seatbelt={reset=function()s.beltReset=true end}
 e.ClearPedTasks=function(ped)if ped==2 then assert(s.bailouts);s.targetCleared=true;return end;assert(ped==1,'Never clear the victim animation');s.cleared=true end
 e.TaskEnterVehicle=function(ped,vehicle,timeout,seat,speed,flags)
  assert(ped==1 and vehicle==30 and timeout==-1 and seat==0 and speed==1.0)
  assert(flags==524288+8,'Native extraction must never enter or warp into the selected seat');s.task=true
 end
 e.IsPedJacking=function()return s.jacking end;e.IsPedBeingJacked=function()return s.jacked end
 e.IsDisabledControlJustPressed=function(_,control)return s.cancel and control==23 or false end
 e.Volia.Vehicle.Seats={limit=function()return 1 end}
 e.Volia.Player.Actions={allows=function()return not s.knocked end,register=function(id,fn)s.policies[id]=fn end}
 e.Volia.Animations={isAvailable=function(_,options)return not s.knocked and(not s.task or options.allowVehicleEntry)end}
 e.Volia.ContextMenus={canAct=function(id)return id=='vehicle-interior' and s.seated and not s.closed end,activeTarget=function()if not s.closed then return 30 end end,isTargetInRange=function()return not s.far end,close=function()s.closed=true end}
 e.Volia.UI={callback=function(name,fn)s.callbacks[name]=fn end,isScreenActive=function()return true end,
  isGameplayInputAvailable=function(token)return s.input==0 or token==s.token end,
  acquireGameplayInput=function(token)s.input=s.input+1;s.token=token;return function()s.input=s.input-1 end end,
  consumeGameplayControl=function(control)assert(control==23);s.consumed=true end,consumePausePress=function()end,
  blockGameplayControlsWithCamera=function()end,send=function(value)s.sent[#s.sent+1]=value end,
  requestServer=function(name,data,done)
   s.requests[#s.requests+1]={name=name,data=data}
   if name=='vehicle-extract-options'then s.optionsReply=done
   elseif name=='vehicle-extract-begin'then if s.deferBegin then s.beginReply=done else done({ok=true,sessionId='extract:1'})end
   elseif name=='vehicle-extract-execute'then if s.deferExecute then s.executeReply=done else done({ok=true,execute=true})end
   elseif name=='vehicle-extract-confirm'then s.confirm=done else done({ok=true})end
  end}
 e.Volia.Minigames={start=function()error('Extraction must not start a minigame')end}
 e.Volia.Cooldowns={notifyBlocked=function()end}
 dofile('tests/lua/vehicle-state-fixture.lua')(r,'client');r.load('client/features/vehicle/extraction.lua')
 function s.begin()s.callbacks['vehicle-extract-start']({networkId=20,targetId=22,seat=0},function(value)s.response=value end)end
 function s.count(name)local n=0;for _,request in ipairs(s.requests)do if request.name=='vehicle-extract-'..name then n=n+1 end end;return n end
 return r,e,s
end
local r,e,s=fixture();r.advance(1000);assert(s.count('options')==1,'Only one unresolved names query')
s.optionsReply({ok=true,networkId=20,occupants={{seat=0,targetId=22,label='Незнайомка · #2'}}})
assert(s.sent[#s.sent].payload.occupants[1].label=='Незнайомка · #2')
r.advance(1000);assert(s.count('options')==1,'Unchanged seats do not flood transport')
s.begin();r.advance(1)
assert(s.input==1 and s.closed and s.task,'Extraction starts the native task directly after authorization')
s.outside=true;s.jacking=true;r.advance(1);assert(not s.confirm)
s.jacking=false;s.jacked=true;r.advance(1);assert(not s.confirm)
s.jacked=false;r.advance(1);assert(s.confirm,'Wait for both native animation tasks to finish')
s.confirm({ok=true,success=true});assert(s.input==0 and s.cleared and s.consumed and s.count('cancel')==0)
for _,field in ipairs({'cancel','locked','replaced','knocked','far'})do
 r,e,s=fixture();s.begin();r.advance(1);s[field]=true;r.advance(1)
 assert(s.input==0 and s.cleared and s.count('cancel')==1 and s.consumed)
end
r,e,s=fixture();s.deferBegin=true;s.begin();r.emit('volia:player:character:loading',0);s.beginReply({ok=true,sessionId='late'})
assert(s.count('cancel')==1 and not s.complete)
local prepare={id='extract:1',mode='outside',networkId=20,targetId=22,model=130,targetModel=102,seat=0}
r,e,s=fixture();s.localVictim=true
r.emit('volia:vehicle:extract:prepare',1,prepare);assert(s.flags[26]and s.flags[27],'Local events cannot authorize dragging')
r.emit('volia:vehicle:extract:prepare',65535,prepare);assert(not s.flags[26]and not s.flags[27])
assert(not s.policies['vehicle-extraction']('vehicle:engine') and s.policies['vehicle-extraction']('chat'))
r.emit('volia:vehicle:extract:release',65535,'wrong');assert(not s.flags[26])
r.emit('volia:vehicle:extract:release',65535,'extract:1');assert(s.flags[26]and s.flags[27]and s.policies['vehicle-extraction']('vehicle:engine'))
for _,event in ipairs({'volia:player:character:loading','onClientResourceStop'})do
 r,e,s=fixture();s.localVictim=true;r.emit('volia:vehicle:extract:prepare',65535,prepare);r.emit(event,0,'volia')
 assert(s.flags[26]and s.flags[27],'Lifecycle restores the original native flags')
end
r,e,s=fixture();s.localVictim=true;s.noControl=true;r.emit('volia:vehicle:extract:prepare',65535,prepare)
assert(s.flags[26]and r.sent[#r.sent].args[2]==false)
r,e,s=fixture();s.npc=true;r.emit('volia:vehicle:extract:prepare',65535,prepare);assert(not s.flags[26])
r.advance(21000);assert(s.flags[26]and s.flags[27],'A lost release cannot leave target flags leased forever')
print('PASS: extraction input, exact native seat/task, paired completion, cancellation and target ownership cleanup')
r,e,s=fixture();s.seated=true;s.driver=true;s.locked=true;s.speed=15;s.begin();r.advance(1)
assert(s.response.ok and s.count('execute')==1,'The driver requests ejection directly without a minigame')
assert(not s.task and not s.bailouts,'The driver must never receive an entry or exit task')
s.outside=true;r.advance(1);assert(s.confirm);s.confirm({ok=true,success=true});assert(s.input==0 and not s.cleared)
r,e,s=fixture();s.seated=true;s.driver=true;s.begin();r.advance(1);s.driver=false;r.advance(1)
assert(s.count('cancel')==1 and s.input==0)
r,e,s=fixture();s.localVictim=true;s.locked=true
prepare.mode='driver'
r.emit('volia:vehicle:extract:prepare',65535,prepare);assert(not s.flags[26]and not s.beltReset)
r.emit('volia:vehicle:extract:eject',1,prepare.id);assert(not s.bailouts)
r.emit('volia:vehicle:extract:eject',65535,'wrong');assert(not s.bailouts)
r.emit('volia:vehicle:extract:eject',65535,prepare.id);r.emit('volia:vehicle:extract:eject',65535,prepare.id)
assert(s.bailouts==1 and not s.beltReset,'Animated bailout ignores the belt but does not clear it before exit')
s.outside=true;r.emit('volia:vehicle:extract:release',65535,prepare.id)
assert(s.beltReset and not s.targetCleared,'Do not interrupt the landing animation once outside')
r,e,s=fixture();s.localVictim=true;r.emit('volia:vehicle:extract:prepare',65535,prepare)
r.emit('volia:vehicle:extract:eject',65535,prepare.id);r.emit('onClientResourceStop',0,'volia')
assert(s.targetCleared and not s.beltReset and s.flags[26]and s.flags[27],'Canceling before exit restores the original state')

r,e,s=fixture();s.seated=true;s.driver=true;s.deferExecute=true;s.begin();r.advance(1)
s.outside=true;r.advance(1)
assert(s.input==1 and s.count('cancel')==0 and not s.confirm,'A replicated bailout may precede the driver grant reply')
s.executeReply({ok=true,execute=true});r.advance(1);assert(s.confirm);s.confirm({ok=true,success=true})
assert(s.input==0 and s.count('cancel')==0)

r,e,s=fixture();s.localVictim=true
r.emit('volia:vehicle:extract:prepare',65535,prepare)
e.Volia.Vehicle.Seatbelt.reset=function()error('belt cleanup failed')end
s.outside=true;r.emit('volia:vehicle:extract:release',65535,prepare.id)
assert(s.flags[26] and s.flags[27] and s.policies['vehicle-extraction']('vehicle:engine'),
 'Belt cleanup failure must not strand drag flags or action restrictions')

r,e,s=fixture();s.locked=true;s.missingDoor=0;s.begin();assert(not s.response.ok,'Another missing door cannot expose this seat')
r,e,s=fixture();s.locked=true;s.missingDoor=1;s.begin();r.advance(1);assert(s.task,'The matching missing door allows direct native extraction without unlocking the car')
r,e,s=fixture();s.localVictim=true;s.locked=true;prepare.mode='outside'
r.emit('volia:vehicle:extract:prepare',65535,prepare);assert(s.flags[26],'Victim owner rejects a forged missing-door claim')
s.missingDoor=1;r.emit('volia:vehicle:extract:prepare',65535,prepare);assert(not s.flags[26],'Victim owner verifies the matching damaged door')
