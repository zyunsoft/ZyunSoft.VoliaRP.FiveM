local Runtime=dofile('tests/lua/runtime.lua')
local function fixture()
 local r=Runtime.new();local e=r.env;local s={requests={},callbacks={},sent={},input=0,releases=0,position={x=0,y=0,z=0},door={x=0,y=0,z=0},locked=true}
 r.load('shared/player/vehicle.lua');r.load('shared/player/vehicle-hotwiring.lua')
 e.GetVehiclePedIsIn=function()return s.outside and 0 or 30 end
 e.GetPedInVehicleSeat=function()return s.passenger and 2 or 1 end
 e.GetIsVehicleEngineRunning=function()return s.running==true end
 e.Volia.Vehicle.Engine={isReady=function()return not s.busy end,applyGrant=function(_,grant,options,done)s.applied=grant;s.engineOptions=options;s.engineDone=done end}
 e.PlayerPedId=function()return 1 end;e.DoesEntityExist=function()return true end
 e.IsEntityAVehicle=function()return true end;e.IsThisModelACar=function()return not s.bike end
 e.GetEntityModel=function()return 100 end;e.NetworkGetNetworkIdFromEntity=function()return 20 end
 e.GetEntitySpeed=function()return s.speed or 0 end;e.GetVehicleDoorLockStatus=function()return s.locked and 2 or 1 end
 e.HasEntityClearLosToEntity=function()return not s.wall end
 e.GetIsDoorValid=function(_,door)return door==0 end;e.IsVehicleDoorDamaged=function()return s.damaged end
 e.GetEntityBoneIndexByName=function()return s.noBone and -1 or 5 end
 e.GetWorldPositionOfEntityBone=function()return s.door end;e.GetEntityCoords=function()return s.position end
 e.SetEntityHeading=function()end;e.GetHeadingFromVector_2d=function()return 0 end
 e.IsDisabledControlJustPressed=function(_,control)return s.escape and control==200 or false end
 e.Volia.Player.Actions={allows=function()return not s.knocked end}
 e.Volia.ContextMenus={activeTarget=function()return 30 end,canAct=function()return true end,close=function()s.closedMenu=true end}
 e.Volia.UI={callback=function(name,fn)s.callbacks[name]=fn end,
  isScreenActive=function()return not s.offscreen end,
  isGameplayInputAvailable=function(token)return not s.offscreen and(s.input==0 or token==s.token)end,
  acquireGameplayInput=function(token)s.input=s.input+1;s.token=token;return function()s.input=s.input-1 end end,
  consumeGameplayControl=function()end,consumePausePress=function()s.escape=false;s.consumed=true end,
  blockGameplayControlsWithCamera=function()end,send=function(value)s.sent[#s.sent+1]=value end,
  requestServer=function(name,data,done)
   s.requests[#s.requests+1]={name=name,data=data}
   if name=='vehicle-hotwire-begin'then if s.deferBegin then s.beginReply=done else done({ok=true,sessionId='pick:1'})end
   elseif name=='vehicle-hotwire-finish'then s.resultReply=done else done({ok=true})end
  end}
 e.Volia.Animations={isAvailable=function(_,options)assert(options.allowVehicle);return not s.knocked end,acquire=function(_,_,onStop)
  return {release=function()s.releases=s.releases+1;onStop()end,
   load=function(_,_,_,valid)if s.delayAssets then e.Wait(100)end;return valid()end,
   play=function(_,dict,name,_,options)assert(dict=='veh@std@ds@base'and name=='hotwire'and options.flags==49);if not s.noAnimation then return 1000 end end,stopAnimation=function()s.stoppedAnimation=true end,blockAmbient=function()end,maintainAnimation=function()end}
 end}
 e.Volia.Minigames={start=function(kind,config,complete)assert(kind=='timed-action');s.config=config;s.complete=complete;return'game'end,
  cancel=function()s.cancelGame=true;s.complete('cancelled')end}
 e.Volia.Cooldowns={notifyBlocked=function()s.cooldown=true end}
 r.load('client/features/vehicle/hotwiring.lua')
 function s.begin(id)s.callbacks['vehicle-hotwire-start']({networkId=id or 20},function(value)s.response=value;s.replies=(s.replies or 0)+1 end)end
 function s.count(name)local n=0;for _,v in ipairs(s.requests)do if v.name==name then n=n+1 end end;return n end
 return r,e,s
end

local r,e,s=fixture();assert(e.Volia.Vehicle.Hotwiring.available(30))
for _,field in ipairs({'bike','outside','passenger','knocked','running','busy'})do
 s[field]=true;assert(not e.Volia.Vehicle.Hotwiring.available(30));s[field]=false
end
s.begin(99);assert(not s.response.ok and #s.requests==0)
s.begin();r.advance(1)
assert(s.config.durationMs==4000 and s.config.holdDuration==nil and s.config.control==nil and s.input==1 and s.closedMenu)
s.complete('success');s.resultReply({ok=true,allowed=true,token='grant'})
assert(s.applied.token=='grant' and s.stoppedAnimation and s.engineOptions.inputOwner==s.token and s.engineOptions.isCurrent())
s.running=true;assert(s.engineOptions.isCurrent(),'The actual ignition must not invalidate a pending confirmation')
s.engineDone({ok=true});assert(s.input==0 and s.releases==1 and s.count('vehicle-hotwire-cancel')==0)
r,e,s=fixture();s.begin();r.advance(1);s.complete('success');s.resultReply({ok=true,allowed=false})
assert(s.input==0 and s.releases==1 and not s.applied)
for _,message in ipairs(s.sent)do assert(message.type~='ui:notification','Failed roll feedback belongs to core chat')end
r,e,s=fixture();s.begin();r.advance(1);s.escape=true;r.advance(1)
assert(s.input==0 and s.cancelGame and s.releases==1 and s.count('vehicle-hotwire-cancel')==1)
r,e,s=fixture();s.deferBegin=true;s.begin();r.emit('volia:player:character:loading',0);s.beginReply({ok=true,sessionId='late'})
assert(s.count('vehicle-hotwire-cancel')==1 and not s.complete and s.replies==1)
for _,field in ipairs({'passenger','outside','knocked','running'})do
 r,e,s=fixture();s.begin();r.advance(1);s[field]=true;r.advance(1)
 assert(s.input==0 and s.cancelGame and s.count('vehicle-hotwire-cancel')==1)
end
r,e,s=fixture();s.begin();r.advance(1);s.complete('success');s.resultReply({ok=true,allowed=true,token='grant'})
s.outside=true;r.advance(1);s.engineDone({ok=false,cancelled=true})
assert(s.input==0 and s.releases==1 and s.count('vehicle-hotwire-cancel')==1 and not s.engineOptions.isCurrent())
r,e,s=fixture();s.noAnimation=true;s.begin();r.advance(1)
assert(s.input==0 and s.releases==1 and not s.complete)
r,e,s=fixture();s.begin();r.advance(1);r.emit('onClientResourceStop',0,'volia')
assert(s.input==0 and s.releases==1 and s.count('vehicle-hotwire-cancel')==1)
print('PASS: hotwire menu eligibility, seated animation, shared control, engine grant integration and cancellation')
