DisableIdleCamera(true)
-- The FiveM toggle also blocks the vehicle cinematic camera context used manually.
DisableVehiclePassengerIdleCamera(false)

local running = true
CreateThread(function()
	while running do
		-- Keep both idle timers reset while allowing the standard vehicle cinematic control.
		InvalidateIdleCam()
		InvalidateVehicleIdleCam()
		Wait(1000)
	end
end)

AddEventHandler('onClientResourceStop', function(resource)
	if resource == GetCurrentResourceName() then running = false end
end)
