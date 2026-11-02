local I=Volia.Player.Injuries
local C=Volia.Player.Combat.groundKick
local pending,sequence={},0
local function valid(op)
 local a,b=op.actor,op.target
 if not I.current(a)or not I.current(b)or a.player==b.player or a.bucket~=b.bucket
  or I.isAttackBlocked(a.player)or GetEntityHealth(a.ped)<=100 or GetEntityHealth(b.ped)<=100
  or GetVehiclePedIsIn(a.ped,false)~=0 or GetVehiclePedIsIn(b.ped,false)~=0
  or GetSelectedPedWeapon(a.ped)%4294967296~=GetHashKey('WEAPON_UNARMED')%4294967296 then return false end
 local zones=Volia.World.Zones
 if not zones.policy(zones.get(a.player)).canAttack or zones.policy(zones.get(b.player)).ghost then return false end
 local record=I.record(b)
 if record.episode and record.episode.phase~='knocked'
  or record.protectedUntil and I.now()<record.protectedUntil then return false end
 local from,to=GetEntityCoords(a.ped),GetEntityCoords(b.ped)
 local dx,dy,dz=to.x-from.x,to.y-from.y,to.z-from.z
 if dx*dx+dy*dy+dz*dz>C.range^2 then return false end
 local heading=math.rad(GetEntityHeading(a.ped))
 return dx*(-math.sin(heading))+dy*math.cos(heading)>=C.facingDot*math.sqrt(dx*dx+dy*dy)
end
RegisterNetEvent('volia:combat:ground-kick:start',function(request,target)
 local player=tonumber(source)
 if type(request)~='string'or #request>64 or type(target)~='number'or target%1~=0 then return end
 local actor,victim=I.actor(player),I.actor(target)
 if not actor or not victim then return TriggerClientEvent('volia:combat:ground-kick:denied',player,request)end
 local op={actor=actor,target=victim,at=GetGameTimer()}
 if not valid(op)or not Volia.Cooldowns.try('combat:ground-kick',C.cooldownMs,player)then
  return TriggerClientEvent('volia:combat:ground-kick:denied',player,request)
 end
 sequence=sequence+1;op.id=('kick:%s:%s'):format(player,sequence);pending[player]=op
 SetTimeout(4000,function()if pending[player]==op then pending[player]=nil end end)
 TriggerClientEvent('volia:combat:ground-kick:ready',player,request,op.id,NetworkGetNetworkIdFromEntity(victim.ped))
end)
RegisterNetEvent('volia:combat:ground-kick:hit',function(id)
 local player=tonumber(source);local op=pending[player]
 if not op or type(id)~='string'or id~=op.id then return end
 pending[player]=nil
 local elapsed=Volia.Clock.elapsed(op.at)
 if elapsed<C.impactMs or elapsed>4000 or not valid(op)then return end
 TriggerClientEvent('volia:combat:ground-kick:receive',op.target.player,{id=op.id,characterId=op.target.characterId,
  ped=NetworkGetNetworkIdFromEntity(op.target.ped),attacker=NetworkGetNetworkIdFromEntity(op.actor.ped)})
end)
AddEventHandler('playerDropped',function()pending[tonumber(source)]=nil end)
