Volia = Volia or {}
Volia.Player = Volia.Player or {}
local SpawnSurface = {}
Volia.Player.SpawnSurface = SpawnSurface

-- Завантажуємо й перевіряємо поверхню по вертикалі; не переміщуємо персонажа горизонтально для пошуку безпечного місця.
function SpawnSurface.place(ped, isCurrent)
	local origin = GetEntityCoords(ped)
	local deadline = GetGameTimer() + 5000
	local focused = false
	local scanZ = origin.z
	local function focus(z)
		RequestCollisionAtCoord(origin.x, origin.y, z)
		SetFocusPosAndVel(origin.x, origin.y, z, 0.0, 0.0, 0.0)
		focused = true
	end
	local function placeWater(waterZ)
		ClearPedTasksImmediately(ped)
		SetEntityCoordsNoOffset(ped, origin.x, origin.y, waterZ, true, true, true)
		SetEntityVelocity(ped, 0.0, 0.0, 0.0)
		return true
	end
	local function resolve()
		while isCurrent() and GetGameTimer() < deadline do
			local hasWater, waterZ = GetWaterHeight(origin.x, origin.y, origin.z)
			if hasWater and IsEntityInWater(ped) then return placeWater(waterZ) end
			local hasGround, groundZ = GetGroundZFor_3dCoord(origin.x, origin.y, origin.z + 0.1, false)
			if hasGround and groundZ <= origin.z then focus(groundZ) end
			local probe = StartShapeTestLosProbe(origin.x, origin.y, origin.z,
				origin.x, origin.y, math.min(-1000.0, origin.z - 10000.0), 17, ped, 7)
			local status, hit, point, normal
			repeat
				status, hit, point, normal = GetShapeTestResult(probe)
				if status ~= 1 then break end
				Wait(0)
			until not isCurrent() or GetGameTimer() >= deadline
			if not isCurrent() then return false end
			if status == 2 and hit and normal.z >= 0.5 and point.z <= origin.z then
				if hasWater and waterZ <= origin.z and waterZ >= point.z then return placeWater(waterZ) end
				ClearPedTasksImmediately(ped)
				SetEntityCoords(ped, origin.x, origin.y, point.z, false, false, false, false)
				SetEntityVelocity(ped, 0.0, 0.0, 0.0)
				return true
			end
			if hasWater and waterZ <= origin.z and hasGround and groundZ <= waterZ then return placeWater(waterZ) end
			if not hasGround or groundZ > origin.z then
				-- Для високої збереженої позиції земля може бути поза дальністю відображення. Зміщуємо область завантаження вниз до неї.
				scanZ = math.max(-1000.0, scanZ - 500.0)
				focus(scanZ)
				if scanZ == -1000.0 then scanZ = origin.z end
			end
			Wait(150)
		end
		return false
	end
	local ok, result = pcall(resolve)
	if focused then ClearFocus() end
	if not ok then error(result) end
	return result
end
