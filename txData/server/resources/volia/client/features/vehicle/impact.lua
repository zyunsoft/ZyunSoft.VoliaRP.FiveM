-- GTA's native ejection is enabled server-wide; handle severe impacts with
-- scenery as well. Each client only acts on its own unbelted occupant.
local Seatbelt = Volia.Vehicle.Seatbelt
local previous
local pendingImpact
local sampleWindow = 250
local minimumSpeed = 13.9 -- 50 km/h
local minimumLoss = 8.0
local function yes(value) return value == true or value == 1 end

local function eject(ped, vehicle, velocity, exit)
	SetEntityCoords(ped, exit.x, exit.y, exit.z, false, false, false, false)
	SetPedToRagdoll(ped, 1500, 2000, 0, false, false, false)
	SetEntityVelocity(ped, velocity.x * 0.65, velocity.y * 0.65, math.max(1.5, velocity.z * 0.65))
end

local function startEjection(ped, vehicle, velocity)
	if pendingImpact then return end
	local token = {}
	pendingImpact = token
	local origin = GetEntityCoords(ped)
	local localPos = GetOffsetFromEntityGivenWorldCoords(vehicle, origin.x, origin.y, origin.z)
	local minimum, maximum = GetModelDimensions(GetEntityModel(vehicle))
	local side = math.max(minimum.x + 0.2, math.min(maximum.x - 0.2, localPos.x))
	local height = math.max(0.6, localPos.z)
	local candidates = {
		GetOffsetFromEntityInWorldCoords(vehicle, side, maximum.y + 0.4, height),
		GetOffsetFromEntityInWorldCoords(vehicle, minimum.x - 0.5, localPos.y, height),
		GetOffsetFromEntityInWorldCoords(vehicle, maximum.x + 0.5, localPos.y, height),
	}
	local function valid()
		if not (pendingImpact == token and Volia.UI.isScreenActive('game') and PlayerPedId() == ped
			and DoesEntityExist(vehicle) and GetVehiclePedIsIn(ped, false) == vehicle
			and Seatbelt.state(ped, vehicle) == false and yes(CanPedRagdoll(ped))) then return false end
		local current = GetEntityCoords(ped)
		return (current.x-origin.x)^2 + (current.y-origin.y)^2 + (current.z-origin.z)^2 <= 0.0625
	end
	CreateThread(function()
		for index, exit in ipairs(candidates) do
			if not valid() then break end
			-- Sweep a body-sized path through world, vehicles and objects; ignore this vehicle.
			local probe = StartShapeTestCapsule(origin.x, origin.y, origin.z, exit.x, exit.y, exit.z, 0.3, 19, vehicle, 4)
			local started = GetGameTimer()
			local status, hit = GetShapeTestResult(probe)
			while status == 1 and valid() and (GetGameTimer()-started) % 4294967296 < 200 do
				Wait(0)
				status, hit = GetShapeTestResult(probe)
			end
			if status == 2 and not yes(hit) and valid() then
				-- Teleport, ragdoll and transfer momentum in the same frame.
				local impulse = velocity
				if index > 1 then
					-- Do not propel the ped back into the wall blocking the windscreen.
					local dx, dy = exit.x-origin.x, exit.y-origin.y
					local distance = math.sqrt(dx*dx + dy*dy)
					if distance < 0.01 then break end
					local magnitude = math.min(10, math.sqrt(velocity.x^2 + velocity.y^2) * 0.55)
					impulse = {x=dx/distance*magnitude,y=dy/distance*magnitude,z=velocity.z}
				end
				eject(ped, vehicle, impulse, exit)
				break
			end
		end
		if pendingImpact == token then pendingImpact = nil end
	end)
end

CreateThread(function()
	while true do
		local active = Volia.UI.isScreenActive('game')
		local ped = active and PlayerPedId() or 0
		local vehicle = ped ~= 0 and GetVehiclePedIsIn(ped, false) or 0
		local unbelted = vehicle ~= 0 and Seatbelt.state(ped, vehicle) == false
		if unbelted then
			local now = GetGameTimer()
			local velocity = GetEntityVelocity(vehicle)
			local forward = GetEntityForwardVector(vehicle)
			local speed = velocity.x * forward.x + velocity.y * forward.y + velocity.z * forward.z
			if previous and previous.ped == ped and previous.vehicle == vehicle
				and (now - previous.at) % 4294967296 <= sampleWindow
				and previous.speed >= minimumSpeed and previous.speed - speed >= minimumLoss
				and speed <= previous.speed * 0.55 and yes(HasEntityCollidedWithAnything(vehicle)) then
				local impactVelocity = previous.velocity
				previous = nil
				-- The native may already have ejected this ped in the same frame.
				if GetVehiclePedIsIn(ped, false) == vehicle and Seatbelt.state(ped, vehicle) == false then
					startEjection(ped, vehicle, impactVelocity)
				end
			elseif not previous or previous.ped ~= ped or previous.vehicle ~= vehicle
				or (now - previous.at) % 4294967296 > sampleWindow or speed > previous.speed then
				previous = {ped=ped, vehicle=vehicle, at=now, speed=speed,
					velocity={x=velocity.x,y=velocity.y,z=velocity.z}}
			end
			Wait(0)
		else
			previous = nil
			Wait(vehicle ~= 0 and 50 or 250)
		end
	end
end)
