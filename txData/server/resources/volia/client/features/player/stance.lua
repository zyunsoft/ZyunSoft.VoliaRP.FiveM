-- Single owner of local crouch/prone locomotion. Input bindings only dispatch events.
local Stance = {}
Volia.Player.Stance = Stance
local session
local gestures = {}
local forced={}
local settingForced=false
local function hasForced()return next(forced)~=nil end
local function skipForcedEnter()for _,reason in pairs(forced)do if reason.skipEnter then return true end end;return false end
local stopped, loading = false, false
local holdMilliseconds = 600
local sprintControl = 21
local crouchMovement = 'move_ped_crouched'
local crouchStrafe = 'move_ped_crouched_strafing'
local crouchBlend, crouchRecoveryBlend = 0.5, 0.05
local crawlDictionary = 'move_crawl'
local enterDictionary = 'amb@world_human_sunbathe@male@front@enter'
local crawlFastRate = 1.65
local riseDictionary = 'get_up@directional@transition@prone_to_knees@crawl'
local standDictionary = 'get_up@directional@movement@from_knees@standard'
-- Playable movement segments, not the full clips' settle tails.
local risePlayback = {duration=780, blendIn=8.0, blendOut=8.0}
local standPlayback = {duration=1300, blendIn=8.0, blendOut=8.0}
local crawlPlayback = {blendIn=8.0, blendOut=8.0}

local function yes(value) return value == true or value == 1 end
local function controlPressed(control)
	return yes(IsControlPressed(0, control)) or yes(IsDisabledControlPressed(0, control))
end
local function sprintPressed()
	return not hasForced() and Volia.Player.Sprint.canSprint(PlayerPedId()) and controlPressed(sprintControl)
end
local function available(ped, entering, preparingGroundPose)
	return not stopped and not loading and Volia.UI.isScreenActive('game') and Volia.Animations.isAvailable(ped, {allowRagdoll=preparingGroundPose==true})
		and (not entering or ((settingForced or Volia.UI.isGameplayInputAvailable()) and not yes(IsPauseMenuActive())))
		and (not entering or (yes(IsPedOnFoot(ped)) and not yes(IsPedFalling(ped)) and not yes(IsPedJumping(ped))))
end
local function changed()
	TriggerEvent('volia:player:stance:changed', Stance.get())
end
function Stance.get() return session and (session.queuedMode or session.mode) or 'standing' end
function Stance.isActive() return session ~= nil end

local function stopSession()
	local previous = session
	if not previous then return end
	session = nil
	previous.scope:release()
	changed()
end
function Stance.reset()
	gestures = {}
	stopSession()
end
local function movementStrength()
	if not Volia.UI.isGameplayInputAvailable(nil,hasForced()and'crawl'or nil) or yes(IsPauseMenuActive()) then return 0.0 end
	local amount = math.max(math.abs(GetControlNormal(0, 30)), math.abs(GetControlNormal(0, 31)))
	for _, control in ipairs({32, 33, 34, 35}) do
		if controlPressed(control) then return 1.0 end
	end
	return math.min(1.0, amount)
end
local function maintainCrouch(current)
	local strength = movementStrength()
	local fast = strength > 0.0 and sprintPressed()
	-- Keep native Sprint input: it requests the faster gait inside the crouch clipset.
	-- Blend 1 is walking, 2 allows running; clamping both to <=1 suppressed acceleration.
	current.scope:maintainMovement(0.0, fast and 2.0 or 1.0, 1.0)
end
local function play(current, dictionary, name, phase, options)
	if current.skipEnter then
		local copy={};for key,value in pairs(options or {})do copy[key]=value end;copy.interruptGetUp=true;options=copy
	end
	current.animationDuration = current.scope:play(dictionary, name, phase, options)
	if not current.animationDuration then Stance.reset(); return false end
	current.animationUpdatedAt = GetGameTimer()
	current.animationElapsed = 0.0
	current.playbackRate = 1.0
	return true
end
local function disable(controls)
	for _, control in ipairs(controls) do DisableControlAction(0, control, true) end
end
local commonControls = {22, 36, 44}
local function readStandInput()
	if not hasForced() and Volia.UI.isGameplayInputAvailable() and not Volia.UI.isGameplayControlConsumed(22)
		and yes(IsDisabledControlJustPressed(0, 22)) then
		-- Consume the same press through release so rising cannot turn into a jump.
		Volia.UI.consumeGameplayControl(22)
		TriggerEvent('volia:player:stance:stand')
	end
end
-- Vehicle entry (23) remains available and cancels the pose through the common policy.
local proneControls = {21, 24, 25, 30, 31, 32, 33, 34, 35, 37, 140, 141, 142}
local function updateProne(current)
	disable(proneControls)
	DisablePlayerFiring(PlayerId(), true)
	local now = GetGameTimer()
	current.animationElapsed = current.animationElapsed + ((now - current.animationUpdatedAt) % 4294967296) * current.playbackRate
	current.animationUpdatedAt = now
	local elapsed = current.animationElapsed
	if current.phase == 'entering' then
		if elapsed < current.animationDuration then return end
		if not play(current, crawlDictionary, 'onfront_fwd', 1.0, crawlPlayback) then return end
		current.phase = 'idle'
	end
	local input = Volia.UI.isGameplayInputAvailable(nil,hasForced()and'crawl'or nil) and not yes(IsPauseMenuActive())
	local forward = input and GetDisabledControlNormal(0, 31) or 0.0
	local turn = input and GetDisabledControlNormal(0, 30) or 0.0
	-- Digital bindings remain available even when GTA's composite axis reports zero.
	if input and controlPressed(32) then forward = -1.0
	elseif input and controlPressed(33) then forward = 1.0 end
	if input and controlPressed(34) then turn = -1.0
	elseif input and controlPressed(35) then turn = 1.0 end
	if math.abs(turn) > 0.15 then
		SetEntityHeading(current.ped, (GetEntityHeading(current.ped) - turn * 70.0 * math.min(GetFrameTime(), 0.05)) % 360)
	end
	local direction = forward < -0.15 and 'onfront_fwd' or forward > 0.15 and 'onfront_bwd' or nil
	if not direction then
		if current.phase ~= 'idle' then
			if not play(current, crawlDictionary, 'onfront_fwd', 1.0, crawlPlayback) then return end
			current.phase = 'idle'
		end
		current.scope:maintainAnimation()
	elseif current.phase ~= direction or elapsed >= current.animationDuration then
		if not play(current, crawlDictionary, direction, nil, crawlPlayback) then return end
		current.phase = direction
	end
	-- Integrate the previous rate above, so changing Shift halfway never restarts or skips a step.
	current.playbackRate = direction and sprintPressed() and crawlFastRate or 1.0
	current.scope:setPlaybackRate(current.playbackRate)
end

-- Public API for future animations/features; no competing stance flags or loops.
function Stance.set(mode)
	if hasForced() and (mode~='prone' or not settingForced)then return false end
	if mode ~= 'standing' and mode ~= 'crouched' and mode ~= 'prone' then return false end
	if mode == 'standing' then gestures = {}; if not session then return true end end
	local ped = PlayerPedId()
	if session and session.ped ~= ped then
		Stance.reset()
		if mode == 'standing' then return true end
	end
	if not available(ped, not (session and session.ped == ped),settingForced and skipForcedEnter()) then
		if mode == 'standing' then Stance.reset(); return true end
		return false
	end
	if session and session.transitioning then
		local previous = Stance.get()
		session.queuedMode = mode ~= session.mode and mode or nil
		if Stance.get() ~= previous then changed() end
		return true
	end
	if session and session.ped == ped and session.mode == mode then return true end
	local current = session
	if not current then
		current = {ped=ped, mode=mode, revision=0,skipEnter=settingForced and skipForcedEnter(),preparingGroundPose=settingForced and skipForcedEnter()}
		current.scope = Volia.Animations.acquire(ped, 'player-stance', function()
			if session == current then session = nil; gestures = {}; changed() end
		end)
		if not current.scope then return false end
		session = current
	end
	current.mode = mode
	current.transitioning = mode == 'standing' or (mode == 'crouched' and current.appliedMode == 'prone')
	current.revision = current.revision + 1
	local revision = current.revision
	changed()
	CreateThread(function()
		local function alive()
			if session ~= current or current.revision ~= revision then return false end
			if not available(ped,false,current.preparingGroundPose) then Stance.reset(); return false end
			-- Retain the current pose while the target assets stream in.
			if current.appliedMode then
				disable(commonControls)
				readStandInput()
				if session ~= current or current.revision ~= revision then return false end
				if current.appliedMode == 'prone' then
					current.scope:blockAmbient()
					disable(proneControls)
					DisablePlayerFiring(PlayerId(), true)
				end
			end
			if current.appliedMode == 'crouched' then maintainCrouch(current) end
			return true
		end
		local function load(kind, name) return current.scope:load(kind, name, alive) end
		if not alive() then return end
		local function waitAnimation(finishPhase)
			while alive() do
				local progress = finishPhase and current.scope:getAnimationProgress()
				if progress and progress >= finishPhase then return true end
				if current.animationElapsed + ((GetGameTimer() - current.animationUpdatedAt) % 4294967296) * current.playbackRate >= current.animationDuration then return true end
				current.scope:blockAmbient()
				disable(commonControls)
				disable(proneControls)
				DisablePlayerFiring(PlayerId(), true)
				Wait(0)
			end
			return false
		end
		local previousMode = current.appliedMode
		if mode == 'crouched' then
			if not load('set', crouchMovement) or not load('set', crouchStrafe) then return end
		end
		if mode == 'prone' and (not load('dict', crawlDictionary) or (not current.skipEnter and not load('dict', enterDictionary))) then return end
		if mode ~= 'prone' then
			-- Preload every stage before replacing the previous held pose.
			if previousMode == 'prone' and not load('dict', riseDictionary) then return end
			if mode == 'standing' and previousMode and not load('dict', standDictionary) then return end
			if previousMode == 'prone' then
				-- Blend directly into rising even if the prone entry is still in progress.
				current.appliedMode = 'rising'
				if not play(current, riseDictionary, 'front', nil, risePlayback) then return end
				if not waitAnimation() then return end
			end
			if mode == 'standing' then
				if previousMode then
					current.appliedMode = 'rising'
					if not play(current, standDictionary, 'getup_l_0', nil, standPlayback) then return end
					current.scope:clearMovement()
					-- The final settle tail need not keep locomotion locked after the ped is upright.
					if not waitAnimation(0.9) then return end
					current.scope:stopAnimation(8.0)
				end
				local queued = current.queuedMode
				Stance.reset()
				if queued and queued ~= 'standing' then Stance.set(queued) end
				return
			end
			SetPedStealthMovement(ped, false, 'DEFAULT_ACTION')
			current.scope:setMovement(crouchMovement, crouchStrafe, crouchBlend, crouchRecoveryBlend)
		else
			SetPedStealthMovement(ped, false, 'DEFAULT_ACTION')
			if current.skipEnter then
				-- Stream the crawl while physics runs, then take over before native get-up.
				while yes(IsPedRagdoll(ped)) do if not alive()then return end;Wait(0)end
				current.preparingGroundPose=false
				if not alive()then return end
				if not play(current,crawlDictionary,'onfront_fwd',1.0,crawlPlayback)then return end
				current.phase='idle'
			else
			-- Start after the standing part when descending from a crouch.
			if not play(current, enterDictionary, 'enter', current.appliedMode == 'crouched' and 0.3 or nil,
				{duration=current.appliedMode == 'crouched' and 1500 or 3000, blendIn=4.0, blendOut=8.0}) then return end
			current.scope:clearMovement()
			current.phase = 'entering'
			end
		end
		current.transitioning = false
		current.appliedMode = mode
		local queued = current.queuedMode
		current.queuedMode = nil
		if queued and queued ~= mode then Stance.set(queued); return end
		while session == current and current.revision == revision do
			if not available(ped) then Stance.reset(); return end
			disable(commonControls)
			readStandInput()
			if session ~= current or current.revision ~= revision then return end
			if mode == 'prone' then
				current.scope:blockAmbient()
				updateProne(current)
			else maintainCrouch(current) end
			Wait(0)
		end
	end)
	return true
end

local function beginGesture(kind, mode)
	local ped = PlayerPedId()
	if gestures[kind] or not Volia.UI.isGameplayInputAvailable()
		or not available(ped, not (session and session.ped == ped)) then return end
	local current = {ped = ped, startedAt = GetGameTimer()}
	gestures[kind] = current
	CreateThread(function()
		while gestures[kind] == current do
			if not available(ped) or not Volia.UI.isGameplayInputAvailable() then gestures[kind] = nil; return end
			if (GetGameTimer() - current.startedAt) % 4294967296 >= holdMilliseconds then
				current.consumed = true
				Stance.set(mode)
				return
			end
			Wait(0)
		end
	end)
end
AddEventHandler('volia:player:stance:pressed', function() beginGesture('prone', 'prone') end)
AddEventHandler('volia:player:stance:released', function() gestures.prone = nil end)
AddEventHandler('volia:player:stance:crouch:pressed', function() beginGesture('crouch', 'crouched') end)
AddEventHandler('volia:player:stance:crouch:released', function()
	local gesture = gestures.crouch
	gestures.crouch = nil
	if not gesture or gesture.consumed or session
		or (GetGameTimer() - gesture.startedAt) % 4294967296 >= holdMilliseconds
		or not available(gesture.ped, true) then return end
	-- The native control is held by the input router so the hold can be distinguished.
	-- Restore its normal toggle only for a short, uninterrupted press while standing.
	SetPedStealthMovement(gesture.ped, not yes(GetPedStealthMovement(gesture.ped)), 'DEFAULT_ACTION')
end)
AddEventHandler('volia:player:stance:stand', function()
	gestures = {}
	Stance.set('standing')
end)
AddEventHandler('volia:player:stance:point', function()
	if not session and not next(gestures) and available(PlayerPedId(), true) then
		TriggerEvent('volia:player:pointing:toggle')
	end
end)

local function contextChanged()
	if session and not available(session.ped) then Stance.reset() end
	if not Volia.UI.isGameplayInputAvailable() then gestures = {} end
end
AddEventHandler('volia:ui:screen:applied', contextChanged)
AddEventHandler('volia:ui:interaction-state', contextChanged)
AddEventHandler('volia:player:character:loading', function() loading = true; Stance.reset() end)
AddEventHandler('volia:player:character:spawned', function() loading = false; Stance.reset() end)
AddEventHandler('onClientResourceStop', function(resource)
	if resource ~= GetCurrentResourceName() then return end
	stopped = true
	Stance.reset()
end)

-- A forced reason survives physical interruptions; only its owner can release it.
local forcedLoop=false
function Stance.force(owner,options)
 assert(type(owner)=='string')
 local token={};forced[token]={owner=owner,skipEnter=type(options)=='table'and options.skipEnter==true}
 Stance.reset()
 if not forcedLoop then
  forcedLoop=true
  CreateThread(function()
   while hasForced()and not stopped do
    if not session then
     settingForced=true
     local ok,failure=pcall(Stance.set,'prone')
     settingForced=false
     if not ok then Volia.Logger.error('Forced stance failed: '..tostring(failure))end
    end
    Wait(100)
   end
   forcedLoop=false
  end)
 end
 return function()
  if not forced[token]then return end
  forced[token]=nil
  if not hasForced()then Stance.reset()end
 end
end
