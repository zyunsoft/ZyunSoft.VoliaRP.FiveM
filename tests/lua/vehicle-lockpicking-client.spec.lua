local Runtime=dofile('tests/lua/runtime.lua')
local function fixture()
 local r=Runtime.new();local e=r.env;local s={requests={},callbacks={},sent={},input=0,releases=0,position={x=0,y=0,z=0},door={x=0,y=0,z=0},locked=true}
 r.load('shared/player/vehicle.lua');r.load('shared/player/vehicle-lockpicking.lua')
 e.PlayerPedId=function()return 1 end;e.DoesEntityExist=function()return true end
 e.IsEntityAVehicle=function()return true end;e.IsThisModelACar=function()return not s.bike end
 e.GetEntityModel=function()return 100 end;e.NetworkGetNetworkIdFromEntity=function()return 20 end
 e.GetEntitySpeed=function()return s.speed or 0 end;e.GetVehicleDoorLockStatus=function()return s.locked and 2 or 1 end
 e.HasEntityClearLosToEntity=function()return not s.wall end
 e.GetIsDoorValid=function(_,door)return door==0 end;e.IsVehicleDoorDamaged=function()return s.damaged==true end
 e.GetEntityBoneIndexByName=function()return s.noBone and -1 or 5 end
 e.GetWorldPositionOfEntityBone=function()return s.door end;e.GetEntityCoords=function(entity)return entity==30 and {x=0,y=0,z=0} or s.position end
 e.GetEntryPositionOfDoor=function(_,door)assert(door==0);return s.entry or s.door end
 e.GetEntityHeading=function(entity)return entity==1 and (s.heading or 0) or (s.vehicleHeading or 90) end
 e.TaskAchieveHeading=function(_,heading)if not s.stuckTurn then s.heading=heading end end
 e.GetOffsetFromEntityGivenWorldCoords=function(_,x,y,z)return {x=x,y=y,z=z}end
 e.TaskFollowNavMeshToCoord=function(_,x,y,z,speed,timeout,radius,flags,heading)s.approachHeading=heading;s.approach=true;if not s.blockApproach then s.position={x=x+(s.arrivalOffset or 0),y=y,z=z}end end
 e.ClearPedTasks=function()s.pathCleared=true end
 e.SetEntityHeading=function(_,heading)s.heading=heading end
 e.GetHeadingFromVector_2d=function(x,y)return math.deg(math.atan(-x,y))%360 end
 e.IsDisabledControlJustPressed=function(_,control)return s.escape and control==200 or false end
 e.Volia.Player.Actions={allows=function()return not s.knocked end}
 e.Volia.ContextMenus={activeTarget=function()return 30 end,canAct=function()return true end}
 e.Volia.UI={callback=function(name,fn)s.callbacks[name]=fn end,
  isScreenActive=function()return not s.offscreen end,
  isGameplayInputAvailable=function(token)return not s.offscreen and(s.input==0 or token==s.token)end,
  acquireGameplayInput=function(token)s.input=s.input+1;s.token=token;return function()s.input=s.input-1 end end,
  consumeGameplayControl=function()end,consumePausePress=function()s.escape=false;s.consumed=true end,
  blockGameplayControlsWithCamera=function()end,send=function(value)s.sent[#s.sent+1]=value end,
  requestServer=function(name,data,done)
   s.requests[#s.requests+1]={name=name,data=data}
   if name=='vehicle-lockpick-begin'then if s.deferBegin then s.beginReply=done else done({ok=true,sessionId='pick:1'})end
   elseif name=='vehicle-lockpick-finish'then s.resultReply=done else done({ok=true})end
  end}
 e.Volia.Animations={isAvailable=function()return not s.knocked end,acquire=function(_,_,onStop)
  return {release=function()s.releases=s.releases+1;onStop()end,
   load=function(_,_,_,valid)if s.delayAssets then e.Wait(100)end;return valid()end,
   play=function(_,dictionary,clip,phase,options)
    assert(options.flags==17,'Lockpick clips loop only on the upper body, without full-body root turns')
    assert(s.heading==e.Volia.Vehicle.Parts.facingHeading(1,30,0),'Face the lock from the actual arrival position before playback')
    s.animationOptions=options;if not s.noAnimation then return 1000 end
   end,blockAmbient=function()end,maintainAnimation=function()end}
 end}
 e.Volia.Minigames={start=function(kind,config,complete)assert(kind=='timed-action');s.config=config;s.complete=complete;return'game'end,
  cancel=function()s.cancelGame=true;s.complete('cancelled')end}
 e.Volia.Cooldowns={notifyBlocked=function()s.cooldown=true end}
 dofile('tests/lua/vehicle-state-fixture.lua')(r,'client')
 r.load('client/core/vehicle/parts.lua');r.load('client/features/vehicle/lockpicking.lua')
 function s.begin(id)s.callbacks['vehicle-lockpick-start']({networkId=id or 20},function(value)s.response=value;s.replies=(s.replies or 0)+1 end)end
 function s.count(name)local n=0;for _,v in ipairs(s.requests)do if v.name==name then n=n+1 end end;return n end
 return r,e,s
end
local r,e,s=fixture();assert(e.Volia.Vehicle.Lockpicking.options(30).available)
for _,field in ipairs({'bike','noBone','wall','damaged','knocked'})do s[field]=true;assert(not e.Volia.Vehicle.Lockpicking.options(30).available);s[field]=false end
s.position.x=6;assert(not e.Volia.Vehicle.Lockpicking.options(30).available);s.position.x=0
s.position.x=4.5;s.door.x=4.5;assert(not e.Volia.Vehicle.Lockpicking.options(30).available,'Menu uses the same vehicle distance as the server');s.position.x=0;s.door.x=0
s.locked=false;assert(not e.Volia.Vehicle.Lockpicking.options(30).available);s.locked=true
s.begin(99);assert(not s.response.ok and #s.requests==0,'NUI cannot choose a different target')
s.begin();r.advance(1);assert(s.config.durationMs==6000 and s.config.holdDuration==nil and s.config.control==nil and s.input==1,
 'Lockpicking uses the shared timed action without a button requirement')
s.complete('success');s.resultReply({ok=true,success=false})
assert(s.input==0 and s.releases==1 and not s.cancelGame and s.count('vehicle-lockpick-cancel')==0)
for _,message in ipairs(s.sent)do assert(message.type~='ui:notification','Failed rolls are narrated by core chat only')end
r,e,s=fixture();s.begin();r.advance(1);s.escape=true;r.advance(1)
assert(s.input==0 and s.cancelGame and s.releases==1 and s.consumed and s.count('vehicle-lockpick-cancel')==1)
r,e,s=fixture();s.deferBegin=true;s.begin();r.emit('volia:player:character:loading',0);s.beginReply({ok=true,sessionId='late'})
assert(s.count('vehicle-lockpick-cancel')==1 and not s.complete and s.replies==1,'Late begin cannot start a stale animation')
r,e,s=fixture();s.deferBegin=true;s.begin();r.advance(10000);s.beginReply({ok=true,sessionId='late'})
assert(s.replies==1 and s.count('vehicle-lockpick-cancel')==1,'Timed-out starts release late server reservations')
r,e,s=fixture();s.noAnimation=true;s.begin();r.advance(1)
assert(s.input==0 and s.releases==1 and not s.complete and s.count('vehicle-lockpick-cancel')==1)
r,e,s=fixture();s.begin();r.advance(1);s.knocked=true;r.advance(1)
assert(s.input==0 and s.cancelGame and s.count('vehicle-lockpick-cancel')==1,'Knock cancels the entire operation')
r,e,s=fixture();s.begin();r.advance(1);r.emit('volia:vehicle:lockpick:cancelled',1,'pick:1');assert(s.input==1)
r.emit('volia:vehicle:lockpick:cancelled',65535,'pick:1');assert(s.input==0 and s.releases==1)
r,e,s=fixture();s.begin();r.advance(1);r.emit('onClientResourceStop',0,'volia')
assert(s.input==0 and s.cancelGame and s.count('vehicle-lockpick-cancel')==1)
print('PASS: physical-door eligibility, shared minigame, no duplicate toast, cancellation and cleanup')

r,e,s=fixture();s.delayAssets=true;s.begin();r.advance(1);s.escape=true;r.advance(101)
assert(s.input==0 and s.releases==1 and s.count('vehicle-lockpick-cancel')==1 and not s.complete)
for _,message in ipairs(s.sent)do assert(message.type~='ui:notification','Asset-load cancellation is not an animation error')end

r,e,s=fixture();s.position={x=0.8,y=0,z=0};s.begin();r.advance(1);assert(s.approach and s.pathCleared and s.complete)
r,e,s=fixture();s.position={x=0.8,y=0,z=0};s.blockApproach=true;s.begin();r.advance(8001);assert(not s.complete and s.input==0 and s.pathCleared,'Blocked approach never starts the minigame or teleports')

r,e,s=fixture();s.heading=180;s.begin();r.advance(5);assert(s.complete and s.heading==0,'Arrival turns the ped separately instead of timing out on heading')
r,e,s=fixture();s.position={x=1.4,y=0,z=0};s.begin();r.advance(1);assert(s.complete,'Initial menu range does not prevent navigation to its entry anchor')

for _,case in ipairs({
 {entry={x=-1,y=0,z=0},door={x=0,y=0,z=0},vehicleHeading=0,expected=270},
 {entry={x=0,y=-1,z=0},door={x=0,y=0,z=0},vehicleHeading=90,expected=0},
 {entry={x=1,y=0,z=0},door={x=0,y=0,z=0},vehicleHeading=180,expected=90},
})do
 r,e,s=fixture();s.entry=case.entry;s.door=case.door;s.vehicleHeading=case.vehicleHeading
 s.begin();r.advance(5)
 assert(s.complete and s.heading==case.expected and s.approachHeading==case.expected,'Door-facing heading follows the rotated model anchor')
 s.escape=true;r.advance(1)
 assert(s.input==0 and s.releases==1 and s.cancelGame,'Upper-body playback still releases on cancellation')
end

r,e,s=fixture();s.entry={x=-1,y=0,z=0};s.door={x=0,y=0.8,z=0};s.arrivalOffset=0.4
s.begin();r.advance(5)
local expected=e.GetHeadingFromVector_2d(0.6,0.8)
assert(s.complete and math.abs(s.heading-expected)<0.001 and s.heading~=s.approachHeading,'Arrival tolerance cannot retain the heading calculated from a different point')
s.heading=(expected+90)%360;r.advance(1)
assert(math.abs(s.heading-expected)<0.001,'Animation drift is corrected while lockpicking')
r,e,s=fixture();s.heading=180;s.stuckTurn=true;s.begin();r.advance(1600)
assert(s.complete and s.input==1 and s.heading==0 and s.count('vehicle-lockpick-cancel')==0,'A stalled native turn settles facing in place before the minigame')
s.knocked=true;r.advance(1);assert(s.input==0 and s.count('vehicle-lockpick-cancel')==1,'Fallback facing never prevents knock cancellation')
