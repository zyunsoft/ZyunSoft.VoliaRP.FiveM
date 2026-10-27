Volia = Volia or {}
Volia.Vehicle = Volia.Vehicle or {}

-- Controls are GTA actions, not physical key bindings.
Volia.Vehicle.Controls = {
	context = 51,
	radioWheel = 85,
	horn = 86,
	cinematicSlowmo = 7,
	cinematicCamera = 80,
	weaponWheel = 37,
}
Volia.Vehicle.engineHoldMilliseconds = 1000
Volia.Vehicle.actionCooldownMilliseconds = 1000
Volia.Vehicle.actionCooldownKey = 'vehicle:actions'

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
