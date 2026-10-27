-- GTA's native ejection is enabled server-wide; handle severe impacts with
-- scenery as well. Each client only acts on its own unbelted occupant.
local Seatbelt = Volia.Vehicle.Seatbelt
local previous, lastSample, lastCollisionAt, pendingDeceleration
local pendingImpact
local sampleWindow = 250
local collisionWindow = 100
local minimumSpeed = 35.0 / 3.6 -- 35 km/h
local minimumLoss = 5.0 -- 18 km/h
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
	local function valid()
		return pendingImpact == token and Volia.UI.isScreenActive('game') and PlayerPedId() == ped
			and DoesEntityExist(vehicle) and GetVehiclePedIsIn(ped, false) == vehicle
			and Seatbelt.state(ped, vehicle) == false and yes(CanPedRagdoll(ped))
	end
	CreateThread(function()
		local index, retries, started = 1, 0, GetGameTimer()
		while index <= 3 and valid() and (GetGameTimer()-started) % 4294967296 < 600 do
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
			local exit = candidates[index]
			-- Sweep a body-sized path through world, vehicles and objects; ignore this vehicle.
			local probe = StartShapeTestCapsule(origin.x, origin.y, origin.z, exit.x, exit.y, exit.z, 0.3, 19, vehicle, 4)
			local probeStarted = GetGameTimer()
			local status, hit = GetShapeTestResult(probe)
			while status == 1 and valid() and (GetGameTimer()-probeStarted) % 4294967296 < 200 do
				Wait(0)
				status, hit = GetShapeTestResult(probe)
			end
			if not valid() then break end
			local current = GetEntityCoords(ped)
			local moved = (current.x-origin.x)^2 + (current.y-origin.y)^2 + (current.z-origin.z)^2 > 0.0625
			if moved then
				-- Never use an old sweep after movement; try the same exit again from the new position.
				retries = retries + 1
				if retries > 3 then break end
			elseif status == 2 and not yes(hit) then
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
			else
				index = index + 1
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
			if not previous or previous.ped ~= ped or previous.vehicle ~= vehicle then
				previous, lastSample, lastCollisionAt, pendingDeceleration = nil, nil, nil, nil
			elseif (now - previous.at) % 4294967296 > sampleWindow then
				-- Keep the immediately preceding frame when the peak ages out, avoiding a blind frame.
				previous = lastSample
			end
			local collided = yes(HasEntityCollidedWithAnything(vehicle))
			if collided then lastCollisionAt = now end
			if pendingDeceleration and (now - pendingDeceleration.at) % 4294967296 > collisionWindow then pendingDeceleration = nil end
			if previous and previous.speed >= minimumSpeed and previous.speed - speed >= minimumLoss
				and speed <= previous.speed * 0.55 and not pendingDeceleration then
				pendingDeceleration = {at=now, velocity=previous.velocity}
			end
			local recentCollision = lastCollisionAt and (now-lastCollisionAt) % 4294967296 <= collisionWindow
			if pendingDeceleration and recentCollision then
				local impactVelocity = pendingDeceleration.velocity
				previous, lastSample, lastCollisionAt, pendingDeceleration = nil, nil, nil, nil
				-- The native may already have ejected this ped in the same frame.
				if GetVehiclePedIsIn(ped, false) == vehicle and Seatbelt.state(ped, vehicle) == false then
					startEjection(ped, vehicle, impactVelocity)
				end
			else
				lastSample = {ped=ped, vehicle=vehicle, at=now, speed=speed,
					velocity={x=velocity.x,y=velocity.y,z=velocity.z}}
				if not previous or speed > previous.speed then previous = lastSample end
			end
			Wait(0)
		else
			previous, lastSample, lastCollisionAt, pendingDeceleration = nil, nil, nil, nil
			Wait(vehicle ~= 0 and 50 or 250)
		end
	end
end)
