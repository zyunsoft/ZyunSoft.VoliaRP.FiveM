Volia = Volia or {}
Volia.Player = Volia.Player or {}

local Dimension = Volia.Player.Dimension or {}
Volia.Player.Dimension = Dimension

local sharedBucket = 0
local nextBucket = 1
local privateBuckets = {}
local specialBuckets = {}

---@return number
local function allocateBucket()
	local bucket = nextBucket
	nextBucket = nextBucket + 1
	return bucket
end

---@param playerSource number
---@param bucket number
---@return boolean
local function setPlayerBucket(playerSource, bucket)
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
	privateBuckets[tostring(playerSource)] = nil
	return true
end

---@param playerSource number
---@return number|nil
function Dimension.enterPrivate(playerSource)
	local playerKey = tostring(playerSource)
	local bucket = privateBuckets[playerKey]
	if bucket == nil then
		bucket = allocateBucket()
		privateBuckets[playerKey] = bucket
	end

	if not setPlayerBucket(playerSource, bucket) then
		privateBuckets[playerKey] = nil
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
---@param code string Однаковий код означає спільний спеціальний вимір.
---@return number|nil
function Dimension.enterSpecial(playerSource, code)
	if type(code) ~= 'string' or code:match('%S') == nil then
		Volia.Logger.error(('Некоректний код спеціального виміру для гравця %s.'):format(tostring(playerSource)))
		return nil
	end

	local bucket = specialBuckets[code]
	if bucket == nil then
		bucket = allocateBucket()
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
	privateBuckets[tostring(playerSource)] = nil
end

AddEventHandler('playerDropped', function()
	Dimension.release(source)
end)
