local airportSpawn = vector4(-1037.71, -2737.46, 20.17, 329.0)
local currentResourceName = GetCurrentResourceName()

local function spawnAtAirport()
	exports.spawnmanager:spawnPlayer({
		x = airportSpawn.x,
		y = airportSpawn.y,
		z = airportSpawn.z,
		heading = airportSpawn.w,
		skipFade = false,
	})
end

AddEventHandler('onClientResourceStart', function(resourceName)
	if resourceName ~= currentResourceName then
		return
	end

	exports.spawnmanager:setAutoSpawnCallback(spawnAtAirport)
end)

RegisterNetEvent('volia:player:joined', function()
	exports.spawnmanager:forceRespawn()
end)

AddEventHandler('playerSpawned', function()
	ShutdownLoadingScreenNui()
end)
