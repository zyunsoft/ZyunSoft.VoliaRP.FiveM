local Runtime=dofile('tests/lua/runtime.lua')
local function fixture()
 local r=Runtime.new();local e=r.env;local s={requests={},notifications={},screen=true,menu=true,inputCount=0}
 r.load('shared/player/actions.lua');r.load('shared/player/vehicle.lua');r.load('shared/vehicle/state.lua')
 local mt={};mt.__sub=function(a,b)return setmetatable({x=a.x-b.x},mt)end;mt.__len=function(a)return math.abs(a.x)end
 e.PlayerPedId=function()return 1 end;e.GetEntityModel=function()return 100 end
 e.NetworkGetEntityFromNetworkId=function(id)assert(math.type(id)=='integer');return id==44 and 10 or 11 end
 e.NetworkGetNetworkIdFromEntity=function()return 44 end
 e.DoesEntityExist=function()return 1 end;e.IsEntityDead=function()return s.dead or false end
 e.IsPedInAnyVehicle=function()return false end;e.GetEntitySpeed=function()return 0 end
 e.GetEntityCoords=function(entity)return setmetatable({x=entity==1 and 0 or 1,y=0,z=0},mt)end
 e.Volia.ContextMenus={canAct=function()return s.menu end,activeTarget=function()return s.menu and 10 or nil end,close=function()s.menu=false;s.closed=true end}
 e.Volia.Cooldowns={tryAction=function()return true end}
 e.Volia.UI.isScreenActive=function()return s.screen end
 e.Volia.UI.isGameplayInputAvailable=function(owner,action)return not s.menu and (not s.inputOwner or s.inputOwner==owner) and e.Volia.Player.Actions.allows(action or 'gameplay') end
 e.Volia.UI.acquireGameplayInput=function(owner,action)
  if not e.Volia.UI.isGameplayInputAvailable(owner,action)then return end
  s.inputOwner=owner;s.inputCount=s.inputCount+1;local released=false
  return function()if not released then released=true;s.inputCount=s.inputCount-1;if s.inputCount==0 then s.inputOwner=nil end end end
 end
 e.Volia.UI.blockGameplayControlsWithCamera=function()end;e.Volia.UI.consumePausePress=function()end
 e.IsDisabledControlJustPressed=function()return false end
 dofile('tests/lua/repair-animation-fixture.lua')(r,s)
 e.Volia.UI.send=function(message)s.notifications[#s.notifications+1]=message end
 e.Volia.UI.requestServer=function(name,data,done)
  s.requests[#s.requests+1]={name=name,data=data}
  if name=='vehicle-repair-begin'then s.beginReply=done
  elseif name=='vehicle-repair-finish'then s.finishReply=done
  else done({ok=true})end
 end
 e.Volia.Minigames={start=function(kind,config,done)
  assert(kind=='timed-action' and config.durationMs==4000 and config.inputAction=='vehicle:repair');assert(e.Volia.UI.isGameplayInputAvailable(config.inputOwner,config.inputAction));s.complete=done;return 'game'
 end,cancel=function()s.cancelled=true;if s.complete then s.complete('cancelled')end end}
 r.load('client/features/vehicle/repair.lua')
 function s.begin(id)r.callbacks['vehicle-repair-start']({networkId=id or 44},function(v)s.result=v end)end
 function s.count(name)local n=0;for _,request in ipairs(s.requests)do if request.name==name then n=n+1 end end;return n end
 return r,e,s
end
local r,e,s=fixture();s.begin(45);assert(not s.result.ok and #s.requests==0,'NUI cannot substitute a different vehicle')
s.begin();r.emit('volia:player:character:loading',0);s.beginReply({ok=true,sessionId='late'})
assert(s.count('vehicle-repair-cancel')==1 and not s.complete,'Loading cancels a late reservation')
r,e,s=fixture();s.begin(44.0);s.beginReply({ok=true,sessionId='repair'});r.advance(1)
assert(s.closed and s.complete and s.playing and s.facing==90 and s.inputCount==1 and not e.Volia.Player.Actions.allows('groups:ping'),'Repair holds actor policy and runs a vehicle-facing owned animation')
s.complete('success');assert(not s.playing and s.inputCount==0 and s.animationReleased==1,'Progress completion releases the animation and native input immediately');assert(s.count('vehicle-repair-finish')==1 and not e.Volia.Player.Actions.allows('groups:ping'),'Await server before allowing a competing action')
r.emit('volia:vehicle:repair:ended',1,'repair');assert(not s.cancelled,'Ignore untrusted event')
r.emit('volia:vehicle:repair:ended',65535,'repair');assert(e.Volia.Player.Actions.allows('groups:ping'))
r,e,s=fixture();s.begin();s.beginReply({ok=true,sessionId='repair'});r.advance(1)
s.screen=false;r.emit('volia:ui:screen:applied',0)
assert(s.cancelled and s.count('vehicle-repair-cancel')==1,'Leaving gameplay cancels immediately')
r,e,s=fixture();s.begin();s.beginReply({ok=true,sessionId='repair'});r.advance(1)
s.dead=1;r.advance(100);assert(s.cancelled and s.count('vehicle-repair-cancel')==1,'Death cancels progress')
print('PASS: repair target binding, stale reservation cleanup, actor exclusion, trusted completion and screen/death cancellation')

r,e,s=fixture();s.begin();r.advance(10001)
assert(s.result and not s.result.ok,'A delayed begin request is bounded and does not keep the menu busy forever')
s.beginReply({ok=true,sessionId='late'})
assert(s.count('vehicle-repair-cancel')==1 and not s.complete,'Late reservations are cancelled after timeout')
r,e,s=fixture();s.begin();s.menu=false;s.beginReply({ok=true,sessionId='late-menu'})
assert(s.result.cancelled and not s.complete and s.count('vehicle-repair-cancel')==1,'Closing the menu while waiting cannot start a late repair')
r,e,s=fixture();s.begin();s.beginReply({ok=true,cooldown=true});r.advance(1)
assert(s.result.cooldown and not s.complete,'Cooldown success replies cannot create a repair without a session')
print('PASS: native menu handoff, slow-server timeout, late menu cancellation and cooldown handling')

r,e,s=fixture();s.begin();s.beginReply({ok=true,sessionId='repair'});r.advance(1)
s.complete('success');r.emit('volia:vehicle:repair:ended',65535,'repair')
s.finishReply({ok=false,error='Repair was rejected'})
assert(#s.notifications==1 and s.notifications[1].payload.message=='Repair was rejected','Authoritative ended event cannot swallow finish failure feedback')
assert(e.Volia.Player.Actions.allows('groups:ping'))
r,e,s=fixture();s.begin();s.beginReply({ok=true,sessionId='repair'});r.advance(1)
s.complete('success');r.emit('volia:player:character:loading',0);s.finishReply({ok=false,error='stale'})
assert(#s.notifications==0,'Old character completion must not show new feedback')
r,e,s=fixture();e.Volia.Minigames.start=function()error('Progress failed')end
s.begin();s.beginReply({ok=true,sessionId='repair'});r.advance(1)
assert(s.count('vehicle-repair-cancel')==1 and #s.notifications==1 and e.Volia.Player.Actions.allows('groups:ping'),'A progress exception releases the reservation and actor')
r,e,s=fixture();s.begin();s.beginReply({ok=true,sessionId='repair'});r.advance(1)
s.complete('success');r.advance(10001)
assert(s.count('vehicle-repair-cancel')==1 and #s.notifications==1 and e.Volia.Player.Actions.allows('groups:ping'),'An unanswered finish cannot hold the actor forever')
print('PASS: repair-specific input authorization, finish feedback ordering, generation fencing, exceptions and bounded finish wait')

r,e,s=fixture();s.loadingAnimation=true;s.begin();s.beginReply({ok=true,sessionId='repair-loading'});r.advance(1)
assert(s.animationRequested and not s.complete and s.inputCount==1)
r.emit('volia:player:character:loading',0);s.loadingAnimation=false;r.advance(100)
assert(not s.playing and not s.complete and s.inputCount==0 and s.animationReleased==1 and s.count('vehicle-repair-cancel')==1,'Loading cancellation releases the shared animation asset/input and fences late playback')
r,e,s=fixture();s.begin();s.beginReply({ok=true,sessionId='repair-knock'});r.advance(1)
s.ragdoll=true;r.advance(100)
assert(not s.playing and s.inputCount==0 and s.count('vehicle-repair-cancel')==1,'Physical interruption stops repair and animation together')
r,e,s=fixture();s.animationError=true;s.begin();s.beginReply({ok=true,sessionId='repair-error'});r.advance(1)
assert(s.count('vehicle-repair-cancel')==1 and s.inputCount==0 and s.animationReleased==1 and #s.notifications==1,'Native playback errors cannot leak the owned scope or input')
r,e,s=fixture();s.begin();s.beginReply({ok=true,sessionId='repair-ended'});r.advance(1)
r.emit('volia:vehicle:repair:ended',65535,'repair-ended')
assert(not s.playing and s.inputCount==0 and s.animationReleased==1,'Authoritative end releases progress, animation and input')
print('PASS: shared repair animation, facing, immediate cleanup, asset loading cancellation, physical interruption and native failure')
