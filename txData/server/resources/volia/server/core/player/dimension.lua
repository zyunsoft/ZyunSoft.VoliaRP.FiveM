Volia = Volia or {}
Volia.Player = Volia.Player or {}

local Dimension = Volia.Player.Dimension or {}
Volia.Player.Dimension = Dimension

local sharedBucket = 0
local maximumPlayers = math.max(1, GetConvarInt('sv_maxclients', 2048))
local nextPrivateBucket = 1
local availablePrivateBuckets = {}
local nextSpecialBucket = maximumPlayers + 1
local privateBuckets = {}
local specialBuckets = {}
local configuredBuckets = {}

---@param bucket number
---@return boolean
local function configureBucket(bucket)
	if configuredBuckets[bucket] then return true end

	local success, errorMessage = pcall(SetRoutingBucketEntityLockdownMode, bucket, 'strict')
	if not success then
		Volia.Logger.error(('Не вдалося заборонити клієнтське створення сутностей у вимірі %s: %s.'):format(
			tostring(bucket), tostring(errorMessage)))
		return false
	end

	configuredBuckets[bucket] = true
	return true
end

---@param bucket number
---@return boolean
local function disableBucketPopulation(bucket)
	local success, errorMessage = pcall(SetRoutingBucketPopulationEnabled, bucket, false)
	if not success then
		Volia.Logger.error(('Не вдалося вимкнути населення у приватному вимірі %s: %s.'):format(
			tostring(bucket), tostring(errorMessage)))
		return false
	end

	return true
end

---@return number|nil
local function allocatePrivateBucket()
	local bucket = table.remove(availablePrivateBuckets)
	if bucket ~= nil then return bucket end
	if nextPrivateBucket > maximumPlayers then return nil end

	bucket = nextPrivateBucket
	nextPrivateBucket = nextPrivateBucket + 1
	return bucket
end

---@param playerKey string
local function releasePrivateBucket(playerKey)
	local bucket = privateBuckets[playerKey]
	if bucket == nil then return end

	privateBuckets[playerKey] = nil
	availablePrivateBuckets[#availablePrivateBuckets + 1] = bucket
end

---@return number
local function allocateSpecialBucket()
	local bucket = nextSpecialBucket
	nextSpecialBucket = nextSpecialBucket + 1
	return bucket
end

---@param playerSource number
---@param bucket number
---@return boolean
local function setPlayerBucket(playerSource, bucket)
	if not configureBucket(bucket) then return false end

	local success, actualBucket = pcall(function()
		SetPlayerRoutingBucket(playerSource, bucket)
		return GetPlayerRoutingBucket(playerSource)
	end)
	if not success or actualBucket ~= bucket then
		Volia.Logger.error(('Не вдалося перевести гравця %s у вимір %s: %s.'):format(
			tostring(playerSource), tostring(bucket),
			success and ('фактичний bucket=%s'):format(tostring(actualBucket)) or tostring(actualBucket)))
		return false
	end
	return true
end

---@param playerSource number
---@param bucket number
---@return boolean
local function enterBucket(playerSource, bucket)
	if not setPlayerBucket(playerSource, bucket) then
		return false
	end
	releasePrivateBucket(tostring(playerSource))
	return true
end

---@param playerSource number
---@return number|nil
function Dimension.enterPrivate(playerSource)
	local playerKey = tostring(playerSource)
	local bucket = privateBuckets[playerKey]
	if bucket == nil then
		bucket = allocatePrivateBucket()
		if bucket == nil then
			Volia.Logger.error(('Не залишилося вільних приватних вимірів для гравця %s; ліміт=%s.'):format(
				tostring(playerSource), tostring(maximumPlayers)))
			return nil
		end
		privateBuckets[playerKey] = bucket
	end

	if not disableBucketPopulation(bucket) or not setPlayerBucket(playerSource, bucket) then
		releasePrivateBucket(playerKey)
		return nil
	end

	Volia.Logger.info(('Гравець %s переведений у приватний вимір %s.'):format(
		tostring(playerSource), tostring(bucket)))
	return bucket
end

---@param playerSource number
---@return boolean
function Dimension.enterShared(playerSource)
	if not enterBucket(playerSource, sharedBucket) then return false end
	Volia.Logger.info(('Гравець %s переведений у спільний вимір.'):format(tostring(playerSource)))
	return true
end

---@param playerSource number
---@return boolean
function Dimension.isPrivate(playerSource)
	local bucket = privateBuckets[tostring(playerSource)]
	return bucket ~= nil and GetPlayerRoutingBucket(playerSource) == bucket
end

---@param playerSource number
---@param code string Однаковий код означає спільний спеціальний вимір.
---@return number|nil
function Dimension.enterSpecial(playerSource, code)
	if type(code) ~= 'string' or code:match('%S') == nil then
		Volia.Logger.error(('Некоректний код спеціального виміру для гравця %s.'):format(tostring(playerSource)))
		return nil
	end

	local bucket = specialBuckets[code]
	if bucket == nil then
		bucket = allocateSpecialBucket()
		specialBuckets[code] = bucket
	end

	if not enterBucket(playerSource, bucket) then
		return nil
	end

	Volia.Logger.info(('Гравець %s переведений у спеціальний вимір %s: bucket=%s.'):format(
		tostring(playerSource), code, tostring(bucket)))
	return bucket
end

---@param code string
---@return boolean Повертає false, доки у вимірі залишається хоча б один гравець.
function Dimension.releaseSpecial(code)
	local bucket = specialBuckets[code]
	if bucket == nil then
		return false
	end

	for _, playerSource in ipairs(GetPlayers()) do
		if GetPlayerRoutingBucket(tonumber(playerSource)) == bucket then
			Volia.Logger.warn(('Не можна звільнити спеціальний вимір %s: у ньому перебуває гравець %s.'):format(
				code, tostring(playerSource)))
			return false
		end
	end

	specialBuckets[code] = nil
	Volia.Logger.info(('Звільнено спеціальний вимір %s: bucket=%s.'):format(code, tostring(bucket)))
	return true
end

---@param playerSource number
function Dimension.release(playerSource)
	releasePrivateBucket(tostring(playerSource))
end

AddEventHandler('onResourceStart', function(resourceName)
	if resourceName ~= GetCurrentResourceName() then return end
	configureBucket(sharedBucket)
end)

AddEventHandler('playerDropped', function()
	Dimension.release(source)
end)
