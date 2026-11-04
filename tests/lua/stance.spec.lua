local Runtime = dofile('tests/lua/runtime.lua')
local function fixture()
	local r = Runtime.new()
	local e = r.env
	local s = {ped=1, gameplay=true, loaded=true, forward=0, turn=0, heading=0, animations={}, resets={}, assets={}, disabled={}, keys={}, points=0}
	local function flag(name, fallback) return function() if s[name] == nil then return fallback end; return s[name] end end
	e.Volia.Player.Sprint = {canSprint=function() return s.sprintAllowed ~= false end}
	e.Volia.UI = {isGameplayInputAvailable=function() return s.gameplay end, isScreenActive=function(screen) return screen=='game' and s.screenGame~=false end}
	e.PlayerPedId = function() return s.ped end
	e.IsDisabledControlJustPressed=function(_,control) return control==22 and s.jumpPressed or false end
	e.Volia.UI.isGameplayControlConsumed=function(control) return control==22 and s.jumpConsumed or false end
	e.Volia.UI.consumeGameplayControl=function(control) assert(control==22);s.jumpConsumed=true end
	e.PlayerId = function() return 0 end
	e.IsPedMale = function() return s.male~=false end
	e.SetFacialIdleAnimOverride = function(_, name, dictionary) s.facial={name=name,dictionary=dictionary} end
	e.PlayFacialAnim = function(_, name, dictionary) s.facialPlayed={name=name,dictionary=dictionary} end
	e.ClearFacialIdleAnimOverride = function() s.facial=nil; s.faceCleared=true end
	e.DoesEntityExist = function(ped) return ped == 1 or ped == 2 end
	e.IsPedHuman, e.IsPedOnFoot = flag('human', true), flag('onFoot', true)
	e.IsPauseMenuActive, e.IsEntityDead = flag('paused', false), flag('dead', false)
	e.IsPedRagdoll, e.IsPedFalling = flag('ragdoll', false), flag('falling', false)
	e.IsEntityInAir = flag('airborne', false)
	e.IsPedJumping, e.IsPedClimbing = flag('jumping', false), flag('climbing', false)
	e.IsEntityInWater, e.IsPedInMeleeCombat = flag('water', false), flag('melee', false)
	e.IsPedInAnyVehicle, e.IsPedGettingIntoAVehicle = flag('vehicle', false), flag('enteringVehicle', false)
	e.IsPlayerSwitchInProgress, e.IsPedUsingActionMode = flag('switching', false), flag('actionMode', false)
	e.IsControlPressed = function(_, control) return control==21 and s.sprint==true or s.keys[control]==true end
	e.IsDisabledControlPressed = function(_, control) return control==21 and s.disabledSprint==true or s.keys[control]==true end
	e.GetDisabledControlNormal = function(_, control) return control==31 and s.forward or s.turn end
	e.GetControlNormal = e.GetDisabledControlNormal
	e.GetHashKey = function(name) return name=='move_ped_crouched' and 123 or 0 end
	e.GetPedMovementClipset = function() if s.nativeClipOverride ~= nil then return s.nativeClipOverride end; return s.clip=='move_ped_crouched' and 123 or 0 end
	e.SetPedMinMoveBlendRatio = function(_, value) s.minimum=value end
	e.SetPedMaxMoveBlendRatio = function(_, value) s.maximum=value end
	e.SetPedCanPlayAmbientAnims = function(_, value) s.ambient=value end
	e.SetPedCanPlayAmbientBaseAnims = function(_, value) s.ambientBase=value end
	e.SetPedCanPlayAmbientIdles = function(_, block, remove)
		assert(block and remove)
		s.idleBlockedAt=r.now; s.idlePlaying=false
	end
	e.IsEntityPlayingAnim = function() return s.animationPlaying ~= false end
	e.DisableControlAction = function(_, control) s.disabled[control]=true end
	e.DisablePlayerFiring = function() s.firingDisabled=true end
	e.RequestAnimSet = function(name) s.assets[name]='requested' end
	e.RequestAnimDict = e.RequestAnimSet
	e.HasAnimSetLoaded, e.HasAnimDictLoaded = function() return s.loaded end, function() return s.loaded end
	e.RemoveAnimSet = function(name) s.assets[name]='removed' end
	e.RemoveAnimDict = e.RemoveAnimSet
	e.SetPedMoveRateOverride = function(_, rate) s.rate=rate end
	e.SetEntityAnimSpeed = function(_, dictionary, name, rate) s.animationRate=rate end
	e.GetPedStealthMovement = function() return s.stealth or false end
	e.SetPedStealthMovement = function(_, value) s.stealth=value; s.stealthChanges=(s.stealthChanges or 0)+1 end
	e.SetPedMovementClipset = function(ped, name, blend) s.clipPed=ped; s.clip=name; s.clipBlend=blend; s.clipApplications=(s.clipApplications or 0)+1 end
	e.SetPedStrafeClipset = function(_, name) s.strafe=name end
	e.ResetPedMovementClipset = function(ped) s.resets[#s.resets+1]=ped; s.clip=nil end
	e.ResetPedStrafeClipset = function() s.strafe=nil end
	e.SetPedUsingActionMode = function(_, value) assert(value==false); s.actionMode=false end
	e.GetEntityCoords = function() return {x=1,y=2,z=3} end
	e.GetEntityHeading = function() return s.heading end
	e.SetEntityHeading = function(_, value) s.heading=value end
	e.GetFrameTime = function() return 1/60 end
	e.GetAnimDuration = function() return s.duration or 0.1 end
	e.TaskPlayAnim = function(ped, dictionary, name, blendIn, blendOut, duration, flags, phase)
		assert(flags==2 and phase==0.0, 'Moving animations must start from the beginning')
		s.animations[#s.animations+1]={ped=ped,dictionary=dictionary,name=name,idle=false,duration=duration,blendIn=blendIn,blendOut=blendOut}
	end
	e.TaskPlayAnimAdvanced = function(ped, dictionary, name, x,y,z, _,_,_, blendIn, blendOut,duration, flags, phase)
		assert(x==1 and y==2 and z==3 and flags==2 and (phase==1.0 or phase==0.3))
		s.animations[#s.animations+1]={ped=ped,dictionary=dictionary,name=name,idle=phase==1.0,phase=phase,duration=duration,blendIn=blendIn,blendOut=blendOut}
	end
	e.StopAnimTask = function(ped, dictionary, name, exitSpeed) s.stoppedAnimation={ped=ped,dictionary=dictionary,name=name,exitSpeed=exitSpeed} end
	e.GetEntityAnimCurrentTime = function(_, dictionary, name) return name=='getup_l_0' and (s.standProgress or 0.0) or 0.0 end
	e.IsPedGettingUp=function()return s.gettingUp==true end
	e.ClearPedTasksImmediately=function()s.gettingUp=false;s.cancelledGetUp=(s.cancelledGetUp or 0)+1 end
	r.load('client/core/animations/service.lua')
	r.load('client/features/player/stance.lua')
	s.stance=e.Volia.Player.Stance
	s.press=function() r.emit('volia:player:stance:pressed',0) end
	s.release=function() r.emit('volia:player:stance:released',0) end
	r.env.AddEventHandler('volia:player:pointing:toggle', function() s.points=s.points+1 end)
	s.stand=function() r.emit('volia:player:stance:stand',0) end
	s.point=function() r.emit('volia:player:stance:point',0) end
	s.crouchPress=function() r.emit('volia:player:stance:crouch:pressed',0) end
	s.crouchRelease=function() r.emit('volia:player:stance:crouch:released',0) end
	s.tap=function() s.crouchPress(); r.advance(600); s.crouchRelease(); r.advance(1) end
	return r,e,s
end

do
	local r,e,s=fixture()
	assert(next(r.timers)==nil, 'Standing creates no polling loop')
	s.press(); r.advance(100)
	assert(s.stance.get()=='standing', 'A pending hold does not crouch prematurely')
	s.release(); r.advance(1)
	assert(s.stance.get()=='standing', 'A short Alt press does not change stance')
	s.tap()
	assert(s.stance.get()=='crouched' and s.clip=='move_ped_crouched' and s.strafe=='move_ped_crouched_strafing')
	assert(not s.disabled[30] and not s.disabled[31], 'Crouched walking retains normal movement controls')
	s.tap()
	assert(s.stance.get()=='crouched', 'Holding stealth again keeps the selected stance')
	s.actionMode=true; r.advance(1); assert(not s.actionMode)
	s.keys[32]=true; s.disabledSprint=true; r.advance(1)
	assert(s.stance.get()=='crouched' and not s.disabled[21] and s.minimum==0.0 and s.maximum==2.0, 'Sprint reaches native locomotion and permits the faster crouched gait')
	s.disabledSprint=false; r.advance(1); assert(s.rate==1.0 and s.minimum==0.0 and s.maximum==1.0)
	s.stand(); r.advance(110)
	assert(s.points==0, 'Standing up does not also start pointing')
	assert(s.stance.get()=='standing' and not s.clip and not s.strafe and #s.resets==1)
	s.release(); r.advance(10)
	assert(next(r.timers)==nil, 'After standing up there is no active stance or hold loop')
end
do
	local r,_,s=fixture()
	s.nativeClipOverride=0
	s.tap()
	assert(s.clipBlend==0.5 and s.clipApplications==1, 'Standing to crouch uses a gradual blend')
	r.advance(400)
	assert(s.clipApplications==1, 'Delayed native clipset reporting must not restart the initial blend')
	s.nativeClipOverride=123; r.advance(1)
	s.nativeClipOverride=0; r.advance(1)
	assert(s.clipApplications==2 and s.clipBlend==0.05, 'A replaced crouch clipset is restored with a fast blend')
	r.advance(20); assert(s.clipApplications==2, 'Recovery is not restarted on every frame')
	s.nativeClipOverride=123; r.advance(1); s.stance.reset()
end
do
	local r,e,s=fixture()
	s.press(); r.advance(600)
	assert(s.stance.get()=='prone' and s.animations[1].name=='enter')
	s.release(); r.advance(110)
	assert(s.stance.get()=='prone' and s.animations[#s.animations].idle, 'Releasing a long hold keeps prone idle')
	s.forward=-1; r.advance(1)
	assert(s.animations[#s.animations].name=='onfront_fwd' and not s.animations[#s.animations].idle)
	local steps=#s.animations
	r.advance(20); assert(#s.animations==steps, 'Crawl animation is not restarted every frame')
	r.advance(100); assert(#s.animations==steps+1, 'Continued movement starts the next crawl cycle')
	s.forward=1; r.advance(1); assert(s.animations[#s.animations].name=='onfront_bwd')
	s.forward=0; s.turn=1; r.advance(1)
	assert(s.animations[#s.animations].idle and s.heading>0, 'Prone idle and heading follow movement input')
	assert(s.disabled[30] and s.disabled[31] and s.firingDisabled)
	s.sprint=true; r.advance(1); assert(s.stance.get()=='prone', 'Sprint does not leave prone')
	s.stand(); r.advance(210)
	assert(s.stance.get()=='standing' and s.stoppedAnimation.name=='getup_l_0')
	assert(s.assets.move_crawl=='removed')
end
do
	local r,_,s=fixture()
	assert(s.stance.set('prone')); r.advance(110)
	assert(s.animations[#s.animations].idle, 'Prone idle starts after entering')
	local count=#s.animations
	s.animationPlaying=false; r.advance(260)
	assert(#s.animations==count+1 and s.animations[#s.animations].idle, 'Interrupted prone idle is restored')
	r.advance(100); assert(#s.animations==count+1, 'Recovery does not restart the animation on every frame')
	s.animationPlaying=true; r.advance(300)
	assert(#s.animations==count+1, 'A running pose is not restarted')
	s.stance.reset()
	assert(s.ambient and s.ambientBase, 'Releasing the pose restores both ambient policies')
end
do
	local r,e,s=fixture()
	s.point(); assert(s.points==1, 'Tab preserves the existing pointing action')
	s.press(); r.advance(200); s.stand(); r.advance(500); s.release()
	assert(s.stance.get()=='standing' and s.points==1, 'Stand request cancels a pending hold without pointing')
	s.falling=true; s.tap(); assert(not s.stance.isActive())
	s.falling=false; s.jumping=true; s.tap(); assert(not s.stance.isActive())
	s.jumping=false
	assert(s.stance.set('prone')); r.advance(1)
	s.onFoot=false; s.falling=true; s.jumping=true; r.advance(110)
	assert(s.stance.get()=='prone', 'Transient locomotion flags during the prone transition do not clear the stance')
	s.onFoot=true; s.falling=false; s.jumping=false
	s.keys[32]=true; r.advance(1)
	assert(s.animations[#s.animations].name=='onfront_fwd' and not s.animations[#s.animations].idle,
		'Forward works through the standard digital binding even when the composite axis is zero')
	assert(s.disabled[32] and s.disabled[33] and s.disabled[34] and s.disabled[35], 'Native movement cannot interrupt crawl animation')
	s.keys[32]=false; s.keys[33]=true; r.advance(1)
	assert(s.animations[#s.animations].name=='onfront_bwd')
	s.stance.reset()
end
do
	local r,e,s=fixture()
	s.press(); r.advance(300); s.gameplay=false
	r.emit('volia:ui:interaction-state',0,{focus=true})
	s.gameplay=true; r.advance(400); s.release(); r.advance(1)
	assert(s.stance.get()=='standing', 'Focus loss cancels the gesture; a delayed release does not crouch')
	s.loaded=false; s.tap()
	assert(s.stance.get()=='crouched' and not s.clip)
	s.gameplay=false; r.advance(1); s.stance.reset(); s.loaded=true; s.gameplay=true; r.advance(10)
	assert(s.stance.get()=='standing' and not s.clip and #s.resets==0, 'A cancelled load cannot apply or reset an unowned clipset')
	s.loaded=false; s.tap(); r.advance(5001)
	assert(s.stance.get()=='standing' and s.assets.move_ped_crouched=='removed', 'Asset loading times out and releases requests')
end
for _, reason in ipairs({'vehicle','enteringVehicle','dead','ragdoll','climbing','water','melee','switching'}) do
	local r,e,s=fixture()
	s[reason]=1; s.tap(); assert(s.stance.get()=='standing', reason..' prevents entering a stance')
	s[reason]=false; s.tap(); assert(s.stance.isActive())
	s[reason]=1; r.advance(1)
	assert(not s.stance.isActive() and s.resets[1]==1, reason..' releases the owned stance')
end
for _, mode in ipairs({'crouched','prone'}) do
	for _, reason in ipairs({'fall','ragdoll'}) do
		local r,_,s=fixture()
		assert(s.stance.set(mode));r.advance(110)
		local count=#s.animations
		if reason=='fall' then s.falling=true;s.airborne=true else s.ragdoll=true end
		r.advance(1)
		assert(not s.stance.isActive(),mode..' yields to '..reason)
		r.advance(300)
		assert(#s.animations==count,'Physics cannot restart the interrupted pose')
	end
end
do
	local r,e,s=fixture()
	s.tap(); s.ped=2; r.advance(1)
	assert(s.stance.get()=='standing' and s.resets[1]==1, 'A ped replacement cleans the old ped only')
	s.press(); r.advance(200)
	r.emit('volia:player:character:loading',0)
	s.release(); r.advance(700)
	assert(not s.stance.isActive())
	s.tap(); assert(not s.stance.isActive())
	r.emit('volia:player:character:spawned',0)
	s.tap(); assert(s.stance.isActive())
	r.emit('onClientResourceStop',0,'other'); assert(s.stance.isActive())
	r.emit('onClientResourceStop',0,'volia'); r.advance(2)
	assert(not s.stance.isActive() and next(r.timers)==nil)
end
do
	local r,e,s=fixture()
	s.loaded=false; s.tap()
	assert(s.stance.set('prone'))
	s.loaded=true; r.advance(1)
	assert(s.stance.get()=='prone' and not s.clip and #s.resets==0, 'Changing state invalidates the old asset loader')
	assert(not s.stance.set('invalid'))
	s.stance.reset(); r.advance(1)
	assert(not s.stance.isActive() and next(r.timers)==nil)
end
do
	local r,e,s=fixture()
	e.GetGameTimer=function() return (4294967000+r.now)%4294967296 end
	s.press(); r.advance(600); s.release(); r.advance(1)
	assert(s.stance.get()=='prone', 'Hold detection survives native timer wrap')
	s.stance.reset()
end

-- These regressions test pose retention, not just the logical stance flag.
do
	local r,_,s=fixture()
	s.tap()
	local applications=s.clipApplications
	r.advance(30000)
	assert(s.idleBlockedAt==r.now and s.stance.get()=='crouched', 'Idle suppression remains active after prolonged crouching')
	s.idlePlaying=true; r.advance(1)
	assert(not s.idlePlaying and s.clipApplications==applications, 'An idle overlay is stopped without restarting the crouch clipset')
	s.gameplay=false; r.advance(100)
	assert(s.idleBlockedAt==r.now, 'UI focus does not allow standing idles to replace crouch')
	s.stance.reset(); local lastBlocked=s.idleBlockedAt
	r.advance(100)
	assert(s.idleBlockedAt==lastBlocked and not s.stance.isActive(), 'Releasing the stance stops frame-scoped idle suppression')
end
do
	local r,e,s=fixture()
	s.tap()
	local applications=s.clipApplications; r.advance(100)
	assert(s.clipApplications==applications, 'Maintaining a pose does not restart the movement blend each frame')
	s.clip=nil; s.actionMode=true; r.advance(1)
	assert(s.clip=='move_ped_crouched' and not s.actionMode and s.ambient==false and s.ambientBase==false, 'Idle/action mode cannot silently replace crouch')
	s.gameplay=false; r.emit('volia:ui:interaction-state',0); r.advance(1)
	assert(s.stance.get()=='crouched' and s.clip and s.minimum==0, 'Opening UI retains crouch without moving')
	s.paused=true; r.advance(1); assert(s.clip and s.stance.isActive(), 'Pause does not stand the character up')
	s.gameplay=true; s.paused=false; s.loaded=false
	assert(s.stance.set('prone')); r.advance(20)
	assert(s.clip=='move_ped_crouched' and #s.resets==0 and #s.animations==0, 'Prone loading retains the applied crouch')
	s.loaded=true; r.advance(1)
	assert(s.animations[1].phase==0.3 and #s.resets==1, 'Crouch to prone skips the standing segment after assets load')
	r.advance(110)
	s.stance.set('crouched'); r.advance(110)
	assert(s.clip and s.stoppedAnimation.name=='front', 'Returning to crouch finishes the rise through knees before applying its gait')
	s.stand(); r.advance(110)
	assert(s.ambient==true and s.ambientBase==true and s.minimum==0 and s.maximum==3 and s.rate==1, 'Cleanup restores normal locomotion and idle animation policy')
end
do
	local r,e,s=fixture()
	s.tap(); local scope=e.Volia.Animations.acquire(s.ped, 'another-feature')
	assert(not s.stance.isActive() and not s.clip, 'Another full-body animation owner cancels stance through the central service')
	scope:release(); r.advance(1)
	assert(next(r.timers)==nil)
end
do
	local r,e,s=fixture()
	s.stance.set('prone'); r.advance(110)
	assert(not s.disabled[23], 'Vehicle entry remains available while prone')
	s.enteringVehicle=true; r.advance(1)
	assert(not s.stance.isActive() and s.stoppedAnimation.dictionary=='move_crawl' and s.ambient==true)
end
do
	local r,e,s=fixture()
	s.stance.set('prone'); r.advance(110)
	s.keys[32]=true; r.advance(1)
	assert(s.animationRate==1.0 and s.disabled[21], 'Prone reads blocked Sprint without handing it to native standing locomotion')
	local steps=#s.animations
	r.advance(40); s.disabledSprint=true; r.advance(1)
	assert(s.animationRate==1.65 and #s.animations==steps, 'Shift accelerates the current crawl step without restarting it')
	r.advance(30); assert(#s.animations==steps, 'A mid-step rate change preserves animation progress')
	r.advance(10); assert(#s.animations==steps+1, 'Faster crawling advances the next step earlier')
	s.disabledSprint=false; r.advance(1)
	assert(s.animationRate==1.0, 'Releasing Shift restores normal crawl tempo')
	s.disabledSprint=true; s.keys[32]=false; s.keys[33]=true; r.advance(1)
	assert(s.animationRate==1.65 and s.animations[#s.animations].name=='onfront_bwd', 'Backward crawl also accelerates')
	s.keys[33]=false; r.advance(1)
	assert(s.animationRate==1.0 and s.animations[#s.animations].idle, 'Holding Shift without direction retains idle')
	s.stand(); assert(s.animationRate==1.0)
end
do
	local r,e,s=fixture()
	s.stance.set('prone'); r.advance(110)
	local before=#s.animations
	s.stand(); r.advance(1)
	assert(s.stance.get()=='standing' and s.stance.isActive(), 'Standing target retains ownership until the rise finishes')
	assert(s.animations[#s.animations].name=='front')
	s.stand(); s.press(); s.release(); r.advance(50)
	assert(#s.animations==before+1 and s.points==0, 'Repeated input cannot restart or interrupt an active rise')
	r.advance(50)
	assert(s.animations[#s.animations].name=='getup_l_0' and s.stance.isActive(), 'Prone rise continues from knees to standing')
	r.advance(100)
	assert(not s.stance.isActive() and s.ambient==true and s.animationRate==1.0)
end
for _, reason in ipairs({'enteringVehicle','dead','ragdoll'}) do
	local r,e,s=fixture()
	s.stance.set('prone'); r.advance(110)
	s.stand(); r.advance(1); local before=#s.animations
	s[reason]=true; r.advance(1)
	assert(not s.stance.isActive(), 'A forced interruption cancels an active rise immediately')
	r.advance(300); assert(#s.animations==before, 'A cancelled rise cannot play its next stage later')
end
do
	local r,e,s=fixture()
	s.stance.set('prone'); r.advance(110)
	s.loaded=false; s.stand(); r.advance(20)
	assert(s.stance.isActive() and s.animations[#s.animations].idle, 'Prone pose remains while rise assets load')
	r.emit('volia:player:character:loading',0); s.loaded=true; r.advance(300)
	assert(not s.stance.isActive() and s.animations[#s.animations].idle, 'Character loading cancels a pending rise')
end
do
	local r,e,s=fixture()
	s.stance.set('prone'); r.advance(110)
	s.stand(); r.advance(101)
	assert(s.animations[#s.animations].name=='getup_l_0' and s.stance.isActive())
	s.standProgress=0.89; r.advance(1)
	assert(s.stance.isActive(), 'Movement stays locked while the standing motion is incomplete')
	s.standProgress=0.90; r.advance(1)
	assert(not s.stance.isActive() and s.stoppedAnimation.exitSpeed==8.0, 'The final settle tail releases locomotion early with a short blend')
	assert(s.points==0 and s.ambient==true)
end
-- Real clips include long settle tails. Tiny mock clips would hide those locks.
do
	local r,e,s=fixture(); s.duration=5.0
	s.tap(); s.stance.set('prone'); r.advance(1)
	assert(s.animations[#s.animations].duration==1500, 'Crouch to prone plays only the transition segment')
	r.advance(1490); assert(not s.animations[#s.animations].idle)
	r.advance(10); assert(s.animations[#s.animations].idle, 'Crawl input unlocks without waiting for the full 5s clip')
	s.keys[32]=true; r.advance(1)
	assert(s.animations[#s.animations].blendIn==8.0, 'Crawl input uses a responsive motion blend')
	s.keys[32]=false; s.stance.set('crouched'); r.advance(1)
	assert(s.animations[#s.animations].duration==780)
	r.advance(780); assert(s.clip and s.stance.get()=='crouched')
	s.stand(); r.advance(1)
	assert(s.animations[#s.animations].duration==1300)
	r.advance(1300); assert(not s.stance.isActive(), 'Standing never holds controls until the full 5s settle tail')
	assert(not s.facial and not s.facialPlayed and not s.faceCleared)
end
do
	local r,e,s=fixture(); s.duration=5.0
	s.stance.set('prone'); r.advance(1)
	assert(s.animations[#s.animations].duration==3000)
	r.advance(100); s.stand(); r.advance(1)
	assert(s.animations[#s.animations].name=='front', 'A rise requested mid-entry starts immediately')
	s.stance.reset()
end
for _, male in ipairs({true,false}) do
	local r,e,s=fixture(); s.male=male; s.tap()
	assert(not s.facial and not s.facialPlayed, 'Stance must not overwrite the default facial expression')
	s.stand(); r.advance(110)
	assert(not s.facial and not s.facialPlayed and not s.faceCleared, 'Standing leaves facial state to the game')
end

do
	local r,e,s=fixture(); s.tap(); s.screenGame=false
	r.emit('volia:ui:screen:applied',0)
	assert(not s.stance.isActive(), 'A different game screen cancels the stance even without a character loading event')
end
do
	local r,e,s=fixture(); s.tap()
	s.press(); r.advance(100); s.stance.set('standing'); r.advance(110)
	s.release(); r.advance(1)
	assert(not s.stance.isActive(), 'An API stand request cancels a pending Alt gesture')
end
do
	local r,e,s=fixture()
	e.SetPedStealthMovement=function() s.loaded=false end
	s.stance.set('prone'); r.advance(1)
	assert(not s.stance.isActive() and #s.animations==0, 'A rejected playback releases the stance instead of leaving a nil duration in the movement loop')
end
do
	local r,e,s=fixture()
	s.crouchPress(); r.advance(300); s.crouchRelease(); r.advance(400)
	assert(not s.stance.isActive() and s.stealth, 'A short press enables native stealth without crouching')
	s.crouchPress(); r.advance(100); s.crouchRelease(); r.advance(1)
	assert(not s.stealth, 'Another short press disables native stealth')
	s.crouchPress(); r.advance(600); s.crouchRelease(); r.advance(1)
	assert(s.stance.get()=='crouched' and s.clip and not s.stealth, 'Holding the native stealth action crouches without toggling stealth')
	local changes=s.stealthChanges
	s.crouchPress(); r.advance(100); s.crouchRelease(); r.advance(1)
	assert(s.stance.get()=='crouched' and s.stealthChanges==changes, 'Short presses do not disrupt an active stance')
	s.press(); r.advance(600); s.release(); r.advance(1)
	assert(s.stance.get()=='prone', 'Holding Alt changes from crouching to prone')
	s.stance.reset()
end
do
	local r,e,s=fixture()
	s.crouchPress(); r.advance(250); s.gameplay=false
	r.emit('volia:ui:interaction-state',0)
	s.gameplay=true; r.advance(400); s.crouchRelease()
	assert(not s.stance.isActive() and not s.stealth and not s.stealthChanges, 'Focus loss cancels the gesture without toggling stealth')
	s.crouchPress(); r.advance(250); s.press(); r.advance(350)
	assert(s.stance.get()=='crouched', 'Independent hold gestures preserve their own timing')
	r.advance(250); assert(s.stance.get()=='prone', 'Alt remains usable while holding the stealth action')
	s.release(); s.crouchRelease(); s.stance.reset()
end
do
 local r,e,s=fixture(); s.stance.set('prone'); r.advance(110)
 s.crouchPress(); r.advance(600); s.crouchRelease(); r.advance(1)
 assert(s.animations[#s.animations].name=='front')
 s.stand(); assert(s.stance.get()=='standing', 'Stand input records the new target during rise to crouch')
 r.advance(110)
 assert(s.animations[#s.animations].name=='getup_l_0', 'Standing starts after the knees transition')
 r.advance(110); assert(not s.stance.isActive(), 'Queued stand input reaches standing without a second press')
end
do
 local r,e,s=fixture(); s.duration=5.0; s.stance.set('prone'); r.advance(3000)
 s.stand(); r.advance(1); s.press(); r.advance(600); s.release()
 assert(s.stance.get()=='prone', 'A held Alt is remembered while standing up')
 r.advance(1600); assert(s.stance.get()=='prone' and s.stance.isActive(), 'Queued prone starts after standing up')
 s.stance.reset()
end
do
 local r,e,s=fixture(); s.tap(); s.keys[32]=true; s.sprint=true; s.sprintAllowed=false; r.advance(1)
 assert(s.maximum==1.0, 'Sprint policy denial prevents accelerated crouching')
 s.sprintAllowed=true; r.advance(1); assert(s.maximum==2.0)
 s.stance.set('prone'); r.advance(110); s.sprintAllowed=false; r.advance(1)
 assert(s.animationRate==1.0, 'Sprint policy denial prevents accelerated crawling')
 s.sprintAllowed=true; r.advance(1); assert(s.animationRate==1.65)
 s.stance.reset()
end
do
 local r,e,s=fixture(); local winner
 local previous=e.Volia.Animations.acquire(1, 'previous', function() winner=e.Volia.Animations.acquire(1, 'newer') end)
 assert(not s.stance.set('crouched'), 'Stance accepts that a reentrant acquisition superseded it')
 assert(winner:isActive() and not s.stance.isActive(), 'A failed acquisition cannot create a broken stance session')
 winner:release()
end
do
 local r,e,s=fixture(); s.duration=5.0; s.stance.set('prone'); r.advance(3000)
 s.crouchPress(); r.advance(600); s.crouchRelease(); r.advance(1)
 s.stand(); assert(s.stance.get()=='standing')
 s.press(); r.advance(600); s.release()
 assert(s.stance.get()=='prone', 'The latest held command replaces the previously queued command')
 s.enteringVehicle=true; r.advance(1); local before=#s.animations
 assert(not s.stance.isActive(), 'A physical interruption cancels the queued command')
 s.enteringVehicle=false; r.advance(3000)
 assert(not s.stance.isActive() and #s.animations==before, 'Cancelled commands cannot start later')
end
io.write('PASS: native stealth hold, Alt hold, crouched walking, prone idle/crawl/turning, contextual stand key, sprint acceleration, cancellation, asset ownership, lifecycle and timer wrap\n')

for _,mode in ipairs({'crouched','prone'}) do
 local r,e,s=fixture()
 assert(s.stance.set(mode));r.advance(110)
 s.point(); assert(s.points==0 and s.stance.get()==mode, 'Tab does not raise or replace the active pose')
 s.jumpPressed=true;r.advance(1)
 assert(s.jumpConsumed and s.stance.get()=='standing', 'Native Jump starts rising and consumes the press')
 r.advance(250)
 assert(not s.stance.isActive() and s.points==0, 'Rising finishes without starting pointing')
end
do
 local r,e,s=fixture()
 s.jumpPressed=true;r.advance(2)
 assert(not s.jumpConsumed and not s.disabled[22], 'Normal standing jump is not intercepted')
 s.jumpPressed=false;s.stance.set('crouched');r.advance(2);s.gameplay=false;s.jumpPressed=true;r.advance(2)
 assert(not s.jumpConsumed, 'Focused UI cannot trigger rising through Jump')
end

do
 local r,e,s=fixture();s.vehicle=true
 local release=s.stance.force('injuries',{skipEnter=true})
 r.advance(150);assert(#s.animations==0,'Forced crawl waits for the knocked occupant to leave the vehicle')
 s.vehicle=false;s.ragdoll=true
 r.advance(150);assert(#s.animations==0,'Forced crawl waits for ragdoll to finish')
 s.ragdoll=false;s.gettingUp=true;r.advance(1)
 assert(s.cancelledGetUp==1,'Forced crawl cancels the native get-up task before it can stand the character')
 assert(s.stance.get()=='prone'and #s.animations>0)
 local count=#s.animations
 s.falling=true;s.airborne=true;r.advance(350)
 assert(not s.stance.isActive()and #s.animations==count,'Forced crawl cannot resume during a fall')
 s.ragdoll=true;s.falling=false;r.advance(150)
 assert(#s.animations==count,'Landing ragdoll finishes before forced crawl resumes')
 s.ragdoll=false;s.airborne=false;r.advance(150)
 assert(s.stance.get()=='prone'and #s.animations>count,'Knock retains its forced reason through fall and landing')
 for _,animation in ipairs(s.animations)do assert(animation.dictionary=='move_crawl','Knock never replays the voluntary lying-down intro')end
 s.water=true;r.advance(150);assert(not s.stance.isActive(),'Water retains its natural movement context')
 s.water=false;r.advance(150);assert(s.stance.get()=='prone','Leaving water restores forced crawl without clearing the knock reason')
 release();assert(not s.stance.isActive())
 print('PASS: ragdoll-to-crawl without lying-down animation and water-to-ground continuity')
end

do
 local r,e,s=fixture()
 local first=s.stance.force('injuries',{skipEnter=true})
 local second=s.stance.force('other',{skipEnter=true})
 r.advance(150)
 first('standing');assert(s.stance.get()=='prone','Another forced owner must still prevent standing')
 second('standing');r.advance(2300)
 local knees,standing=false,false
 for _,animation in ipairs(s.animations)do
  if animation.dictionary=='get_up@directional@transition@prone_to_knees@crawl'then knees=true end
  if animation.name=='getup_l_0'then standing=true end
 end
 assert(knees and standing and not s.stance.isActive(),'Medical release uses the same prone-to-knees and standing clips as Space')
 local count=#s.animations;second('standing');r.advance(100)
 assert(#s.animations==count,'Repeated release cannot replay a standing animation')
 print('PASS: forced stance can rise through the normal Space transition after its final owner releases')
end
