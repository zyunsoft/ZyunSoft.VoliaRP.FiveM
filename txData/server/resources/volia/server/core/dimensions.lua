Volia = Volia or {}

local Dimensions = Volia.Dimensions or {}
local playerDimensions = {}
local allocatedDimensions = {}
local releasedBuckets = {}
local nextBucket = 1000

---@alias DimensionTypeName 'world'|'personal'

---@class Dimension
---@field type DimensionTypeName
---@field bucket integer
---@field ownerId string|nil

Dimensions.Type = {
	WORLD = 'world',
	PERSONAL = 'personal',
}

Dimensions.World = {
	type = Dimensions.Type.WORLD,
	bucket = 0,
	ownerId = nil,
}

Dimensions.WORLD = Dimensions.World

local function playerKey(playerSource)
	return tostring(playerSource)
end

local function allocateBucket()
	local releasedBucket = table.remove(releasedBuckets)

	if releasedBucket ~= nil then
		return releasedBucket
	end

	local bucket = nextBucket
	nextBucket = nextBucket + 1

	return bucket
end

---@param dimension Dimension|nil
local function releaseDimension(dimension)
	if dimension == nil or dimension.type == Dimensions.Type.WORLD then
		return
	end

	if allocatedDimensions[dimension.bucket] ~= dimension then
		return
	end

	allocatedDimensions[dimension.bucket] = nil
	table.insert(releasedBuckets, dimension.bucket)
	SetRoutingBucketPopulationEnabled(dimension.bucket, true)
end

---@param dimensionType DimensionTypeName
---@param ownerId string|number|nil
---@return Dimension
function Dimensions.create(dimensionType, ownerId)
	local dimension = {
		type = dimensionType,
		bucket = allocateBucket(),
		ownerId = ownerId and tostring(ownerId) or nil,
	}

	allocatedDimensions[dimension.bucket] = dimension
	SetRoutingBucketPopulationEnabled(dimension.bucket, false)

	return dimension
end

---@param playerSource number
---@return Dimension
function Dimensions.createPersonal(playerSource)
	local key = playerKey(playerSource)
	local currentDimension = playerDimensions[key]

	if currentDimension ~= nil and currentDimension.type == Dimensions.Type.PERSONAL then
		return currentDimension
	end

	return Dimensions.create(Dimensions.Type.PERSONAL, key)
end

---@param playerSource number
---@param dimension Dimension
---@return Dimension
function Dimensions.assignPlayer(playerSource, dimension)
	local key = playerKey(playerSource)
	local previousDimension = playerDimensions[key]

	SetPlayerRoutingBucket(playerSource, dimension.bucket)
	playerDimensions[key] = dimension

	if previousDimension ~= dimension then
		releaseDimension(previousDimension)
	end

	return dimension
end

---@param playerSource number
---@return Dimension
function Dimensions.getPlayer(playerSource)
	local dimension = playerDimensions[playerKey(playerSource)]

	if dimension ~= nil then
		return dimension
	end

	local bucket = GetPlayerRoutingBucket(playerSource)

	if bucket == Dimensions.World.bucket then
		return Dimensions.World
	end

	return {
		type = 'unknown',
		bucket = bucket,
		ownerId = nil,
	}
end

---@param playerSource number
function Dimensions.clearPlayer(playerSource)
	local key = playerKey(playerSource)

	releaseDimension(playerDimensions[key])
	playerDimensions[key] = nil
end

---@param playerSource number
---@return Dimension
function Dimensions.assignPlayerToPersonalDimension(playerSource)
	return Dimensions.assignPlayer(playerSource, Dimensions.createPersonal(playerSource))
end

AddEventHandler('playerDropped', function()
	Dimensions.clearPlayer(source)
end)

Volia.Dimensions = Dimensions
