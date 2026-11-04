Volia = Volia or {}
Volia.Vehicle = Volia.Vehicle or {}

-- Controls are GTA actions, not physical key bindings.
Volia.Vehicle.Controls = {
	context = 51,
	radioWheel = 85,
	radioNext = 81,
	radioPrevious = 82,
	horn = 86,
	cinematicSlowmo = 7,
	cinematicCamera = 80,
	weaponWheel = 37,
}
Volia.Vehicle.engineHoldMilliseconds = 1000
Volia.Vehicle.actionCooldownMilliseconds = 1000
Volia.Vehicle.actionCooldownKey = 'vehicle:actions'
Volia.Vehicle.Doors = {reachDistance=1.4,reachHeight=1.8,interactionMovement=2.0,timeoutMs=15000,motionTimeoutMs=6000}
Volia.Vehicle.entryPathTimeoutMilliseconds = 5000
Volia.Vehicle.entryFallbackTimeoutMilliseconds = 1000
Volia.Vehicle.seatMenuHoldMilliseconds = 450
Volia.Vehicle.entryControl = 23 -- Стандартна GTA дія входу в транспорт (F).
-- Recover onto supported ground; body tilt alone is not proof of wheel contact.
Volia.Vehicle.flipEligibilityThreshold = 0.75
Volia.Vehicle.flipMaximumSubmergedLevel = 0.5
Volia.Vehicle.flipDurationMilliseconds = 3000
Volia.Vehicle.flipPlacementTimeoutMilliseconds = 7000
Volia.Vehicle.flipPlacementWorkMilliseconds = 5000
Volia.Vehicle.flipPlacementSettleMilliseconds = 750
Volia.Vehicle.flipPlacementSearchRadius = 60
Volia.Vehicle.flipPlacementMaximumHeightDifference = 25.0
-- Wheel contact belongs to client physics. Unknown contact never means unsupported.
function Volia.Vehicle.needsFlip(upright, automobile, onAllWheels)
	return type(upright)=='number' and upright==upright and upright>=-1 and upright<=1
		and (upright<Volia.Vehicle.flipEligibilityThreshold or (automobile==true and onAllWheels==false))
end
-- Native lock state is shared by the server and the current physics owner.
-- Unknown state cannot authorize moving a locked vehicle.
function Volia.Vehicle.isUnlocked(vehicle)
	local ok, status = pcall(GetVehicleDoorLockStatus, vehicle)
	return ok and (status == 0 or status == 1)
end

Volia.Vehicle.pushSpeed = 4.8
Volia.Vehicle.pushSprintSpeed = 7.2
Volia.Vehicle.pushAcceleration = 2.5
Volia.Vehicle.pushSprintAcceleration = 5.0
Volia.Vehicle.pushSteeringAngle = 18.0
Volia.Vehicle.pushSteeringRate = 1.25
Volia.Vehicle.pushTurnRate = 14.0

-- One activation per uninterrupted press; callers reset on context change.
local Hold = {}
Volia.Vehicle.Hold = Hold
function Hold.new(threshold)
	assert(type(threshold) == 'number' and threshold > 0)
	return { threshold = threshold, started = nil, fired = false }
end
function Hold.reset(state)
	state.started, state.fired = nil, false
end
function Hold.update(state, pressed, now)
	if not pressed then Hold.reset(state); return false, 0 end
	if state.started == nil then state.started = now end
	local elapsed = now - state.started
	if elapsed < 0 then elapsed = elapsed + 4294967296 end
	local progress = math.min(1, math.max(0, elapsed / state.threshold))
	if progress >= 1 and not state.fired then state.fired = true; return true, progress end
	return false, progress
end

-- World-space speed loss over a short crash window (metres/second).
Volia.Vehicle.Windscreen = {
	minimumSpeed = 60.0 / 3.6,
	minimumSpeedLoss = 8.0,
	minimumLossRatio = 0.35,
	sampleWindow = 180,
	velocityRetention = 0.85,
	vehicleClearanceMilliseconds = 400,
}
