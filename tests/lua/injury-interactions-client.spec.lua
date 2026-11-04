local Runtime=dofile('tests/lua/runtime.lua')
local function fixture()
 local r=Runtime.new();local e=r.env;local s={requests={},callbacks={},sent={},releases=0,plays={},input=0,alive=true,inRange=true,screen=true}
 r.load('shared/player/damage-sources.lua');r.load('shared/player/injuries.lua');local I=e.Volia.Player.Injuries
 I.getLocal=function()return{active=s.knocked==true}end;I.groundContext=function()return not s.water end
 e.GlobalState={['volia:injury:2']={episodeId='episode',phase='knocked'}}
 e.PlayerPedId=function()return 1 end;e.GetPlayerFromServerId=function(id)return id end;e.GetPlayerPed=function(id)return id end
 e.GetEntityCoords=function()return{x=0,y=0,z=0}end;e.SetEntityHeading=function()end;e.GetHeadingFromVector_2d=function()return 0 end
 e.DoesAnimDictExist=function()return true end;e.HasEntityClearLosToEntity=function(_,_,flags)assert(flags==19);return not s.obstructed end
 e.IsControlJustPressed=function(_,key)return s.escape and key==200 end;e.IsDisabledControlJustPressed=function()return false end
 e.Volia.UI={callback=function(name,callback)s.callbacks[name]=callback end,
  send=function(value)s.sent[#s.sent+1]=value end,consumePausePress=function()s.consumed=(s.consumed or 0)+1;s.escape=false end,
  blockGameplayControlsWithCamera=function()end,
  isGameplayInputAvailable=function(owner)return s.screen and(s.input==0 or owner==s.owner)end,
  acquireGameplayInput=function(owner)s.input=s.input+1;s.owner=owner;local released=false;return function()if not released then released=true;s.input=s.input-1 end end end,
  requestServer=function(name,data,done)
   s.requests[#s.requests+1]={name=name,data=data}
   if name=='injury-interaction-start'then if s.deferStart then s.started=done else done({ok=true,id='care'})end
   elseif name=='injury-interaction-result'then s.result=done
   else done({ok=true})end
  end}
 e.Volia.ContextMenus={canAct=function()return true end,isTargetInRange=function()return s.inRange end}
 e.Volia.Animations={isAvailable=function()return s.alive end,acquire=function()
  return {release=function()s.releases=s.releases+1 end,load=function()if s.delayAssets then e.Wait(100)end;return true end,
   play=function(_,dict,name)if s.missingAnimation then return nil end;s.plays[#s.plays+1]=name;return 650 end,blockAmbient=function()end,maintainAnimation=function()end}
 end}
 e.Volia.Minigames={start=function(_,config,complete)s.config=config;s.complete=complete;return'game'end,
  cancel=function()s.cancelledGame=(s.cancelledGame or 0)+1;if s.complete then s.complete('cancelled')end end}
 r.load('client/core/targeting/registry.lua');r.load('shared/core/cooldowns.lua')
 r.load('client/features/injuries/interactions.lua')
 function s.begin(action)r.call(s.callbacks['injury-interaction-start'],{target=2,episodeId='episode',action=action or'firstAid'},function(value)s.response=value end)end
 function s.count(name)local n=0;for _,request in ipairs(s.requests)do if request.name==name then n=n+1 end end;return n end
 function s.escapeNow()s.escape=true;r.advance(2)end
 return r,e,s
end
local r,e,s=fixture();s.begin();r.advance(2)
assert(s.config.minimumDurationMs==3000 and s.config.holdDuration==3 and s.config.holdThreshold==70 and s.input==1)
s.escapeNow();assert(s.input==0 and s.releases==1 and s.cancelledGame==1 and s.count('injury-interaction-cancel')==1 and s.consumed==1)
assert(s.count('injury-interaction-result')==0,'Escape must not publish a completed medical result')
r,e,s=fixture();s.deferStart=true;s.begin();s.escapeNow();s.started({ok=true,id='care'})
assert(s.count('injury-interaction-cancel')==1 and not s.complete,'Late session creation must be cancelled, never start a game')
r,e,s=fixture();s.delayAssets=true;s.begin();r.advance(2);s.escapeNow();r.advance(110)
assert(not s.complete and s.input==0 and s.releases==1,'Escape during animation streaming releases the entire operation')
r,e,s=fixture();s.begin();r.advance(2);s.complete('success');s.escapeNow();s.result({ok=true,status='committed'})
assert(s.input==0 and s.count('injury-interaction-cancel')==1 and s.releases==1,'Local cleanup remains idempotent when result follows cancellation')
r,e,s=fixture();s.begin();r.advance(2);s.inRange=false;r.advance(2)
assert(s.input==0 and s.count('injury-interaction-cancel')==1,'Moving target cancels and releases input')
r,e,s=fixture();s.begin();r.advance(2);s.alive=false;r.advance(2)
assert(s.input==0 and s.count('injury-interaction-cancel')==1,'Executor death cancels')
r,e,s=fixture();s.begin('finish');assert(s.response and not s.response.ok and #s.requests==0,'Removed finishing action cannot be started')
r,e,s=fixture();s.begin();r.advance(2);r.emit('onClientResourceStop',0,'volia')
assert(s.input==0 and s.releases==1 and s.count('injury-interaction-cancel')==1)
r,e,s=fixture();s.missingAnimation=true;s.begin();r.advance(2)
assert(not s.complete and s.input==0 and s.releases==1 and s.count('injury-interaction-cancel')==1,
 'An unavailable animation cancels the server session and releases input without starting a minigame')
assert(#r.logs==0 and s.sent[#s.sent].type=='ui:notification','Missing clips use normal feedback instead of a script exception')
print('PASS: executor Escape before/after start, asset loading and result race; target movement, death, removed finishing action and resource cleanup')


r,e,s=fixture()
local response
local original=e.Volia.UI.requestServer
e.Volia.UI.requestServer=function(name,data,done)
 if name=='injury-target'then done({ok=false,error='Target moved'})else original(name,data,done)end
end
e.Volia.Player.Injuries.prepareTarget(2,function(value)response=value or'failed'end)
assert(response=='failed'and s.sent[#s.sent].type=='ui:notification','Target preparation always finishes and uses centralized feedback on a failed request')
print('PASS: failed target preparation completes its caller and reports the error once')

do
 local r,e,s=fixture();s.obstructed=true
 s.callbacks['injury-interaction-start']({target=2,episodeId='episode',action='firstAid'},function()end)
 r.advance(100)
 assert(#s.plays==0,'A vehicle between helper and patient blocks physical care')
end
