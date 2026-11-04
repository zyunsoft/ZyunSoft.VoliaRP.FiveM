-- Єдиний цикл vehicle HUD: лише клієнтські дані, без server events.
local Hud = Volia.VehicleHud
local stopped, lastVehicle, smoothed, lastTime, shownSpeed, lastSignature = false, 0, nil, nil, nil, nil
local force = true
local function publish(payload)
	local signature = 'hidden'
	if payload.visible then
		local status = payload.status
		signature = ('%d:%s:%s:%s:%s:%s:%s:%s:%.1f:%.1f:%s:%s:%s'):format(
			payload.speed, payload.gear, tostring(status.engine), tostring(status.seatbelt), tostring(status.locks), tostring(status.fuel),
			tostring(status.turnLeft), tostring(status.turnRight),
			payload.fuel.current, payload.fuel.capacity, tostring(payload.previousGear), tostring(payload.nextGear), tostring(status.seatbeltSupported)
		)
        signature = signature .. ':' .. payload.engineKey
		local debuff=payload.speedDebuff
		signature=signature..':'..(debuff and (debuff.percent..':'..debuff.limitKmh) or 'none')
	end
	if force or signature ~= lastSignature then
		Volia.UI.send({ type = 'ui:vehicle-hud', payload = payload })
		lastSignature, force = signature, false
	end
end
local function reset()
	lastVehicle, smoothed, lastTime, shownSpeed = 0, nil, nil, nil
end
AddEventHandler('volia:player:character:loading', function() reset(); publish({visible=false}) end)
AddEventHandler('volia:ui:ready', function() force = true end)
AddEventHandler('onClientResourceStop', function(resource)
	if resource ~= GetCurrentResourceName() then return end
	publish({ visible = false })
	stopped = true
	reset()
end)

CreateThread(function()
	while not stopped do
		local active = Volia.UI.isScreenActive('game') and Volia.UI.isGameplayHudVisible()
		local ped = PlayerPedId()
		local vehicle = active and GetVehiclePedIsIn(ped, false) or 0
		local isDriver = vehicle ~= 0 and GetPedInVehicleSeat(vehicle, -1) == ped
		if isDriver and DoesEntityExist(vehicle) then
			local sample, now = Hud.sample(vehicle), GetGameTimer()
			if vehicle ~= lastVehicle or smoothed == nil then
				smoothed, shownSpeed = sample.speed, math.floor(sample.speed + 0.5)
			else
				local dt = math.min(250, Volia.Clock.elapsed(lastTime,now))
				smoothed = smoothed + (sample.speed - smoothed) * (1 - math.exp(-dt / 90))
				-- Невеликий гістерезис прибирає мерехтіння на межі двох цілих значень.
				if math.abs(smoothed - shownSpeed) >= 0.65 then shownSpeed = math.floor(smoothed + 0.5) end
				if sample.speed < 0.5 and smoothed < 0.5 then shownSpeed = 0 end
			end
			lastVehicle, lastTime = vehicle, now
			publish({ visible = true, speed = shownSpeed, gear = sample.gear, previousGear = sample.previousGear, nextGear = sample.nextGear, status = sample.status, engineKey = sample.engineKey, fuel = sample.fuel, speedDebuff=sample.speedDebuff })
			Wait(50)
		else
			reset()
			publish({ visible = false })
			Wait(active and 250 or 500)
		end
	end
end)
