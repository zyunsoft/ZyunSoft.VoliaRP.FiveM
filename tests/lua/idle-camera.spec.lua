local Runtime = dofile('tests/lua/runtime.lua')
local r = Runtime.new()
local e = r.env
e.GetCurrentResourceName = function() return 'volia-assets' end
local onFoot, vehicleCameraDisabled, resets, vehicleResets = nil, nil, 0, 0
e.DisableIdleCamera = function(value) onFoot = value end
e.DisableVehiclePassengerIdleCamera = function(value) vehicleCameraDisabled = value end
e.InvalidateIdleCam = function() resets = resets + 1 end
e.InvalidateVehicleIdleCam = function() vehicleResets = vehicleResets + 1 end
assert(loadfile('txData/server/resources/volia-assets/client/features/interface/idle-camera.lua', 't', e))()
assert(onFoot == true and vehicleCameraDisabled == false, 'Manual vehicle camera remains available')
r.advance(1)
assert(resets == 1 and vehicleResets == 1, 'Both idle timers are reset at startup')
r.advance(2999)
assert(resets == 4 and vehicleResets == 4, 'Both idle timers are reset once per second')
r.emit('onClientResourceStop', 0, 'other-resource')
r.advance(1000)
assert(resets == 5 and vehicleResets == 5, 'Stopping another resource leaves the camera policy running')
r.emit('onClientResourceStop', 0, 'volia-assets')
r.advance(2000)
assert(resets == 5 and vehicleResets == 5, 'Stopping the owning resource ends the timer')
print('PASS: idle camera timer, manual vehicle camera and resource lifecycle')
