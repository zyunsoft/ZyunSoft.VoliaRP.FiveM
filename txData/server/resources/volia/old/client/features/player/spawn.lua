Volia = Volia or {}
Volia.Player = Volia.Player or {}

local PlayerCharacter = Volia.Player.Character or {}
Volia.Player.Character = PlayerCharacter
local pendingSpawn

local characterModels = {
	[1] = 'mp_m_freemode_01',
	[2] = 'mp_f_freemode_01',
}

AddEventHandler('playerSpawned', function()
	if pendingSpawn ~= nil then
		pendingSpawn.completed = true
	end
end)

local function getModelName(gender)
	return characterModels[tonumber(gender) or 0]
end

---@param gender number
---@param isCurrent fun(): boolean
---@return boolean
function PlayerCharacter.applyModel(gender, isCurrent)
	if not isCurrent() then return false end
	local modelName = getModelName(gender)
	if modelName == nil then return false end

	local modelHash = GetHashKey(modelName)
	if GetEntityModel(PlayerPedId()) == modelHash then return true end
	if not IsModelInCdimage(modelHash) or not IsModelValid(modelHash) then return false end

	RequestModel(modelHash)
	local deadline = GetGameTimer() + 10000
	while not HasModelLoaded(modelHash) and isCurrent() and GetGameTimer() < deadline do
		Wait(0)
	end
	if not isCurrent() or not HasModelLoaded(modelHash) then
		SetModelAsNoLongerNeeded(modelHash)
		return false
	end

	SetPlayerModel(PlayerId(), modelHash)
	SetModelAsNoLongerNeeded(modelHash)
	SetPedDefaultComponentVariation(PlayerPedId())
	return GetEntityModel(PlayerPedId()) == modelHash
end

---@param position table
---@param gender number
---@param isCurrent fun(): boolean
---@return boolean
function PlayerCharacter.spawnAt(position, gender, isCurrent)
	if not isCurrent()
		or type(position) ~= 'table'
		or type(position.x) ~= 'number'
		or type(position.y) ~= 'number'
		or type(position.z) ~= 'number'
		or type(position.heading) ~= 'number' then
		return false
	end

	local modelName = getModelName(gender)
	if modelName == nil then return false end
	local modelHash = GetHashKey(modelName)
	if not IsModelInCdimage(modelHash) or not IsModelValid(modelHash) then return false end

	local spawnAttempt = {}
	pendingSpawn = spawnAttempt
	local spawnManagerState = GetResourceState('spawnmanager')
	if spawnManagerState ~= 'started' then
		local resourceDeadline = GetGameTimer() + 10000
		while GetResourceState('spawnmanager') ~= 'started'
			and isCurrent()
			and GetGameTimer() < resourceDeadline do
			Wait(100)
		end
	end

	if not isCurrent() or GetResourceState('spawnmanager') ~= 'started' then
		if pendingSpawn == spawnAttempt then pendingSpawn = nil end
		return false
	end

	-- Після restart volia spawnmanager може зберегти lock попереднього спавну.
	-- Скидаємо тільки його внутрішній стан, сам спавн далі виконує spawnPlayer.
	pcall(function()
		exports.spawnmanager:forceRespawn()
	end)
	Wait(0)

	local success, errorMessage = pcall(function()
		exports.spawnmanager:spawnPlayer({
			x = position.x,
			y = position.y,
			z = position.z,
			heading = position.heading,
			model = modelHash,
			skipFade = false,
		})
	end)
	if not success then
		if pendingSpawn == spawnAttempt then pendingSpawn = nil end
		print(('[volia] Не вдалося заспавнити персонажа: %s'):format(tostring(errorMessage)))
		return false
	end

	local deadline = GetGameTimer() + 10000
	while not spawnAttempt.completed and isCurrent() and GetGameTimer() < deadline do
		Wait(100)
	end
	if pendingSpawn == spawnAttempt then pendingSpawn = nil end
	if not spawnAttempt.completed then
		print('[volia] spawnmanager не підтвердив спавн персонажа протягом 10 секунд.')
	end
	return spawnAttempt.completed == true and isCurrent()
end

---@param position table
---@param isCurrent fun(): boolean
---@return boolean
function PlayerCharacter.moveTo(position, isCurrent)
	if not isCurrent()
		or type(position) ~= 'table'
		or type(position.x) ~= 'number'
		or type(position.y) ~= 'number'
		or type(position.z) ~= 'number'
		or type(position.heading) ~= 'number' then
		return false
	end

	local playerPed = PlayerPedId()
	RequestCollisionAtCoord(position.x, position.y, position.z)
	SetEntityCoordsNoOffset(playerPed, position.x, position.y, position.z, false, false, false)
	SetEntityHeading(playerPed, position.heading)

	local deadline = GetGameTimer() + 10000
	while isCurrent() and GetGameTimer() < deadline do
		RequestCollisionAtCoord(position.x, position.y, position.z)
		if HasCollisionLoadedAroundEntity(playerPed) then
			SetEntityCoordsNoOffset(playerPed, position.x, position.y, position.z, false, false, false)
			SetEntityHeading(playerPed, position.heading)
			return true
		end
		Wait(0)
	end

	return false
end

AddEventHandler('onClientResourceStart', function(resourceName)
	if resourceName ~= GetCurrentResourceName() then return end
	exports.spawnmanager:setAutoSpawn(false)
end)
