local Runtime=dofile('tests/lua/runtime.lua');local r=Runtime.new();local e=r.env
local s={health=200,ped=1,protections=0,forced=0,sets=0,publishes=0,requests={},snapshot={active=false,characterId='char',version=0}}
r.load('shared/player/actions.lua');r.load('shared/player/damage-sources.lua');r.load('shared/player/injuries.lua');local I=e.Volia.Player.Injuries
local yes=function()return true end;local no=function()return false end
e.PlayerPedId=function()return s.ped end;e.PlayerId=function()return 0 end
e.GetEntityHealth=function()return s.health end;e.GetEntityMaxHealth=function()return 200 end
e.SetEntityHealth=function(_,value)s.health=value;s.sets=s.sets+1 end
e.IsEntityDead=function()return s.health<=0 end;e.DoesEntityExist=yes
e.IsPedInAnyVehicle=no;e.IsEntityInWater=no;e.IsEntityInAir=no;e.IsPedRagdoll=no;e.IsPedFalling=no
e.SetPlayerHealthRechargeMultiplier=function(_,value)assert(value==0);s.regen=(s.regen or 0)+1 end
e.SetPedDiesWhenInjured=function()end;e.DisableControlAction=function()end;e.DisablePlayerFiring=function()s.blocked=true end
e.IsDisabledControlJustPressed=no
e.IsDisabledControlPressed=function(_,key)return key==51 and s.contextHeld==true or key==22 and s.resistPressed==true end;e.IsControlPressed=no
e.GetHashKey=function(name)return name=='WEAPON_FALL'and 1003 or 0 end
e.GetPedArmour=function()return 0 end
e.Volia.Player.Protection={acquire=function()
 s.protections=s.protections+1;local released=false
 return function()if not released then released=true;s.protections=s.protections-1 end end
end,isActive=function()return s.foreignProtected==true end}
e.Volia.Player.Stance={force=function()s.forced=s.forced+1;local released=false;return function()if not released then released=true;s.forced=s.forced-1 end end end}
e.Volia.Logger={warn=function(message)s.warning=message end}
e.Volia.Minigames={cancel=function()end};e.Volia.Animations={stopAll=function()end}
e.Volia.UI={serverCallback=function()end,blockGameplayControlsWithCamera=function()s.fullBlock=(s.fullBlock or 0)+1 end,consumeGameplayControl=function(key)assert(key==51);s.consumed=true;s.contextHeld=false end,callback=function()end,controlKey=function()return'E'end,isScreenActive=yes,
 isGameplayInputAvailable=function(_,action)return not s.focus and e.Volia.Player.Actions.allows(action or'gameplay')end,
 send=function(value)if value.type=='ui:injury'then s.publishes=s.publishes+1 end end,
 requestServer=function(name,data,done)
  s.requests[#s.requests+1]={name=name,data=data}
  if name=='injury-state'and s.deferState then s.delayedState=done elseif name=='injury-report'and s.pendingReport then done({ok=true,pendingInjury=true})elseif name=='injury-recovery-ack'then s.ack=done elseif name=='injury-surrender'then done({ok=true})else done({ok=true,state=s.snapshot})end
 end}
r.load('client/features/injuries/state.lua');r.emit('volia:ui:ready',0);r.advance(1)
assert(s.regen==1)
s.snapshot={active=true,characterId='char',version=1,episodeId='ep',phase='knocked',remainingMs=120000}
r.emit('volia:injuries:state',65535,s.snapshot)
assert(s.health==200 and s.forced==1 and s.protections==0)
assert(not e.Volia.Player.Actions.allows('combat')and e.Volia.Player.Actions.allows('overlay:chat-composer'))
assert(e.Volia.Player.Actions.allows('operation:ui-ready')and e.Volia.Player.Actions.allows('operation:ui-interaction-state'),'UI reinitialization and focus cleanup stay available while knocked')
assert(e.Volia.Player.Actions.allows('crawl')and e.Volia.Player.Actions.allows('overlay:game-menu'))
local count=s.publishes;r.advance(250)
assert(s.publishes-count<=3 and s.blocked,'HUD updates are bounded while control checks remain per frame')
s.snapshot={active=true,characterId='char',version=2,episodeId='ep',phase='recovering',recovery={id='ep:recover',version=2,healthPercent=10}}
r.emit('volia:injuries:state',65535,s.snapshot)
assert(s.health==110 and s.forced==0)
local sets=s.sets;r.emit('volia:injuries:state',65535,s.snapshot)
assert(s.sets==sets,'A recovery waiting for its server acknowledgement must not restart')
s.snapshot={active=false,characterId='char',version=3,healthPercent=10}
r.emit('volia:injuries:state',65535,s.snapshot);s.ack({ok=true})
assert(s.protections==1 and not e.Volia.Player.Actions.allows('combat'),'Transition protection also forbids attacking')
r.emit('volia:injuries:state',65535,{active=true,characterId='char',version=1,phase='knocked',episodeId='old'})
assert(not I.getLocal().active,'Stale authoritative state must not reopen an old episode')
r.advance(2100);assert(s.protections==0 and e.Volia.Player.Actions.allows('combat'))
s.ped=2;r.advance(2);assert(s.regen==2,'New peds also have regeneration disabled')
s.snapshot={active=true,characterId='char',version=4,phase='knocked',episodeId='new',remainingMs=120000}
r.emit('volia:injuries:state',65535,s.snapshot);r.emit('onClientResourceStop',0,'volia')
assert(s.protections==0 and s.forced==0)
print('PASS: technical health, forced crawl, allowlist, bounded HUD, acknowledged recovery, transition protection, stale state and ped lifecycle')

s.snapshot={active=true,characterId='char',version=5,episodeId='hold',phase='knocked',remainingMs=0,maximumRemainingMs=480000}
r.emit('volia:injuries:state',65535,s.snapshot)
s.contextHeld=true;r.advance(1605)
local started,completed=false,false
for _,request in ipairs(s.requests)do
 if request.name=='injury-surrender'and request.data.episodeId=='hold'then
  if request.data.held==true then started=true elseif request.data.held==nil then completed=true end
 end
end
assert(started and completed and s.consumed,'The native Context Action hold starts and completes surrender after 1.5 seconds')
print('PASS: native Context Action hold remains available after the voluntary surrender deadline')

-- A successful pending acknowledgement must retain emergency protection until the authoritative episode arrives.
s.snapshot={active=false,characterId='char',version=6}
r.emit('volia:injuries:state',65535,s.snapshot)
r.advance(2100)
s.pendingReport=true;s.health=80;r.advance(2)
assert(s.health==200 and s.protections==1,'A queued injury acknowledgement retains emergency protection')
assert(not e.Volia.Player.Actions.allows('combat'),'Pending injury still blocks combat')
s.snapshot={active=true,characterId='char',version=7,episodeId='confirmed',phase='knocked',remainingMs=120000}
r.emit('volia:injuries:state',65535,s.snapshot)
assert(s.protections==0 and s.forced==1,'Confirmed episode releases emergency protection and owns the crawl')
print('PASS: pending damage acknowledgement preserves the emergency state until server confirmation')


s.pendingReport=false
local spawns=0
e.Volia.Player.Spawn={recover=function(_,_,current,done)
 spawns=spawns+1;assert(current());s.health=110;done(true)
end}
s.snapshot={active=true,characterId='char',version=8,episodeId='restart-recovery',phase='recovering',recovery={id='resume',version=8,position={x=1,y=2,z=3},healthPercent=10}}
r.emit('volia:injuries:state',65535,s.snapshot)
assert(spawns==1 and s.ack)
s.ack({ok=false,retryable=true,code='recovery_replication_pending',observedHealth=200,observedMaximum=200,expectedHealth=110,error='wait'})
r.advance(5100);r.emit('volia:injuries:state',65535,s.snapshot)
assert(spawns==1,'Retrying health confirmation must not respawn or teleport an already placed character')
s.ack({ok=true,state={active=false,characterId='char',version=9,healthPercent=10}})
assert(not I.getLocal().active and s.forced==0,'The ACK snapshot completes recovery even if the push event was lost')
print('PASS: restart recovery retries ACK without respawning and applies its terminal server snapshot')


s.deferState=true;r.emit('volia:ui:ready',0)
local delayed=s.delayedState
r.emit('volia:player:character:loading',0)
delayed({ok=true,state={active=true,characterId='old-character',version=100,episodeId='obsolete',phase='knocked'}})
assert(not I.getLocal().active,'A delayed query cannot restore an old character after loading started')
s.deferState=false
local pending={}
e.Volia.Player.Spawn={recover=function(_,_,current,done)pending[#pending+1]={current=current,done=done}end}
s.snapshot={active=true,characterId='char',version=10,episodeId='resume-again',phase='recovering',recovery={id='same-recovery',version=10,position={x=1,y=2,z=3},healthPercent=10}}
r.emit('volia:injuries:state',65535,s.snapshot)
r.emit('volia:player:character:loading',0)
r.emit('volia:injuries:state',65535,s.snapshot)
assert(#pending==2 and not pending[1].current()and pending[2].current())
pending[1].done(false)
assert(pending[2].current(),'A stale spawn callback cannot cancel the newer attempt for the same recovery')
local blocks=s.fullBlock or 0;r.advance(2)
assert(s.fullBlock>blocks,'Recovering blocks movement while awaiting native replication')
s.health=110;pending[2].done(true)
s.ack({ok=true,state={active=false,characterId='char',version=11,healthPercent=10}})
assert(not I.getLocal().active)
print('PASS: loading invalidates stale queries, per-attempt spawn ownership and movement inhibition during recovery')


s.snapshot={active=true,characterId='char',version=12,episodeId='resist',phase='knocked',remainingMs=120000,knockHealth=60}
r.emit('volia:injuries:state',65535,s.snapshot)
local function resistanceRequests()
 local count,total=0,0
 for _,request in ipairs(s.requests)do if request.name=='injury-resist'and request.data.episodeId=='resist'then count=count+1;total=total+request.data.count end end
 return count,total
end
s.resistPressed=true;r.advance(2100)
local count,total=resistanceRequests();assert(count==1 and total==1,'Holding jump cannot generate repeated resistance presses')
for index=1,5 do s.resistPressed=false;r.advance(20);s.resistPressed=true;r.advance(20)end
r.advance(1100);count,total=resistanceRequests()
assert(count<=3 and total==6,'Distinct presses are batched, not sent every frame')
assert(s.health==200,'Resistance never heals the native character')
s.focus=true;s.resistPressed=false;r.advance(2);s.resistPressed=true;r.advance(1100)
assert(resistanceRequests()==count,'Focused UI owns input and prevents resistance')
s.focus=false
print('PASS: resistance uses distinct native jump presses, bounded batches and central input availability')


s.resistPressed=false;s.focus=false;s.health=200;r.advance(10)
local starts=#s.requests
r.emit('entityDamaged',0,s.ped,0,1003);r.advance(2)
s.health=190;r.advance(2)
local typed
for index=starts+1,#s.requests do local request=s.requests[index];if request.name=='injury-report'and request.data.health==190 then typed=request.data end end
assert(typed and typed.category=='fall'and typed.weaponHash==1003,'A typed event before HP commits remains available for the actual loss')
e.HasEntityBeenDamagedByWeapon=function(_,hash)return hash==1003 and s.ledger end
e.ClearEntityLastWeaponDamage=function()s.ledger=false;s.ledgerCleared=(s.ledgerCleared or 0)+1 end
r.advance(250);s.ledger=true;s.health=185;r.advance(2)
local observed=s.requests[#s.requests]
assert(observed.name=='injury-report'and observed.data.weaponHash==1003 and observed.data.category=='fall','Native damage ledger supplies the cause when the typed event is absent')
assert(not s.ledger and s.ledgerCleared==1,'Damage ledger is cleared after sampling to prevent stale attribution')
print('PASS: pre-commit typed evidence and native-ledger fallback classify real damage without stale reuse')

r.advance(250);s.collision=true
local collisionReads=0
e.Volia.Vehicle={Impact={collisionEvidence=function(_,force)collisionReads=collisionReads+1;return s.collision and{}or nil end}}
s.health=180;r.advance(2)
local collisionReport=s.requests[#s.requests]
assert(collisionReport.name=='injury-report'and collisionReport.data.category=='vehicle'and not collisionReport.data.weaponHash and not collisionReport.data.sourceNetId,
 'Confirmed occupant crash supplies a category without inventing a native weapon or blaming a driver')
s.health=190;r.emit('entityDamaged',0,s.ped,0,1004);r.advance(2)
local precise=s.requests[#s.requests]
assert(precise.data.category=='weapon'and precise.data.weaponHash==1004,'Specific damage evidence overrides a concurrent vehicle collision')
r.advance(250);s.collision=false;s.health=180;r.advance(2)
local unrelated=s.requests[#s.requests]
assert(unrelated.data.category=='unknown'and not unrelated.data.weaponHash,'Driving alone or an expired impact cannot classify an unrelated HP change')
assert(collisionReads>0)
print('PASS: occupant collision fallback, precise weapon priority and no fabricated source/expired crash attribution')
