-- GTA's native ejection is enabled server-wide; handle severe impacts with
-- scenery as well. Each client only acts on its own unbelted occupant.
local Seatbelt = Volia.Vehicle.Seatbelt
local previous
local sampleWindow = 250
local minimumSpeed = 13.9 -- 50 km/h
local minimumLoss = 8.0
local function yes(value) return value == true or value == 1 end

local function eject(ped, vehicle, velocity)
	local coords = GetEntityCoords(ped)
	local localPos = GetOffsetFromEntityGivenWorldCoords(vehicle, coords.x, coords.y, coords.z)
	local minimum, maximum = GetModelDimensions(GetEntityModel(vehicle))
	local side = math.max(minimum.x + 0.2, math.min(maximum.x - 0.2, localPos.x))
	local exit = GetOffsetFromEntityInWorldCoords(vehicle, side, maximum.y + 0.4, math.max(0.6, localPos.z))
	SetEntityCoords(ped, exit.x, exit.y, exit.z, false, false, false, false)
	SetPedToRagdoll(ped, 1500, 2000, 0, false, false, false)
	SetEntityVelocity(ped, velocity.x * 0.65, velocity.y * 0.65, math.max(1.5, velocity.z * 0.65))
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
					eject(ped, vehicle, impactVelocity)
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
