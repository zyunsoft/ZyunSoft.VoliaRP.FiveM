-- Мінімальний планувальник FiveM для перевірок без запущеної гри.
local Runtime = dofile('tests/lua/runtime.lua')
local count = 0

local function test(name, callback)
	callback()
	count = count + 1
	print('OK: ' .. name)
end

local function spawnSurfaceRuntime(options)
	options = options or {}
	local runtime = Runtime.new()
	local env = runtime.env
	local originZ = options.originZ or 5.0
	local calls = { focus = {}, clearFocus = 0, collision = {}, coordinates = {}, waterCoordinates = {}, probes = {} }
	env.Volia.World = { WaterSurfaces = options.waterSurfaces or {} }
	env.GetEntityCoords = function() return { x = 120.0, y = 240.0, z = originZ } end
	env.GetWaterQuadAtCoords = function(x, y)
		assert(x == 120.0 and y == 240.0)
		return options.waterQuad or -1
	end
	env.RequestCollisionAtCoord = function(x, y, z)
		calls.collision[#calls.collision + 1] = { x = x, y = y, z = z }
	end
	env.SetFocusPosAndVel = function(x, y, z)
		calls.focus[#calls.focus + 1] = { x = x, y = y, z = z }
	end
	env.ClearFocus = function() calls.clearFocus = calls.clearFocus + 1 end
	env.GetWaterHeight = function() return options.waterLevel ~= nil, options.waterLevel or 0.0 end
	env.IsEntityInWater = function() return options.inWater == true end
	env.GetGroundZFor_3dCoord = function() return options.ground ~= nil, options.ground or 0.0 end
	env.StartShapeTestLosProbe = function(x1, y1, z1, x2, y2, z2, flags, ped)
		calls.probes[#calls.probes + 1] = { x1=x1, y1=y1, z1=z1, x2=x2, y2=y2, z2=z2, flags=flags, ped=ped }
		return #calls.probes
	end
	env.GetShapeTestResult = function()
		local point = options.shapeResult or { x = 120.0, y = 240.0, z = 0.0 }
		return 2, options.shapeResult ~= nil, point, { z = 1.0 }
	end
	env.ClearPedTasksImmediately = function() end
	env.SetEntityCoords = function(_, x, y, z, keepTasks, keepIK, doWarp, clearArea)
		calls.coordinates[#calls.coordinates + 1] = { x=x, y=y, z=z, clearArea=clearArea }
	end
	env.SetEntityCoordsNoOffset = function(_, x, y, z)
		calls.waterCoordinates[#calls.waterCoordinates + 1] = { x=x, y=y, z=z }
	end
	env.SetEntityVelocity = function() end
	runtime.load('client/features/player/spawn-surface.lua')
	return runtime, env.Volia.Player.SpawnSurface, calls
end

test('Raycast ставить персонажа на знайдену вертикальну поверхню', function()
	local runtime, surface, calls = spawnSurfaceRuntime({ originZ = 500.0, shapeResult = { x=120.0, y=240.0, z=4.25 } })
	local placed
	runtime.call(function() placed = surface.place(10, function() return true end) end)
	assert(placed == true and #calls.coordinates == 1)
	assert(calls.coordinates[1].x == 120.0 and calls.coordinates[1].y == 240.0 and calls.coordinates[1].z == 4.25)
	assert(calls.coordinates[1].clearArea == false)
	assert(calls.probes[1].x1 == calls.probes[1].x2 and calls.probes[1].y1 == calls.probes[1].y2)
	assert(calls.probes[1].z1 - calls.probes[1].z2 >= 10000 and calls.probes[1].flags == 17)
	assert(calls.clearFocus == 1)
end)

test('Персонаж у воді піднімається вертикально до поверхні без пошуку дна', function()
	local runtime, surface, calls = spawnSurfaceRuntime({ originZ = -20.0, waterLevel = 0.0, inWater = true })
	local placed
	runtime.call(function() placed = surface.place(10, function() return true end) end)
	assert(placed == true and #calls.waterCoordinates == 1 and #calls.probes == 0)
	assert(calls.waterCoordinates[1].x == 120.0 and calls.waterCoordinates[1].y == 240.0 and calls.waterCoordinates[1].z == 0.0)
	assert(calls.clearFocus == 1)
end)

test('Спавн над водою використовує її рівень, коли GetWaterHeight ще не бачить персонажа у воді', function()
	local runtime, surface, calls = spawnSurfaceRuntime({
		originZ = 100.0,
		waterQuad = 0,
		waterSurfaces = { { 100.0, 140.0, 220.0, 260.0, 0.0 } },
		ground = -20.0,
		shapeResult = { x = 120.0, y = 240.0, z = -20.0 },
	})
	local placed
	runtime.call(function() placed = surface.place(10, function() return true end) end)
	assert(placed == true and #calls.waterCoordinates == 1 and #calls.coordinates == 0)
	assert(calls.waterCoordinates[1].z == 0.0)
end)

test('Поверхня мосту над водою лишається точкою спавну', function()
	local runtime, surface, calls = spawnSurfaceRuntime({
		originZ = 100.0,
		waterQuad = 0,
		waterSurfaces = { { 100.0, 140.0, 220.0, 260.0, 0.0 } },
		ground = 8.0,
		shapeResult = { x = 120.0, y = 240.0, z = 8.0 },
	})
	local placed
	runtime.call(function() placed = surface.place(10, function() return true end) end)
	assert(placed == true and #calls.coordinates == 1 and #calls.waterCoordinates == 0)
	assert(calls.coordinates[1].z == 8.0)
end)

test('Спавн високо в повітрі завантажує область униз і знаходить землю', function()
	local runtime, surface, calls = spawnSurfaceRuntime({ originZ = 500.0, ground = 0.0 })
	local placed
	runtime.call(function() placed = surface.place(10, function() return true end) end)
	runtime.advance(200)
	assert(placed == true and #calls.coordinates == 1 and calls.coordinates[1].z == 0.0)
	assert(#calls.focus > 1 and calls.focus[1].z > calls.focus[2].z)
	assert(calls.clearFocus == 1)
end)

test('Невідома поверхня завершує пошук і звільняє потоковий фокус без переміщення', function()
	local runtime, surface, calls = spawnSurfaceRuntime()
	local placed
	runtime.call(function() placed = surface.place(10, function() return true end) end)
	runtime.advance(5100)
	assert(placed == false and #calls.coordinates == 0)
	assert(#calls.focus > 1 and calls.focus[#calls.focus].z < calls.focus[1].z)
	assert(calls.clearFocus == 1)
end)

test('Застарілий спавн скасовує пошук і звільняє потоковий фокус', function()
	local runtime, surface, calls = spawnSurfaceRuntime()
	local current, placed = true, nil
	runtime.call(function() placed = surface.place(10, function() return current end) end)
	current = false
	runtime.advance(200)
	assert(placed == false and calls.clearFocus == 1)
end)

print(('Успішно: %s перевірок'):format(count))
