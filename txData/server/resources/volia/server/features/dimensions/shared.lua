Volia = Volia or {}

local Dimensions = Volia.Dimensions
local DimensionEnvironment = Volia.DimensionEnvironment
local SharedDimensions = {}

Volia.SharedDimensions = SharedDimensions

local function configureSharedDimension(dimension)
	SetRoutingBucketPopulationEnabled(dimension.bucket, false)
	SetRoutingBucketEntityLockdownMode(dimension.bucket, 'strict')
	DimensionEnvironment.configure(
		dimension.bucket,
		'time',
		{ mode = 'kyiv' })
	DimensionEnvironment.configure(
		dimension.bucket,
		'weather',
		{ mode = 'live' })
	dimension.autoRelease = false
end

---@param key string|number
---@return Dimension|nil
function SharedDimensions.create(key)
	if key == nil then
		return nil
	end

	local dimension = Dimensions.getOrCreate('shared', key)
	if dimension == nil then
		return nil
	end

	configureSharedDimension(dimension)

	return dimension
end

---@param playerSource number
---@param key string|number
---@return Dimension|nil
function SharedDimensions.assign(playerSource, key)
	local dimension = SharedDimensions.create(key)
	if dimension == nil then
		return nil
	end

	return Dimensions.assignPlayer(
		playerSource,
		dimension)
end

Dimensions.registerType('shared', configureSharedDimension)
