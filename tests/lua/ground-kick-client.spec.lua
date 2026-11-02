local Runtime=dofile('tests/lua/runtime.lua')
local function fixture()
 local r=Runtime.new();local e=r.env;r.load('shared/player/combat.lua')
 local s={ground=true,stance='standing',gameplay=true,attack=true,los=true,y=1,weapon=2725352035,plays=0,damage=0,position=1}
 e.PlayerPedId=function()return 1 end
 e.DoesEntityExist=function(ped)return ped==1 or ped==2 end
 e.IsEntityDead=function()return false end;e.IsPedInAnyVehicle=function()return false end
 e.IsEntityInWater=function()return false end;e.IsEntityInAir=function()return false end
 e.IsPedRagdoll=function(ped)return s.ragdoll and ped==2 end
 e.IsPedProne=function()return false end
 e.IsEntityPlayingAnim=function(ped,dict)return ped==2 and s.ground and dict=='move_crawl'end
 e.GetEntityCoords=function(ped)return {x=ped==1 and 0 or s.x or 0,y=ped==1 and 0 or s.y,z=0}end
 e.GetEntityForwardVector=function()return {x=0,y=1,z=0}end
 e.HasEntityClearLosToEntity=function(_,_,flags)assert(flags==19,'Vehicles must obstruct a ground attack');return s.los end
 e.GetSelectedPedWeapon=function()return s.weapon end;e.GetHashKey=function()return -1569615261 end
 e.NetworkGetNetworkIdFromEntity=function(ped)return ped+100 end
 e.NetworkGetEntityFromNetworkId=function(net)return net-100 end
 e.GetActivePlayers=function()return {0,1}end;e.GetPlayerPed=function(player)return player+1 end
 e.GetPlayerServerId=function(player)return player+10 end
 e.SetEntityHeading=function()end;e.GetHeadingFromVector_2d=function()return 0 end
 e.DisableControlAction=function()s.disabled=(s.disabled or 0)+1 end
 e.IsControlJustPressed=function()return false end
 e.IsDisabledControlJustPressed=function(_,control)
  if control==24 and s.press then s.press=false;return true end;return false
 end
 e.Volia.Player.Stance={get=function()return s.stance end}
 e.Volia.Player.Actions={allows=function()return s.attack end}
 e.Volia.World={Zones={canLocalAttack=function()return s.attack end}}
 e.Volia.Player.Injuries={getLocal=function()return {characterId='victim'}end,
  applyGroundKick=function(damage,attacker)assert(damage==10 and attacker==2);s.damage=s.damage+1 end}
 e.Volia.UI={isScreenActive=function()return s.gameplay end,isGameplayInputAvailable=function(token)return s.gameplay and(not s.owner or s.owner==token)end,
  acquireGameplayInput=function(token)s.owner=token;return function()s.owner=nil end end,
  blockGameplayControlsWithCamera=function()s.blocked=(s.blocked or 0)+1 end}
 e.Volia.Animations={isAvailable=function()return true end,acquire=function(_,_,cancel)
  s.cancel=cancel
  return {load=function()return not s.failLoad end,play=function()s.plays=s.plays+1;return not s.failPlay end,
   isAnimationPlaying=function()return s.animation~=false end,
   release=function()s.releases=(s.releases or 0)+1 end}
 end}
 r.load('client/core/targeting/registry.lua');r.load('shared/core/cooldowns.lua')
 r.load('client/features/player/ground-kick.lua');r.advance(1)
 function s.start()
  s.press=true;r.advance(60)
  local message=r.sent[#r.sent]
  if not message then return end
  assert(message.event=='volia:combat:ground-kick:start'and message.args[2]==11)
  return message.args[1]
 end
 function s.ready(request,origin)r.emit('volia:combat:ground-kick:ready',origin or 65535,request,'kick:1',102);r.advance(1)end
 return r,e,s
end
do
 local r,e,s=fixture();local request=s.start();assert(request)
 s.ready(request,1);assert(s.plays==0,'Non-server animation grants are rejected')
 s.ready(request);assert(s.plays==1 and s.owner,'The ground attack owns animation and input')
 s.ready(request);assert(s.plays==1,'Duplicate grants do not start competing animations')
 r.advance(590);assert(r.sent[#r.sent].event=='volia:combat:ground-kick:start','Damage is not sent before contact time')
 r.advance(12);assert(r.sent[#r.sent].event=='volia:combat:ground-kick:hit','Impact occurs after the windup')
 r.advance(900);assert(not s.owner and s.releases==1,'The completed kick releases animation and input')
end
for _,reason in ipairs({'standing','behind','wall','zone','weapon','focus'})do
 local r,e,s=fixture()
 if reason=='standing'then s.ground=false elseif reason=='behind'then s.y=-1 elseif reason=='wall'then s.los=false
 elseif reason=='zone'then s.attack=false elseif reason=='weapon'then s.weapon=100 else s.gameplay=false end
 assert(not s.start(),'Ordinary attacks are not replaced for '..reason)
end
for _,reason in ipairs({'moved','stood','focus','loading','animation','task'})do
 local r,e,s=fixture();local request=s.start();s.ready(request)
 if reason=='moved'then s.y=5 elseif reason=='stood'then s.ground=false elseif reason=='focus'then s.gameplay=false
 elseif reason=='loading'then r.emit('volia:player:character:loading',0)elseif reason=='task'then s.animation=false else s.cancel()end
 r.advance(800)
 assert(r.sent[#r.sent].event~='volia:combat:ground-kick:hit'and not s.owner,'Interruptions cannot land a late blow: '..reason)
end
do
 local r,e,s=fixture();local request=s.start()
 r.emit('volia:combat:ground-kick:denied',65535,request)
 s.ready(request);assert(s.plays==0 and not s.owner,'A server denial immediately cancels the pending action')
end
do
 local r,e,s=fixture();s.stance='prone'
 local hit={id='hit:1',characterId='victim',ped=101,attacker=102}
 r.emit('volia:combat:ground-kick:receive',1,hit);assert(s.damage==0)
 r.emit('volia:combat:ground-kick:receive',65535,hit);assert(s.damage==1)
 r.emit('volia:combat:ground-kick:receive',65535,hit);assert(s.damage==1,'A repeated delivery cannot apply damage twice')
 hit.id='hit:2';hit.characterId='old';r.emit('volia:combat:ground-kick:receive',65535,hit);assert(s.damage==1)
 hit.characterId='victim';hit.ped=104;r.emit('volia:combat:ground-kick:receive',65535,hit);assert(s.damage==1)
 hit.ped=101;s.stance='standing';r.emit('volia:combat:ground-kick:receive',65535,hit);assert(s.damage==1,'Standing before impact avoids the ground attack')
end
print('PASS: ordinary attack input, grounded target selection, animation windup, authenticated grants, cancellation, victim posture and one-time damage')

do
 local r,e,s=fixture();s.x=1.95;s.y=0.6
 assert(s.start(),'A nearby prone target slightly to the side is selectable without standing on top of them')
end
do
 local r,e,s=fixture();s.y=2.21
 assert(not s.start(),'The comfort margin does not permit distant ground attacks')
end

do
 local r,e,s=fixture();local request=s.start();s.animation=false;s.ready(request);r.advance(800)
 assert(r.sent[#r.sent].event~='volia:combat:ground-kick:hit'and not s.owner,'A task that never starts cannot deal damage')
end
