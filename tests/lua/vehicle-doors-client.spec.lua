local Runtime=dofile('tests/lua/runtime.lua')
local r=Runtime.new();local e=r.env
local s={menu='target-vehicle',occupied=0,position={x=0,y=3,z=0},index=4,requests={},sent={},callbacks={}}
r.load('shared/player/vehicle.lua');r.load('shared/vehicle/state.lua')
e.PlayerPedId=function()return 1 end;e.IsEntityDead=function()return false end;e.DoesEntityExist=function()return true end
e.GetEntityModel=function()return 123 end;e.GetEntityHeading=function(entity)return entity==1 and (s.heading or 0) or 0 end
e.GetHeadingFromVector_2d=function(x,y)return math.deg(math.atan(-x,y))%360 end
e.SetEntityHeading=function(_,heading)s.heading=heading end
e.TaskAchieveHeading=function(_,heading)if not s.stuckTurn then s.heading=heading end end
e.NetworkGetEntityIsNetworked=function()return true end;e.NetworkGetNetworkIdFromEntity=function()return 42 end
e.GetVehiclePedIsIn=function()return s.occupied end;e.GetPedInVehicleSeat=function()return s.passenger and 2 or 1 end
e.GetVehicleDoorLockStatus=function()return s.locked and 2 or 1 end;e.GetEntitySpeed=function()return 0 end
e.GetEntityCoords=function(entity)return entity==1 and s.position or {x=0,y=0,z=0}end
e.GetEntityBoneIndexByName=function(_,name)return name=='bonnet' and 4 or -1 end
e.GetWorldPositionOfEntityBone=function()return{x=0,y=1,z=1}end
e.GetOffsetFromEntityGivenWorldCoords=function(_,x,y,z)
 return setmetatable({},{__index={x=x,y=y,z=z},__newindex=function()error('Native vector3 components are read-only')end})
end
e.GetOffsetFromEntityInWorldCoords=function(_,x,y,z)return{x=x,y=y,z=z}end
e.GetModelDimensions=function()return{x=-(s.halfWidth or 1),y=-2.5,z=-0.5},{x=s.halfWidth or 1,y=2.5,z=1}end
e.GetEntryPositionOfDoor=function()return{x=-1.2,y=0,z=0}end
e.GetIsDoorValid=function(_,index)return index==s.index end;e.IsVehicleDoorDamaged=function()return false end
e.GetVehicleDoorAngleRatio=function()return s.ratio or 0 end
e.IsDisabledControlJustPressed=function()return s.escape end
e.TaskFollowNavMeshToCoord=function(_,x,y,z)if not s.pathBlocked then s.position={x=x,y=y,z=z}end end
e.TaskTurnPedToFaceCoord=function(_,x,y,z,duration)s.facing={x=x,y=y,z=z};assert(duration==500)end
e.ClearPedTasks=function()s.cleared=(s.cleared or 0)+1 end
e.TaskOpenVehicleDoor=function(ped,vehicle,timeout,seat)s.task={ped=ped,vehicle=vehicle,seat=seat};s.taskCalls=(s.taskCalls or 0)+1 end
e.SetEntityCollision=function()error('World collision must remain enabled')end
e.SetEntityNoCollisionEntity=function()error('Pair collision must remain enabled')end
e.TaskPlayAnim=function()error('Do not manually play clips that block panel movement')end
e.Volia.Player.Actions={allows=function()return not s.blocked end}
e.Volia.Animations={isAvailable=function(_,options)return not s.physics and (not s.task or options.allowVehicleEntry)end}
e.Volia.Animations.acquire=function(_,owner,onStop)
 assert(owner=='vehicle-doors');s.animationOwned=true
 local released=false
 return {load=function(_,kind,dict,alive)return alive() and not s.missingAnimation end,
  play=function(_,dict,name,phase,options)
   assert(options.flags==48)
   if s.index>=4 then assert(dict=='anim@scripted@hs4f@ig14_open_car_trunk@male@')
   else assert(dict=='veh@std@ds@enter_exit' and name=='d_close_out')end
   s.clip=name;return 1800
  end,
  release=function()if not released then released=true;s.animationOwned=false;onStop()end end}
end
e.Volia.ContextMenus={canAct=function(menu)return menu==s.menu end,activeTarget=function()return 20 end,close=function()s.menu=nil end}
e.Volia.Minigames={start=function()error('Door interactions must not start a minigame')end}
e.Volia.Cooldowns={notifyBlocked=function()s.cooldown=true end}
e.Volia.UI={isScreenActive=function()return true end,isGameplayInputAvailable=function()return true end,
 acquireGameplayInput=function()s.input=true;return function()s.input=false end end,
 blockGameplayControlsWithCamera=function()end,consumePausePress=function()end,
 send=function(v)s.sent[#s.sent+1]=v end,callback=function(name,fn)s.callbacks[name]=fn end,
 requestServer=function(name,data,done)
  s.requests[#s.requests+1]={name=name,data=data};s.reply=done
  if name=='vehicle-door-cancel' then done({ok=true})end
 end}
r.load('client/core/vehicle/parts.lua');r.load('client/features/vehicle/doors.lua');r.advance(1)
assert(#s.sent[1].payload.items==1)
local result
local function start(id,open)
 s.callbacks['vehicle-door-toggle']({networkId=42,index=s.index,open=open~=false},function(v)result=v end)
 assert(s.requests[#s.requests].name=='vehicle-door-request')
 s.reply({ok=true,sessionId=id});r.advance(1)
 if (s.index>=4 or open==false) and s.occupied==0 then r.advance(1100)end
end
start('hood')
assert(result.ok and s.input and s.position.y>3,'Actor steps clear of the lid')
assert(s.requests[#s.requests].name=='vehicle-door-execute' and not s.task)
assert(s.clip=='open_trunk_rushed' and s.heading==180,'Hood interaction faces the lid and plays the stock hand gesture')
local late=s.reply;s.ratio=1;r.advance(1)
assert(not s.input and not s.animationOwned,'Actual panel completion releases local input before a slow persistence acknowledgement')
late({ok=true,success=true});s.ratio=0
-- A valid boot has no named bone on this fixture; it must still appear behind the car.
s.menu='target-vehicle';s.index=5;s.position={x=0,y=-3,z=0};r.advance(250)
local bootOptions=s.sent[#s.sent].payload
assert(bootOptions.items[1].index==5,'Native-valid unnamed boot appears in the exterior menu')
start('boot');assert(s.clip=='open_trunk_rushed' and s.heading==0)
s.reply({ok=true,success=true});r.advance(2000);assert(not s.input and not s.animationOwned)
s.menu='target-vehicle';s.ratio=1;start('boot-close',false)
assert(s.clip=='close_trunk','Closing uses the closing clip')
s.reply({ok=true,success=true});r.advance(2000);assert(not s.input and not s.animationOwned)
s.ratio=0
s.menu='target-vehicle';s.index=0;s.position={x=-1.2,y=0,z=0}
start('door')
assert(not s.task,'Native task cannot start before server authorization')
s.reply({ok=true,task=true});r.advance(2)
assert(s.input and s.task.seat==-1 and s.taskCalls==1,'Native task opens the selected seat door without entry or custom clips')
r.emit('volia:vehicle:door:ended',7,'door',true);assert(s.input,'Forged completion cannot release the action')
r.emit('volia:vehicle:door:ended',65535,'door',true)
assert(not s.input and s.cleared>0)
s.task=nil;s.menu='target-vehicle';s.ratio=1
start('close',false)
assert(s.position.x<=-2.2 and s.requests[#s.requests].name=='vehicle-door-execute' and s.taskCalls==1 and s.clip=='d_close_out' and s.animationOwned,'Closing animates the hands, moves actor outside panel sweep and uses owner native')
s.reply({ok=true,success=true});assert(not s.input)
s.menu='target-vehicle';s.position={x=-1.2,y=0,z=0};s.ratio=0
start('knock');s.reply({ok=true,task=true});s.blocked=true;r.advance(1)
assert(not s.input and s.requests[#s.requests].name=='vehicle-door-cancel','Knock clears the native task and reservation')
s.blocked=false;s.task=nil;s.menu='target-vehicle';s.index=4;s.position={x=0,y=3.8,z=0};s.pathBlocked=true
local before=#s.requests;start('blocked');r.advance(3100)
assert(not s.input and #s.requests==before+2 and s.requests[#s.requests].name=='vehicle-door-cancel','Blocked clearance never starts physical motion')
s.pathBlocked=false;s.menu='target-vehicle';s.position={x=0,y=3,z=0};s.ratio=1
start('hood-close',false);assert(s.clip=='close_trunk' and s.animationOwned)
s.blocked=true;r.advance(1)
assert(not s.input and not s.animationOwned and s.requests[#s.requests].name=='vehicle-door-cancel',
 'Knock during a lid gesture releases animation, input and server reservation')
s.blocked=false;s.menu='target-vehicle';s.position={x=0,y=3,z=0};s.missingAnimation=true;s.ratio=0
before=#s.requests;start('missing-clip')
assert(not s.input and not s.animationOwned and #s.requests==before+2 and s.requests[#s.requests].name=='vehicle-door-cancel',
 'Missing clip never moves the lid or leaves an animation lease')
s.missingAnimation=false;s.menu='target-vehicle';s.position={x=0,y=3,z=0};s.heading=0;s.stuckTurn=true
before=#s.requests;start('failed-turn');r.advance(1600)
assert(s.input and s.animationOwned and s.heading==180 and s.requests[#s.requests].name=='vehicle-door-execute','A stalled native turn settles heading in place and then animates the lid')
s.reply({ok=true,success=true});assert(not s.input and not s.animationOwned)
s.stuckTurn=false;s.menu='target-vehicle';s.index=0;s.halfWidth=1.5;s.position={x=-1.2,y=0,z=0};s.ratio=1
start('wide-close',false)
assert(s.input and s.animationOwned and s.requests[#s.requests].name=='vehicle-door-execute',
 'The planned clearance point on a wider model cannot cancel its own closing interaction')
s.position.y=2;r.advance(1)
assert(not s.input and not s.animationOwned and s.requests[#s.requests].name=='vehicle-door-cancel',
 'Moving away from the planned clearance still cancels the interaction')
s.halfWidth=nil
s.stuckTurn=false;s.menu='vehicle-interior';s.occupied=20;s.position={x=0,y=0,z=0}
start('driver');assert(s.requests[#s.requests].name=='vehicle-door-execute');s.reply({ok=true,success=true});assert(not s.input)
s.menu='vehicle-interior';s.passenger=true;r.advance(250)
local options;for _,message in ipairs(s.sent)do if message.type=='ui:vehicle-door-options' then options=message.payload end end
assert(#options.items==0)
print('PASS: no minigames/collision overrides, native open authorization, clearance for close/lids, actual completion and cleanup')
