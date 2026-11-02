local Runtime=dofile('tests/lua/runtime.lua')
local function fixture()
 local r=Runtime.new();local e=r.env
 r.load('shared/player/combat.lua');r.load('shared/core/cooldowns.lua');r.load('server/core/cooldowns.lua')
 local s={health=200,weapon=2725352035,distance=1,attack=true,ghost=false,blocked=false,records={{},{}}}
 local actors={{player=1,ped=101,characterId='one',bucket=0},{player=2,ped=102,characterId='two',bucket=0}}
 e.Volia.Player.Injuries={actor=function(player)return actors[player]end,current=function(actor)return actors[actor.player]==actor end,
  isAttackBlocked=function()return s.blocked end,record=function(actor)return s.records[actor.player]end,now=function()return r.now end}
 e.Volia.World={Zones={get=function(player)return player end,policy=function(player)return {canAttack=s.attack,ghost=player==2 and s.ghost}end}}
 e.GetEntityHealth=function()return s.health end
 e.GetVehiclePedIsIn=function()return s.vehicle or 0 end
 e.GetSelectedPedWeapon=function()return s.weapon end
 e.GetHashKey=function()return -1569615261 end
 e.GetEntityCoords=function(ped)return {x=0,y=ped==101 and 0 or s.distance,z=0}end
 e.GetEntityHeading=function()return 0 end
 e.NetworkGetNetworkIdFromEntity=function(ped)return ped+1000 end
 r.load('server/features/player/ground-kick.lua')
 function s.start()
  r.emit('volia:combat:ground-kick:start',1,'request',2)
  local message=r.sent[#r.sent]
  return message and message.event=='volia:combat:ground-kick:ready'and message.args[2]
 end
 s.actors=actors
 return r,e,s
end
do
 local r,e,s=fixture();local id=s.start();assert(id,'Signed and unsigned unarmed hashes refer to the same weapon')
 r.advance(600);r.emit('volia:combat:ground-kick:hit',1,id)
 local hit=r.sent[#r.sent]
 assert(hit.event=='volia:combat:ground-kick:receive'and hit.player==2 and hit.args[1].characterId=='two'
  and hit.args[1].ped==1102 and hit.args[1].attacker==1101,'Only the captured victim receives a bound hit')
 local count=#r.sent;r.emit('volia:combat:ground-kick:hit',1,id)
 assert(#r.sent==count,'The same kick cannot deal damage twice')
 assert(not s.start(),'The cooldown rejects repeated attack starts')
end
for _,reason in ipairs({'range','zone','protected','weapon','vehicle','knocked','recovering','facing','bucket'})do
 local r,e,s=fixture()
 if reason=='range'then s.distance=5 elseif reason=='zone'then s.attack=false elseif reason=='protected'then s.ghost=true
 elseif reason=='weapon'then s.weapon=100 elseif reason=='vehicle'then s.vehicle=10 elseif reason=='knocked'then s.blocked=true
 elseif reason=='recovering'then s.records[2].episode={phase='recovering'} elseif reason=='facing'then s.distance=-1
 else s.actors[2].bucket=1 end
 assert(not s.start(),'Start validates '..reason)
end
for _,reason in ipairs({'early','late','moved','changed-character','changed-ped','protected','armed'})do
 local r,e,s=fixture();local id=s.start();assert(id)
 r.advance(reason=='early'and 100 or reason=='late'and 4100 or 600)
 if reason=='moved'then s.distance=4 elseif reason=='changed-character'then s.actors[2]={player=2,ped=102,characterId='replacement',bucket=0}
 elseif reason=='changed-ped'then s.actors[1]={player=1,ped=103,characterId='one',bucket=0}
 elseif reason=='protected'then s.ghost=true elseif reason=='armed'then s.weapon=100 end
 local count=#r.sent;r.emit('volia:combat:ground-kick:hit',1,id)
 assert(#r.sent==count,'Impact rejects '..reason)
end
do
 local r,e,s=fixture();local id=s.start();r.advance(600)
 r.emit('volia:combat:ground-kick:hit',2,id)
 assert(r.sent[#r.sent].event=='volia:combat:ground-kick:ready','Another player cannot claim the attack token')
 r.emit('volia:combat:ground-kick:hit',1,id)
 assert(r.sent[#r.sent].event=='volia:combat:ground-kick:receive')
end
print('PASS: kick authority, native IDs, unarmed hashes, range/facing/zones, cooldown, one-time impact, timing and character ownership')

do
 local r,e,s=fixture();s.distance=2.1
 local id=s.start();assert(id,'The server accepts the same comfortable attack distance as the client')
 r.advance(600);r.emit('volia:combat:ground-kick:hit',1,id)
 assert(r.sent[#r.sent].event=='volia:combat:ground-kick:receive')
end
