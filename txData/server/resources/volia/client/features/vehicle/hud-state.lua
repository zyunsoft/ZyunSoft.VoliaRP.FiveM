-- Feature-owned перетворення native-даних; не змінює стан транспорту.
Volia.VehicleHud = {}
local Hud = Volia.VehicleHud
local noGearbox = { [13] = true, [14] = true, [15] = true, [16] = true, [21] = true }
local function finite(value)
	return type(value) == 'number' and value == value and value ~= math.huge and value ~= -math.huge
end

function Hud.speedKmh(metresPerSecond)
	return finite(metresPerSecond) and math.max(0, metresPerSecond * 3.6) or 0
end

function Hud.gear(nativeGear, forwardSpeed, speedKmh, vehicleClass)
	if noGearbox[vehicleClass] then return '—' end
	if speedKmh < 0.5 then return 'N' end
	if finite(forwardSpeed) and forwardSpeed < -0.15 then return 'R' end
	if not finite(nativeGear) or nativeGear < 0 or nativeGear > 20 or nativeGear % 1 ~= 0 then return '—' end
	return nativeGear == 0 and 'N' or tostring(nativeGear)
end

function Hud.adjacentGears(current, highGear)
	if current == '—' or not finite(highGear) or highGear < 1 or highGear > 20 or highGear % 1 ~= 0 then return nil, nil end
	if current == 'N' then return 'R', '1' end
	if current == 'R' then return nil, 'N' end
	local gear = tonumber(current)
	if not gear or gear < 1 or gear > highGear then return nil, nil end
	return gear == 1 and 'N' or tostring(gear - 1), gear < highGear and tostring(gear + 1) or nil
end

function Hud.placeholders()
	-- TODO(vehicle): замінити окремими джерелами станів, коли з'являться відповідні системи.
	return { seatbelt = true, locks = true, fuel = true }
end

function Hud.fuelPlaceholder()
	-- TODO(vehicle-fuel): під'єднати джерело поточного об'єму й місткості бака.
	return { current = 48, capacity = 65 }
end

function Hud.status(vehicle)
	local status = Hud.placeholders()
	local running = GetIsVehicleEngineRunning(vehicle)
	local indicators = GetVehicleIndicatorLights(vehicle)
	local belt = Volia.Vehicle and Volia.Vehicle.Seatbelt and Volia.Vehicle.Seatbelt.state(PlayerPedId(), vehicle)
	if Volia.Vehicle and Volia.Vehicle.Seatbelt then
		status.seatbelt = belt == true
		status.seatbeltSupported = belt ~= nil
	else
		status.seatbeltSupported = true
	end
	status.engine = running == true or running == 1
	if type(GetVehicleDoorLockStatus) == 'function' then status.locks = GetVehicleDoorLockStatus(vehicle) >= 2 end
	status.turnLeft = indicators == 1 or indicators == 3
	status.turnRight = indicators == 2 or indicators == 3
	return status
end

function Hud.sample(vehicle)
	local speed = Hud.speedKmh(GetEntitySpeed(vehicle))
	local gear = Hud.gear(GetVehicleCurrentGear(vehicle), GetEntitySpeedVector(vehicle, true).y, speed, GetVehicleClass(vehicle))
	local previousGear, nextGear = Hud.adjacentGears(gear, GetVehicleHighGear(vehicle))
	return {
		speed = speed,
		status = Hud.status(vehicle),
		fuel = Hud.fuelPlaceholder(),
		gear = gear,
		previousGear = previousGear,
		nextGear = nextGear,
	}
end
