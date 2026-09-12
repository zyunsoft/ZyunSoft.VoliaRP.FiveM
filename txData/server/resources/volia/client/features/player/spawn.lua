Volia = Volia or {}
Volia.Player = Volia.Player or {}

local PlayerSpawn = Volia.Player.Spawn or {}
Volia.Player.Spawn = PlayerSpawn

local airportSpawn = vector4(-1037.71, -2737.46, 20.17, 329.0)
local initialPedModel = 'a_c_rabbit_01'
local initialPedModelHash = GetHashKey(initialPedModel)

local function isPopulationEntity(entity)
	local populationType = GetEntityPopulationType(entity)
	return populationType >= 1 and populationType <= 5
end

local function getNearbyPopulation()
	local playerPed = PlayerPedId()
	local playerCoords = GetEntityCoords(playerPed)
	local peds = 0
	local populationPeds = 0
	local vehicles = 0
	local populationVehicles = 0

	for _, ped in ipairs(GetGamePool('CPed')) do
		if ped ~= playerPed
			and DoesEntityExist(ped)
			and not IsPedAPlayer(ped)
			and #(GetEntityCoords(ped) - playerCoords) <= 150.0 then
			peds = peds + 1
			if isPopulationEntity(ped) then populationPeds = populationPeds + 1 end
		end
	end

	for _, vehicle in ipairs(GetGamePool('CVehicle')) do
		if DoesEntityExist(vehicle)
			and #(GetEntityCoords(vehicle) - playerCoords) <= 150.0 then
			vehicles = vehicles + 1
			if isPopulationEntity(vehicle) then populationVehicles = populationVehicles + 1 end
		end
	end

	return peds, populationPeds, vehicles, populationVehicles
end

---@param isCurrent fun(): boolean
---@return boolean
function PlayerSpawn.applyInitialModel(isCurrent)
	if not isCurrent() then return false end
	if GetEntityModel(PlayerPedId()) == initialPedModelHash then return true end
	if not IsModelInCdimage(initialPedModelHash) or not IsModelValid(initialPedModelHash) then return false end

	RequestModel(initialPedModelHash)
	local deadline = GetGameTimer() + 5000
	while not HasModelLoaded(initialPedModelHash) and isCurrent() and GetGameTimer() < deadline do
		Wait(0)
	end
	if not isCurrent() or not HasModelLoaded(initialPedModelHash) then
		SetModelAsNoLongerNeeded(initialPedModelHash)
		return false
	end

	SetPlayerModel(PlayerId(), initialPedModelHash)
	SetModelAsNoLongerNeeded(initialPedModelHash)
	return GetEntityModel(PlayerPedId()) == initialPedModelHash
end

local function resetPlayerPed()
	local playerId = PlayerId()
	local playerPed = PlayerPedId()

	SetEntityHealth(playerPed, GetEntityMaxHealth(playerPed))
	SetPedArmour(playerPed, 0)
	ClearPedBloodDamage(playerPed)
	ResetPedVisibleDamage(playerPed)
	ClearPedLastWeaponDamage(playerPed)
	ClearPlayerWantedLevel(playerId)
	SetPlayerWantedLevel(playerId, 0, false)
	SetPlayerWantedLevelNow(playerId, false)
end

-- Одна спроба спавну; повторенням і скасуванням керує поточний сценарій.
-- Завершення прив'язане до callback конкретного spawnPlayer, не до чужого playerSpawned.
---@param isCurrent fun(): boolean
---@return boolean
function PlayerSpawn.startAirport(isCurrent)
	if not isCurrent() then return false end
	local accepting = true
	local spawned = false
	local success, errorMessage = pcall(function()
		exports.spawnmanager:spawnPlayer({
			x = airportSpawn.x,
			y = airportSpawn.y,
			z = airportSpawn.z,
			heading = airportSpawn.w,
			skipFade = false,
		}, function()
			if accepting and isCurrent() then spawned = true end
		end)
	end)
	if not success then
		accepting = false
		print(('[volia] Не вдалося запустити спавн: %s'):format(tostring(errorMessage)))
		return false
	end

	local deadline = GetGameTimer() + 10000
	while not spawned and isCurrent() and GetGameTimer() < deadline do
		Wait(100)
	end
	accepting = false
	if not spawned or not isCurrent() then return false end

	resetPlayerPed()
	ShutdownLoadingScreenNui()
	return true
end

function PlayerSpawn.reportInitialState(ticket)
	SetTimeout(2000, function()
		local playerPed = PlayerPedId()
		local peds, populationPeds, vehicles, populationVehicles = getNearbyPopulation()
		TriggerServerEvent(
			'volia:player:initial:spawned',
			ticket,
			{
				nearbyPeds = peds,
				populationPeds = populationPeds,
				nearbyVehicles = vehicles,
				populationVehicles = populationVehicles,
			})
	end)
end

AddEventHandler('onClientResourceStart', function(resourceName)
	if resourceName ~= GetCurrentResourceName() then return end
	exports.spawnmanager:setAutoSpawn(false)
end)
