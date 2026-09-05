Volia = Volia or {}
Volia.Player = Volia.Player or {}

local PlayerSpawn = Volia.Player.Spawn or {}
Volia.Player.Spawn = PlayerSpawn

local airportSpawn = vector4(-1037.71, -2737.46, 20.17, 329.0)
local initialPedModel = 'a_c_rabbit_01'
local initialPedModelHash = GetHashKey(initialPedModel)
local activeSpawnAttempt
local nextSpawnAttempt = 0
local spawnQueued = false
local spawnInProgress = false

---@return boolean
function PlayerSpawn.applyInitialModel()
	if GetEntityModel(PlayerPedId()) == initialPedModelHash then
		return true
	end

	if not IsModelInCdimage(initialPedModelHash)
		or not IsModelValid(initialPedModelHash) then
		return false
	end

	RequestModel(initialPedModelHash)
	local deadline = GetGameTimer() + 5000
	while not HasModelLoaded(initialPedModelHash)
		and GetGameTimer() < deadline do
		Wait(0)
	end

	if not HasModelLoaded(initialPedModelHash) then
		return false
	end

	SetPlayerModel(PlayerId(), initialPedModelHash)
	SetModelAsNoLongerNeeded(initialPedModelHash)
	return GetEntityModel(PlayerPedId()) == initialPedModelHash
end

function PlayerSpawn.startAirport()
	if spawnInProgress then
		spawnQueued = true
		return
	end

	nextSpawnAttempt = nextSpawnAttempt + 1
	local currentAttempt = nextSpawnAttempt
	activeSpawnAttempt = currentAttempt
	spawnQueued = false
	spawnInProgress = true

	exports.spawnmanager:spawnPlayer({
		x = airportSpawn.x,
		y = airportSpawn.y,
		z = airportSpawn.z,
		heading = airportSpawn.w,
		skipFade = false,
	})

	CreateThread(function()
		local deadline = GetGameTimer() + 10000
		while activeSpawnAttempt == currentAttempt
			and GetGameTimer() < deadline do
			Wait(100)
		end

		if activeSpawnAttempt ~= currentAttempt then
			return
		end

		activeSpawnAttempt = nil
		spawnInProgress = false
		PlayerSpawn.startAirport()
	end)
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

AddEventHandler('playerSpawned', function()
	if activeSpawnAttempt == nil then
		ShutdownLoadingScreenNui()
		return
	end

	activeSpawnAttempt = nil
	spawnInProgress = false
	resetPlayerPed()
	ShutdownLoadingScreenNui()

	if spawnQueued then
		spawnQueued = false
		CreateThread(function()
			Wait(0)
			PlayerSpawn.startAirport()
		end)
	end
end)

AddEventHandler('onClientResourceStart', function(resourceName)
	if resourceName ~= GetCurrentResourceName() then
		return
	end

	exports.spawnmanager:setAutoSpawn(false)
end)
