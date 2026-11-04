-- Shared ownership and native animation operations. Features own behaviour and input.
local Animations = {}
Volia.Animations = Animations
local owners, assets = {}, {}
local stopping, stopped = false, false
local Scope = {}
Scope.__index = Scope
local function yes(value) return value == true or value == 1 end

-- Scripted ground poses can briefly report Falling while their feet/root move.
-- Require actual airborne physics before treating that flag as a fall.
function Animations.isFalling(ped)
	return yes(IsPedFalling(ped)) and yes(IsEntityInAir(ped))
end
function Animations.isPhysicsActive(ped)
	return yes(IsPedRagdoll(ped)) or Animations.isFalling(ped)
end

local function waterAllows(ped,options)
 if not yes(IsEntityInWater(ped)) then return true end
 if type(options)~='table' or options.allowShallowWater~=true
  or yes(IsPedSwimming(ped)) or yes(IsPedSwimmingUnderWater(ped)) then return false end
 local level=GetEntitySubmergedLevel(ped)
 return type(level)=='number' and level==level and level>=0 and level<=0.25
end

-- Common physical interruptions. NUI focus/input are feature policy, not a physical reset.
function Animations.isAvailable(ped, options)
	return ped == PlayerPedId() and yes(DoesEntityExist(ped)) and yes(IsPedHuman(ped))
		and not yes(IsEntityDead(ped)) and (type(options)=='table'and options.allowRagdoll == true or not yes(IsPedRagdoll(ped)))
		and not Animations.isFalling(ped)
		and (type(options)~='table' or not options.requireGrounded
			or (yes(IsPedOnFoot(ped)) and not yes(IsPedFalling(ped)) and not yes(IsPedJumping(ped))))
		and not yes(IsPedClimbing(ped)) and waterAllows(ped,options)
		and not yes(IsPedInMeleeCombat(ped))
		and (type(options)=='table' and options.allowVehicle==true or not yes(IsPedInAnyVehicle(ped, true)))
		and (type(options)=='table' and options.allowVehicleEntry==true or not yes(IsPedGettingIntoAVehicle(ped)))
		and not yes(IsPlayerSwitchInProgress())
end
function Scope:isActive() return owners[self.ped] == self end
local function cleanup(scope, callback, ...)
	local ok, failure=pcall(callback,...)
	if not ok then Volia.Logger.error(('Animation owner %s cleanup failed: %s'):format(scope.owner,tostring(failure))) end
	return ok
end
function Scope:release()
	if not self:isActive() or self.releasing then return end
	self.releasing=true
	local ok,exists=pcall(DoesEntityExist,self.ped)
	if ok and yes(exists) then
		cleanup(self,self.stopAnimation,self)
		cleanup(self,self.clearMovement,self)
		if self.ambientBlocked then
			cleanup(self,SetPedCanPlayAmbientAnims,self.ped,true)
			cleanup(self,SetPedCanPlayAmbientBaseAnims,self.ped,true)
		end
	end
	owners[self.ped] = nil
	for key, asset in pairs(self.assets) do
		self.assets[key]=nil
		asset.references = asset.references - 1
		if asset.references == 0 then
			assets[key] = nil
			cleanup(self,asset.kind=='set' and RemoveAnimSet or RemoveAnimDict,asset.name)
		end
	end
	if self.onStop then cleanup(self,self.onStop) end
end
function Animations.acquire(ped, owner, onStop)
	assert(type(owner) == 'string' and owner ~= '', 'Animation owner is required')
	if stopping or stopped then return nil end
	if owners[ped] then owners[ped]:release() end
	-- A callback may have acquired a newer owner synchronously; that owner wins.
	if stopping or stopped or owners[ped] then return nil end
	local scope = setmetatable({ped=ped, owner=owner, assets={}, onStop=onStop}, Scope)
	owners[ped] = scope
	return scope
end
-- Cancellation is checked even when an asset is already cached.
function Scope:load(kind, name, alive)
	assert(kind == 'set' or kind == 'dict', 'Unknown animation asset kind')
	-- The predicate may synchronously cancel or replace this owner.
	if not self:isActive() or not alive() or not self:isActive() then return false end
	local key = kind .. ':' .. name
	if not self.assets[key] then
		local asset = assets[key]
		if not asset then
			asset = {kind=kind, name=name, references=0}
			assets[key] = asset
			if kind == 'set' then RequestAnimSet(name) else RequestAnimDict(name) end
		end
		asset.references = asset.references + 1
		self.assets[key] = asset
	end
	local started = GetGameTimer()
	while self:isActive() and alive() and self:isActive() do
		if yes(kind == 'set' and HasAnimSetLoaded(name) or kind == 'dict' and HasAnimDictLoaded(name)) then return true end
		if Volia.Clock.elapsed(started) >= 5000 then self:release(); return false end
		Wait(0)
	end
	return false
end
function Scope:blockAmbient()
	if not self:isActive() then return end
	-- Idle tasks can override a held pose without replacing its movement clipset.
	-- This native only blocks the current frame; persistent ambient flags are separate.
	SetPedCanPlayAmbientIdles(self.ped, true, true)
	if self.ambientBlocked then return end
	self.ambientBlocked = true
	SetPedCanPlayAmbientAnims(self.ped, false)
	SetPedCanPlayAmbientBaseAnims(self.ped, false)
end
function Scope:setMovement(movement, strafe, blendIn, recoveryBlend)
	if not self:isActive() then return end
	self:stopAnimation(8.0)
	self.movementBlend = blendIn or 0.25
	self.recoveryBlend = recoveryBlend or self.movementBlend
	self.movementAppliedAt = GetGameTimer()
	self.movementTransitionMs = self.movementBlend * 1000
	self.movementObserved = false
	self.movement = movement
	self.movementHash = GetHashKey(movement) % 4294967296
	self.strafe = strafe
	SetPedMovementClipset(self.ped, movement, self.movementBlend)
	SetPedStrafeClipset(self.ped, strafe)
end
function Scope:maintainMovement(minimum, maximum, rate)
	if not self:isActive() or not self.movement then return end
	self:blockAmbient()
	if yes(IsPedUsingActionMode(self.ped)) then SetPedUsingActionMode(self.ped, false, -1, 'DEFAULT_ACTION') end
	-- Recover only when GTA actually replaced the movement set; do not restart blends every frame.
	if (GetPedMovementClipset(self.ped) % 4294967296) == self.movementHash then
		self.movementObserved = true
	elseif self.movementObserved or Volia.Clock.elapsed(self.movementAppliedAt) >= self.movementTransitionMs then
		-- Do not restart an in-progress blend when the native reports the previous set.
		self.movementAppliedAt = GetGameTimer()
		self.movementTransitionMs = self.recoveryBlend * 1000
		self.movementObserved = false
		SetPedMovementClipset(self.ped, self.movement, self.recoveryBlend)
		SetPedStrafeClipset(self.ped, self.strafe)
	end
	SetPedMinMoveBlendRatio(self.ped, minimum)
	SetPedMaxMoveBlendRatio(self.ped, maximum)
	SetPedMoveRateOverride(self.ped, rate)
end
function Scope:clearMovement()
	if not self:isActive() or not self.movement then return end
	cleanup(self,ResetPedMovementClipset,self.ped,0.25)
	cleanup(self,ResetPedStrafeClipset,self.ped)
	cleanup(self,SetPedMinMoveBlendRatio,self.ped,0.0)
	cleanup(self,SetPedMaxMoveBlendRatio,self.ped,3.0)
	cleanup(self,SetPedMoveRateOverride,self.ped,1.0)
	self.movement, self.strafe = nil, nil
end
function Scope:stopAnimation(exitSpeed)
	if not self:isActive() or not self.animation then return end
	cleanup(self,SetEntityAnimSpeed,self.ped,self.animation.dictionary,self.animation.name,1.0)
	cleanup(self,StopAnimTask,self.ped,self.animation.dictionary,self.animation.name,exitSpeed or 3.0)
	self.animation = nil
end
function Scope:getAnimationProgress()
	if not self:isActive() or not self.animation then return nil end
	return GetEntityAnimCurrentTime(self.ped, self.animation.dictionary, self.animation.name)
end
function Scope:isAnimationPlaying()
	return self:isActive() and self.animation ~= nil
		and yes(IsEntityPlayingAnim(self.ped, self.animation.dictionary, self.animation.name, 3))
end
-- Held poses can be replaced by GTA tasks without changing our logical state.
-- Allow a newly started animation to blend in before checking, and rate-limit recovery.
function Scope:maintainAnimation()
	if not self:isActive() or not self.animation then return end
	if Animations.isPhysicsActive(self.ped) then self:release(); return end
	local animation = self.animation
	if Volia.Clock.elapsed(animation.startedAt) < 250 then return end
	if not yes(IsEntityPlayingAnim(self.ped, animation.dictionary, animation.name, 3)) then
		animation.startedAt = GetGameTimer()
		self:play(animation.dictionary, animation.name, animation.phase, animation.options)
	end
end
function Scope:setPlaybackRate(rate)
	if not self:isActive() or not self.animation then return end
	assert(type(rate) == 'number' and rate >= 0.0 and rate <= 3.0, 'Invalid animation playback rate')
	SetEntityAnimSpeed(self.ped, self.animation.dictionary, self.animation.name, rate)
end
function Scope:setAnimationProgress(phase)
 if not self:isActive() or not self.animation then return end
 assert(type(phase)=='number' and phase>=0 and phase<=1,'Invalid animation phase')
 self.animation.phase=phase
 SetEntityAnimCurrentTime(self.ped,self.animation.dictionary,self.animation.name,phase)
end
-- phase is used for held poses and transitions that start after the standing segment.
function Scope:play(dictionary, name, phase, options)
	if not self:isActive() or not self.assets['dict:' .. dictionary] or not yes(HasAnimDictLoaded(dictionary)) then return nil end
	local clipDuration = GetAnimDuration(dictionary, name)
	if type(clipDuration) ~= 'number' or clipDuration ~= clipDuration or clipDuration <= 0 or clipDuration == math.huge then return nil end
	options = options or {}
	if options.interruptGetUp and type(IsPedGettingUp)=='function'and yes(IsPedGettingUp(self.ped))and not yes(IsPedRagdoll(self.ped))then
		ClearPedTasksImmediately(self.ped)
	end
	local duration = math.max(100, clipDuration * 1000 * (1.0 - (phase or 0.0)))
	if options.duration then duration = math.min(duration, options.duration) end
	local taskDuration = options.duration and duration or -1
	local blendIn, blendOut, flags = options.blendIn or 3.0, options.blendOut or 3.0, options.flags or 2
	self.animation = {dictionary=dictionary, name=name, phase=phase, options=options, startedAt=GetGameTimer()}
	if phase ~= nil then
		local position = GetEntityCoords(self.ped)
		TaskPlayAnimAdvanced(self.ped, dictionary, name, position.x, position.y, position.z,
			0.0, 0.0, GetEntityHeading(self.ped), blendIn, blendOut, taskDuration, flags, phase, false, false)
	else
		TaskPlayAnim(self.ped, dictionary, name, blendIn, -blendOut, taskDuration, flags, 0.0, false, false, false)
	end
	return duration
end
function Animations.stopAll()
	if stopping then return end
	stopping = true
	local pending = {}
	for _, scope in pairs(owners) do pending[#pending + 1] = scope end
	for _, scope in ipairs(pending) do scope:release() end
	stopping = false
end
AddEventHandler('volia:player:character:loading', Animations.stopAll)
AddEventHandler('onClientResourceStop', function(resource)
	if resource == GetCurrentResourceName() then stopped = true; Animations.stopAll() end
end)
