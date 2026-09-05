Volia = Volia or {}

local Dimensions = Volia.Dimensions
local DimensionEnvironment = Volia.DimensionEnvironment
local State = Volia.Player.State
local PersonalDimensions = {}

Volia.PersonalDimensions = PersonalDimensions

local function configurePersonalDimension(dimension)
	-- Населення і створення мережевих сутностей клієнтом контролюються окремо.
	SetRoutingBucketEntityLockdownMode(dimension.bucket, 'strict')
	SetRoutingBucketPopulationEnabled(dimension.bucket, false)
	DimensionEnvironment.configure(
		dimension.bucket,
		'time',
		{ mode = 'kyiv' })
	DimensionEnvironment.configure(
		dimension.bucket,
		'weather',
		{ mode = 'live' })
	dimension.autoRelease = true
end

---@param playerSource number
---@return Dimension|nil
function PersonalDimensions.create(playerSource)
	local key = State.getUserId(playerSource) or ('source:' .. tostring(playerSource))
	local dimension = Dimensions.getOrCreate('personal', key)
	if dimension == nil then
		return nil
	end

	configurePersonalDimension(dimension)

	return dimension
end

---@param playerSource number
---@return Dimension|nil
function PersonalDimensions.assign(playerSource)
	local dimension = PersonalDimensions.create(playerSource)
	if dimension == nil then
		return nil
	end

	return Dimensions.assignPlayer(
		playerSource,
		dimension)
end

Dimensions.registerType('personal', configurePersonalDimension)
