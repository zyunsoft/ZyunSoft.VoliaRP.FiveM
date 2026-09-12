Volia = Volia or {}

local State = Volia.Player.State
local Dimensions = Volia.Dimensions or {}

Volia.Dimensions = Dimensions

local firstDynamicBucket = 1000
local nextBucket = firstDynamicBucket
local dimensionsByBucket = {}
local dimensionsByKey = {}
local dimensionRestoreHandlers = {}
local bucketPlayers = {}
local playerBuckets = {}
local releasedBuckets = {}
local usedBuckets = {}
local isRestoring = false
local playerAssignedHandlers = {}
local dimensionReleasedHandlers = {}
local numericBucket

---@alias DimensionType string
---@alias DimensionRestoreHandler fun(dimension: Dimension)

---@class Dimension
---@field type DimensionType
---@field key string|nil
---@field bucket integer
---@field autoRelease boolean

-- Bucket 0 є штатним основним світом FiveM і не належить менеджеру вимірів.
Dimensions.BaseBucket = 0

Dimensions.StateKey = {
	TARGET = 'dimension:target',
	MANAGED = 'dimension:managed',
	BUCKET = 'dimension:bucket',
	TYPE = 'dimension:type',
	KEY = 'dimension:key',
}

for _, key in pairs(Dimensions.StateKey) do
	State.registerKey(key)
end

local function playerKey(playerSource)
	return tostring(playerSource)
end

---@param playerSource number|string
---@return number|nil
local function normalizePlayerSource(playerSource)
	local normalizedPlayerSource = tonumber(playerSource)
	if normalizedPlayerSource == nil or normalizedPlayerSource <= 0 then
		return nil
	end

	return math.floor(normalizedPlayerSource)
end

---@param playerSource number|string
---@return boolean
local function playerExists(playerSource)
	local normalizedPlayerSource = normalizePlayerSource(playerSource)
	return normalizedPlayerSource ~= nil
		and GetPlayerName(normalizedPlayerSource) ~= nil
end

---@param playerSource number|string
---@return integer|nil
function Dimensions.getPlayerBucket(playerSource)
	local normalizedPlayerSource = normalizePlayerSource(playerSource)
	if normalizedPlayerSource == nil or not playerExists(normalizedPlayerSource) then
		return nil
	end

	return numericBucket(GetPlayerRoutingBucket(normalizedPlayerSource))
		or Dimensions.BaseBucket
end

---@return table<integer, number[]>
local function getPlayersByBucket()
	local playersByBucket = {}

	for _, rawPlayerSource in ipairs(GetPlayers()) do
		local playerSource = tonumber(rawPlayerSource)
		local bucket = playerSource ~= nil and Dimensions.getPlayerBucket(playerSource) or nil
		if bucket ~= nil then
			local players = playersByBucket[bucket]
			if players == nil then
				players = {}
				playersByBucket[bucket] = players
			end

			players[#players + 1] = playerSource
		end
	end

	return playersByBucket
end

---@param bucket integer|number|string
---@param eventName string
---@param payload any
---@return integer
function Dimensions.broadcastToBucket(bucket, eventName, payload)
	local normalizedBucket = numericBucket(bucket)
	if normalizedBucket == nil or type(eventName) ~= 'string' or eventName == '' then
		return 0
	end

	local players = getPlayersByBucket()[normalizedBucket] or {}
	for _, playerSource in ipairs(players) do
		TriggerClientEvent(eventName, playerSource, payload)
	end

	return #players
end

---@param eventName string
---@param payloadFactory fun(bucket: integer): any|nil
---@return integer
function Dimensions.broadcastToBuckets(eventName, payloadFactory)
	if type(eventName) ~= 'string'
		or eventName == ''
		or type(payloadFactory) ~= 'function' then
		return 0
	end

	local delivered = 0
	for bucket, players in pairs(getPlayersByBucket()) do
		local payload = payloadFactory(bucket)
		if payload ~= nil then
			for _, playerSource in ipairs(players) do
				TriggerClientEvent(eventName, playerSource, payload)
				delivered = delivered + 1
			end
		end
	end

	return delivered
end

---@param value number|string|nil
---@return integer|nil
numericBucket = function(value)
	local bucket = tonumber(value)
	if bucket == nil or bucket < Dimensions.BaseBucket or bucket % 1 ~= 0 then
		return nil
	end

	return math.floor(bucket)
end

---@param dimensionType string
---@param key string|number|nil
---@return string|nil
local function dimensionKey(dimensionType, key)
	if dimensionType == nil or dimensionType == '' or key == nil then
		return nil
	end

	return tostring(dimensionType) .. '\0' .. tostring(key)
end

---@param playerSource number
---@param managed boolean
---@param bucket integer
---@param dimensionType string|nil
---@param key string|nil
local function setDimensionMetadata(
	playerSource,
	managed,
	bucket,
	dimensionType,
	key)
	State.set(playerSource, Dimensions.StateKey.MANAGED, managed, false)
	State.set(playerSource, Dimensions.StateKey.BUCKET, bucket, false)
	State.set(playerSource, Dimensions.StateKey.TYPE, dimensionType, false)
	State.set(playerSource, Dimensions.StateKey.KEY, key, false)
end

local function releaseBucket(bucket)
	usedBuckets[bucket] = nil

	if bucket >= firstDynamicBucket then
		table.insert(releasedBuckets, bucket)
	end
end

-- Видалення мережевих сутностей може завершитися пізніше за DeleteEntity.
-- До підтвердження порожнього bucket його номер залишається зарезервованим.
local function cleanReleasedBucket(bucket)
	CreateThread(function()
		local deadline = GetGameTimer() + 10000
		local emptyPasses = 0
		repeat
			if dimensionsByBucket[bucket] ~= nil then return end
			local playerPeds = {}
			for _, player in ipairs(GetPlayers()) do
				if GetPlayerRoutingBucket(player) == bucket then return end
				playerPeds[GetPlayerPed(player)] = true
			end
			local found = false
			for _, entities in ipairs({ GetAllVehicles(), GetAllPeds(), GetAllObjects() }) do
				for _, entity in ipairs(entities) do
					if DoesEntityExist(entity) and GetEntityRoutingBucket(entity) == bucket then
						found = true
						-- Ped гравця може ще завершувати перехід між bucket.
						if not playerPeds[entity] then DeleteEntity(entity) end
					end
				end
			end
			emptyPasses = found and 0 or emptyPasses + 1
			if emptyPasses >= 2 then
				releaseBucket(bucket)
				return
			end
			Wait(250)
		until GetGameTimer() >= deadline
		Volia.Logger.error(('Вимір %s не очищено; номер заблоковано для повторного використання.'):format(bucket))
	end)
end

---@param dimension Dimension|nil
local function releaseDimension(dimension)
	if dimension == nil
		or dimension.bucket == Dimensions.BaseBucket
		or dimensionsByBucket[dimension.bucket] ~= dimension
		or bucketPlayers[dimension.bucket] ~= nil then
		return
	end

	dimensionsByBucket[dimension.bucket] = nil

	local key = dimensionKey(dimension.type, dimension.key)
	if key ~= nil and dimensionsByKey[key] == dimension then
		dimensionsByKey[key] = nil
	end

	SetRoutingBucketPopulationEnabled(dimension.bucket, false)
	SetRoutingBucketEntityLockdownMode(dimension.bucket, 'strict')
	for _, handler in ipairs(dimensionReleasedHandlers) do
		local success, errorMessage = pcall(handler, dimension)
		if not success
			and Volia.Logger ~= nil
			and Volia.Logger.error ~= nil then
			Volia.Logger.error(
				('Не вдалося обробити видалення виміру %s: %s'):format(
					tostring(dimension.bucket),
					tostring(errorMessage)))
		end
	end
	cleanReleasedBucket(dimension.bucket)
end

local function removePlayerFromBucket(playerSource, bucket)
	local key = playerKey(playerSource)
	local players = bucketPlayers[bucket]

	if players ~= nil then
		players[key] = nil
		if next(players) == nil then
			bucketPlayers[bucket] = nil

			local dimension = dimensionsByBucket[bucket]
			if dimension == nil or dimension.autoRelease then
				releaseDimension(dimension)
			end
		end
	end

	if playerBuckets[key] == bucket then
		playerBuckets[key] = nil
	end
end

local function addPlayerToBucket(playerSource, bucket)
	local key = playerKey(playerSource)
	local previousBucket = playerBuckets[key]

	if previousBucket ~= nil and previousBucket ~= bucket then
		removePlayerFromBucket(playerSource, previousBucket)
	end

	local players = bucketPlayers[bucket] or {}
	players[key] = true
	bucketPlayers[bucket] = players
	playerBuckets[key] = bucket
	usedBuckets[bucket] = true
end

local function allocateBucket()
	while #releasedBuckets > 0 do
		local bucket = table.remove(releasedBuckets)
		if not usedBuckets[bucket] then
			usedBuckets[bucket] = true
			return bucket
		end
	end

	while usedBuckets[nextBucket] do
		nextBucket = nextBucket + 1
	end

	local bucket = nextBucket
	nextBucket = nextBucket + 1
	usedBuckets[bucket] = true
	return bucket
end

---@param dimension Dimension
---@return boolean
local function restoreDimensionType(dimension)
	local handler = dimensionRestoreHandlers[dimension.type]
	if handler == nil then
		return false
	end

	local success, errorMessage = pcall(handler, dimension)
	if not success
		and Volia.Logger ~= nil
		and Volia.Logger.error ~= nil then
		Volia.Logger.error(
			('Не вдалося відновити вимір типу %s: %s'):format(
				tostring(dimension.type),
				tostring(errorMessage)))
	end

	return success
end

---@param dimensionType DimensionType
---@param key string|number|nil
---@param bucket integer|nil
---@return Dimension|nil
local function createDimension(dimensionType, key, bucket)
	if dimensionType == nil or dimensionType == '' then
		return nil
	end

	local index = dimensionKey(dimensionType, key)
	if index ~= nil and dimensionsByKey[index] ~= nil then
		return nil
	end

	local normalizedBucket
	if bucket == nil then
		normalizedBucket = allocateBucket()
	else
		normalizedBucket = numericBucket(bucket)
		if normalizedBucket == nil or normalizedBucket < firstDynamicBucket then
			return nil
		end
	end

	if dimensionsByBucket[normalizedBucket] ~= nil then
		return nil
	end

	local dimension = {
		type = tostring(dimensionType),
		key = key and tostring(key) or nil,
		bucket = normalizedBucket,
		autoRelease = false,
	}

	dimensionsByBucket[dimension.bucket] = dimension
	usedBuckets[dimension.bucket] = true

	index = dimensionKey(dimension.type, dimension.key)
	if index ~= nil then
		dimensionsByKey[index] = dimension
	end

	return dimension
end

---@param dimensionType DimensionType
---@param handler DimensionRestoreHandler
---@return boolean
function Dimensions.registerType(dimensionType, handler)
	if dimensionType == nil or dimensionType == '' or handler == nil then
		return false
	end

	local normalizedDimensionType = tostring(dimensionType)
	if dimensionRestoreHandlers[normalizedDimensionType] ~= nil then
		return false
	end

	dimensionRestoreHandlers[normalizedDimensionType] = handler
	return true
end

---@param handler fun(playerSource: number, bucket: integer)
---@return integer
function Dimensions.onPlayerAssigned(handler)
	if type(handler) ~= 'function' then
		return 0
	end

	playerAssignedHandlers[#playerAssignedHandlers + 1] = handler
	return #playerAssignedHandlers
end

---@param handler fun(dimension: Dimension)
---@return integer
function Dimensions.onReleased(handler)
	if type(handler) ~= 'function' then
		return 0
	end

	dimensionReleasedHandlers[#dimensionReleasedHandlers + 1] = handler
	return #dimensionReleasedHandlers
end

---@param playerSource number
---@param bucket integer
local function notifyPlayerAssigned(playerSource, bucket)
	for _, handler in ipairs(playerAssignedHandlers) do
		local success, errorMessage = pcall(handler, playerSource, bucket)
		if not success
			and Volia.Logger ~= nil
			and Volia.Logger.error ~= nil then
			Volia.Logger.error(
				('Не вдалося обробити зміну виміру гравця %s: %s'):format(
					tostring(playerSource),
					tostring(errorMessage)))
		end
	end
end

---@param dimensionType DimensionType
---@param key string|number|nil
---@param bucket integer|nil
---@return Dimension|nil
function Dimensions.create(dimensionType, key, bucket)
	return createDimension(dimensionType, key, bucket)
end

---@param dimensionType DimensionType
---@param key string|number
---@param bucket integer|nil
---@return Dimension|nil
function Dimensions.getOrCreate(dimensionType, key, bucket)
	if dimensionType == nil or dimensionType == '' or key == nil then
		return nil
	end

	local index = dimensionKey(dimensionType, key)
	local dimension = index ~= nil and dimensionsByKey[index] or nil

	if dimension ~= nil then
		return dimension
	end

	return createDimension(dimensionType, key, bucket)
end

---@param playerSource number|string
---@param dimension Dimension
---@return Dimension|nil
function Dimensions.assignPlayer(playerSource, dimension)
	local normalizedPlayerSource = normalizePlayerSource(playerSource)
	local bucket = dimension ~= nil and numericBucket(dimension.bucket) or nil
	if normalizedPlayerSource == nil
		or not playerExists(normalizedPlayerSource)
		or bucket == nil
		or (bucket ~= Dimensions.BaseBucket
			and dimensionsByBucket[bucket] ~= dimension) then
		return nil
	end

	State.set(
		normalizedPlayerSource,
		Dimensions.StateKey.TARGET,
		bucket,
		false)
	if not Dimensions.applyPlayerTarget(normalizedPlayerSource, bucket) then
		State.set(
			normalizedPlayerSource,
			Dimensions.StateKey.TARGET,
			nil,
			false)
		return nil
	end

	return dimension
end

---@param playerSource number|string
---@param bucket integer|number|string
---@return boolean
function Dimensions.applyPlayerTarget(playerSource, bucket)
	local normalizedPlayerSource = normalizePlayerSource(playerSource)
	local normalizedBucket = numericBucket(bucket)
	if normalizedPlayerSource == nil
		or not playerExists(normalizedPlayerSource)
		or normalizedBucket == nil then
		return false
	end

	if normalizedBucket == Dimensions.BaseBucket then
		local currentBucket = numericBucket(
			GetPlayerRoutingBucket(normalizedPlayerSource))
		if currentBucket ~= Dimensions.BaseBucket then
			SetPlayerRoutingBucket(
				normalizedPlayerSource,
				Dimensions.BaseBucket)
		end

		if GetPlayerRoutingBucket(normalizedPlayerSource) ~= Dimensions.BaseBucket then
			return false
		end

		local trackedBucket = playerBuckets[playerKey(normalizedPlayerSource)]
		if trackedBucket ~= nil then
			removePlayerFromBucket(normalizedPlayerSource, trackedBucket)
		end

		setDimensionMetadata(
			normalizedPlayerSource,
			false,
			Dimensions.BaseBucket,
			nil,
			nil)
		notifyPlayerAssigned(
			normalizedPlayerSource,
			Dimensions.BaseBucket)
		return true
	end

	local dimension = dimensionsByBucket[normalizedBucket]
	if dimension == nil then
		return false
	end

	local currentBucket = numericBucket(
		GetPlayerRoutingBucket(normalizedPlayerSource))
	if currentBucket ~= normalizedBucket then
		SetPlayerRoutingBucket(normalizedPlayerSource, normalizedBucket)
	end

	if GetPlayerRoutingBucket(normalizedPlayerSource) ~= normalizedBucket then
		return false
	end

	addPlayerToBucket(normalizedPlayerSource, normalizedBucket)
	setDimensionMetadata(
		normalizedPlayerSource,
		true,
		dimension.bucket,
		dimension.type,
		dimension.key)
	notifyPlayerAssigned(
		normalizedPlayerSource,
		dimension.bucket)
	return true
end

---@param playerSource number|string
---@return Dimension|nil
function Dimensions.getPlayer(playerSource)
	local normalizedPlayerSource = normalizePlayerSource(playerSource)
	if normalizedPlayerSource == nil
		or not playerExists(normalizedPlayerSource) then
		return nil
	end

	local bucket = Dimensions.getPlayerBucket(normalizedPlayerSource)
	local dimension = dimensionsByBucket[bucket]

	if dimension ~= nil then
		return dimension
	end

	return {
		bucket = bucket,
		type = State.get(normalizedPlayerSource, Dimensions.StateKey.TYPE),
		key = State.get(normalizedPlayerSource, Dimensions.StateKey.KEY),
		autoRelease = false,
	}
end

---@param dimension Dimension
---@return boolean
function Dimensions.destroy(dimension)
	if dimension == nil
		or dimension.bucket == Dimensions.BaseBucket
		or dimensionsByBucket[dimension.bucket] ~= dimension
		or bucketPlayers[dimension.bucket] ~= nil then
		return false
	end

	releaseDimension(dimension)
	return true
end

---@param playerSource number
function Dimensions.clearPlayer(playerSource)
	local key = playerKey(playerSource)
	local bucket = playerBuckets[key]

	if bucket ~= nil then
		removePlayerFromBucket(playerSource, bucket)
	end
end

---@param playerSource number|string
---@param bucket integer|number|string
---@param oldBucket integer|number|string|nil
function Dimensions.handleBucketChange(playerSource, bucket, oldBucket)
	if isRestoring then
		return
	end

	local normalizedPlayerSource = normalizePlayerSource(playerSource)
	local normalizedBucket = numericBucket(bucket)
	if normalizedPlayerSource == nil or normalizedBucket == nil then
		return
	end

	local previousBucket = numericBucket(oldBucket)
		or playerBuckets[playerKey(normalizedPlayerSource)]

	if previousBucket ~= nil and previousBucket ~= normalizedBucket then
		removePlayerFromBucket(normalizedPlayerSource, previousBucket)
	end

	if normalizedBucket == Dimensions.BaseBucket then
		State.set(
			normalizedPlayerSource,
			Dimensions.StateKey.TARGET,
			Dimensions.BaseBucket,
			false)
		Dimensions.applyPlayerTarget(
			normalizedPlayerSource,
			Dimensions.BaseBucket)
		return
	end

	local dimension = dimensionsByBucket[normalizedBucket]
	if dimension ~= nil then
		State.set(
			normalizedPlayerSource,
			Dimensions.StateKey.TARGET,
			normalizedBucket,
			false)
		Dimensions.applyPlayerTarget(
			normalizedPlayerSource,
			normalizedBucket)
		return
	end

	usedBuckets[normalizedBucket] = true

	-- Bucket належить іншому ресурсу або більше не зареєстрований у Volia.
	-- Не додаємо його до registry, щоб не відновлювати чужий вимір після рестарту.
	State.set(
		normalizedPlayerSource,
		Dimensions.StateKey.TARGET,
		nil,
		false)
	setDimensionMetadata(
		normalizedPlayerSource,
		false,
		normalizedBucket,
		nil,
		nil)
	notifyPlayerAssigned(
		normalizedPlayerSource,
		normalizedBucket)
end

---@param playerSource number|string
---@param dimensionType DimensionType|nil
---@param key string|nil
---@param bucket integer|number|string
---@return Dimension|nil
local function restoreDimension(playerSource, dimensionType, key, bucket)
	local normalizedBucket = numericBucket(bucket)
	if normalizedBucket == nil
		or normalizedBucket == Dimensions.BaseBucket
		or dimensionType == nil then
		return nil
	end

	local dimension = dimensionsByBucket[normalizedBucket]

	if dimension == nil then
		dimension = createDimension(dimensionType, key, normalizedBucket)
	elseif dimension.type ~= tostring(dimensionType)
		or dimension.key ~= (key and tostring(key) or nil) then
		return nil
	end

	if dimension == nil then
		return nil
	end

	if not restoreDimensionType(dimension) then
		releaseDimension(dimension)
		return nil
	end

	addPlayerToBucket(playerSource, normalizedBucket)
	return dimension
end

function Dimensions.restore()
	dimensionsByBucket = {}
	dimensionsByKey = {}
	bucketPlayers = {}
	playerBuckets = {}
	releasedBuckets = {}
	usedBuckets = {}
	nextBucket = firstDynamicBucket
	isRestoring = true

	local players = {}
	local highestBucket = firstDynamicBucket - 1

	-- Після рестарту registry порожній, але сутності FXServer залишаються.
	-- Невідомі непорожні bucket резервуємо, не видаляючи чужі сутності.
	for _, entities in ipairs({ GetAllVehicles(), GetAllPeds(), GetAllObjects() }) do
		for _, entity in ipairs(entities) do
			if DoesEntityExist(entity) then
				local bucket = GetEntityRoutingBucket(entity)
				if bucket > Dimensions.BaseBucket then usedBuckets[bucket] = true end
			end
		end
	end

	for _, rawPlayerSource in ipairs(GetPlayers()) do
		local playerSource = tonumber(rawPlayerSource)
		local actualBucket = numericBucket(GetPlayerRoutingBucket(playerSource))
			or Dimensions.BaseBucket
		local managed = State.get(playerSource, Dimensions.StateKey.MANAGED) == true
		local stateBucket = numericBucket(
			State.get(playerSource, Dimensions.StateKey.BUCKET))
		local targetBucket = numericBucket(
			State.get(playerSource, Dimensions.StateKey.TARGET))

		if not managed then
			targetBucket = actualBucket
		elseif targetBucket == nil then
			targetBucket = stateBucket or actualBucket
		end

		if targetBucket > Dimensions.BaseBucket then
			usedBuckets[targetBucket] = true
			if managed and targetBucket >= firstDynamicBucket then
				highestBucket = math.max(highestBucket, targetBucket)
			end
		end

		players[#players + 1] = {
			source = playerSource,
			actualBucket = actualBucket,
			targetBucket = targetBucket,
			managed = managed,
			type = State.get(playerSource, Dimensions.StateKey.TYPE),
			key = State.get(playerSource, Dimensions.StateKey.KEY),
		}
	end

	for _, player in ipairs(players) do
		if player.managed and player.targetBucket > Dimensions.BaseBucket then
			local dimension = restoreDimension(
				player.source,
				player.type,
				player.key,
				player.targetBucket)

			if dimension == nil then
				if player.actualBucket ~= Dimensions.BaseBucket then
					SetPlayerRoutingBucket(
						player.source,
						Dimensions.BaseBucket)
				end

				State.set(
					player.source,
					Dimensions.StateKey.TARGET,
					Dimensions.BaseBucket,
					false)
				setDimensionMetadata(
					player.source,
					false,
					Dimensions.BaseBucket,
					nil,
					nil)
			elseif player.actualBucket ~= player.targetBucket then
				SetPlayerRoutingBucket(player.source, player.targetBucket)
			end

			if dimension ~= nil then
				State.set(player.source, Dimensions.StateKey.TARGET, dimension.bucket, false)
				setDimensionMetadata(
					player.source,
					true,
					dimension.bucket,
					dimension.type,
					dimension.key)
			end
		elseif player.targetBucket == Dimensions.BaseBucket then
			State.set(player.source, Dimensions.StateKey.TARGET, Dimensions.BaseBucket, false)
			setDimensionMetadata(
				player.source,
				false,
				Dimensions.BaseBucket,
				nil,
				nil)
		end
	end

	isRestoring = false
	nextBucket = math.max(firstDynamicBucket, highestBucket + 1)
	while usedBuckets[nextBucket] do
		nextBucket = nextBucket + 1
	end
end

State.onChange(Dimensions.StateKey.TARGET, function(playerSource, value, replicated)
	if isRestoring or replicated or value == nil then
		return
	end

	if not Dimensions.applyPlayerTarget(playerSource, value) then
		-- Некоректний або вже неіснуючий target не повинен залишатися
		-- запитом на майбутнє відновлення виміру.
		State.set(playerSource, Dimensions.StateKey.TARGET, nil, false)
	end
end)

AddEventHandler('playerDropped', function()
	Dimensions.clearPlayer(source)
end)

AddEventHandler('onPlayerBucketChange', function(playerSource, bucket, oldBucket)
	Dimensions.handleBucketChange(playerSource, bucket, oldBucket)
end)

AddEventHandler('onServerResourceStart', function(resourceName)
	if resourceName ~= GetCurrentResourceName() then
		return
	end

	Dimensions.restore()
end)
