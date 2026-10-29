Volia = Volia or {}
Volia.Player = Volia.Player or {}
local SpawnSurface = {}
Volia.Player.SpawnSurface = SpawnSurface

local searchTimeoutMs = 5000
local focusStep = 250.0
local minimumFocusZ = -1000.0

local function setPosition(ped, x, y, z)
	SetEntityCoords(ped, x, y, z, false, false, false, false)
	SetEntityVelocity(ped, 0.0, 0.0, 0.0)
end

local function setWaterPosition(ped, x, y, z)
	ClearPedTasksImmediately(ped)
	SetEntityCoordsNoOffset(ped, x, y, z, true, true, true)
	SetEntityVelocity(ped, 0.0, 0.0, 0.0)
end

local function getKnownWaterSurfaceZ(x, y, originZ)
	if type(GetWaterQuadAtCoords) ~= 'function' then
		return nil
	end
	local waterQuad = GetWaterQuadAtCoords(x, y)
	if type(waterQuad) ~= 'number' or waterQuad < 0 then
		return nil
	end

	local waterSurfaces = Volia.World ~= nil and Volia.World.WaterSurfaces or nil
	if type(waterSurfaces) ~= 'table' then
		return nil
	end

	local nearestSurfaceZ
	for _, water in ipairs(waterSurfaces) do
		if
			type(water) == 'table'
			and x >= water[1]
			and x <= water[2]
			and y >= water[3]
			and y <= water[4]
			and type(water[5]) == 'number'
			and water[5] <= originZ
			and (nearestSurfaceZ == nil or water[5] > nearestSurfaceZ)
		then
			nearestSurfaceZ = water[5]
		end
	end

	return nearestSurfaceZ
end

-- Знаходить найближчу вертикальну поверхню на місці спавну, не зміщуючи персонажа по горизонталі.
function SpawnSurface.place(ped, isCurrent)
	local origin = GetEntityCoords(ped)
	local deadlineStartedAt = GetGameTimer()
	local deadlineDuration = searchTimeoutMs
	local knownWaterSurfaceZ = getKnownWaterSurfaceZ(origin.x, origin.y, origin.z)
	local focusZ
	local scanZ = origin.z
	local groundMisses = 0
	local focused = false

	local function focus(z)
		if focusZ ~= nil and math.abs(focusZ - z) < 1.0 then
			return
		end
		focusZ = z
		focused = true
		RequestCollisionAtCoord(origin.x, origin.y, z)
		SetFocusPosAndVel(origin.x, origin.y, z, 0.0, 0.0, 0.0)
	end

	local function resolve()
		focus(origin.z + 0.5)

		while isCurrent() and Volia.Clock.elapsed(deadlineStartedAt) < deadlineDuration do
			local hasWater, detectedWaterZ = GetWaterHeight(origin.x, origin.y, origin.z)
			local waterZ = hasWater and detectedWaterZ or knownWaterSurfaceZ
			if hasWater and IsEntityInWater(ped) then
				setWaterPosition(ped, origin.x, origin.y, waterZ)
				return true
			end

			local hasGround, groundZ = GetGroundZFor_3dCoord(origin.x, origin.y, origin.z + 0.1, false)
			if hasGround and groundZ <= origin.z then
				focus(groundZ)
			end

			local probe =
				StartShapeTestLosProbe(origin.x, origin.y, origin.z, origin.x, origin.y, math.min(minimumFocusZ, origin.z - 10000.0), 17, ped, 7)
			local status, hit, point, normal
			repeat
				status, hit, point, normal = GetShapeTestResult(probe)
				if status ~= 1 then
					break
				end
				Wait(0)
			until not isCurrent() or Volia.Clock.elapsed(deadlineStartedAt) >= deadlineDuration

			if not isCurrent() then
				return false
			end
			if status == 2 and hit and normal.z >= 0.5 and point.z <= origin.z then
				if waterZ ~= nil and waterZ <= origin.z and waterZ >= point.z then
					setWaterPosition(ped, origin.x, origin.y, waterZ)
					return true
				end

				setPosition(ped, origin.x, origin.y, point.z)
				return true
			end

			if waterZ ~= nil and waterZ <= origin.z then
				if hasGround and groundZ <= waterZ then
					setWaterPosition(ped, origin.x, origin.y, waterZ)
					return true
				end

				if hasGround and groundZ <= origin.z then
					-- Якщо вода перекрита мостом, зачекайте raycast і лише тоді скористайтеся земним рівнем.
					groundMisses = groundMisses + 1
					if groundMisses >= 2 then
						setPosition(ped, origin.x, origin.y, groundZ)
						return true
					end
				else
					-- Water detection does not prove that bridge collision above it has loaded.
					groundMisses = 0
					scanZ = math.max(minimumFocusZ, scanZ - focusStep)
					focus(scanZ)
				end
			elseif hasGround and groundZ <= origin.z then
				-- Дайте raycast час побачити міст або іншу локальну поверхню перед запасним запитом землі.
				groundMisses = groundMisses + 1
				if groundMisses >= 2 then
					setPosition(ped, origin.x, origin.y, groundZ)
					return true
				end
			else
				groundMisses = 0
				scanZ = math.max(minimumFocusZ, scanZ - focusStep)
				focus(scanZ)
			end

			Wait(150)
		end

		return false
	end

	local ok, result = pcall(resolve)
	if focused then
		ClearFocus()
	end
	if not ok then
		error(result)
	end
	return result
end
