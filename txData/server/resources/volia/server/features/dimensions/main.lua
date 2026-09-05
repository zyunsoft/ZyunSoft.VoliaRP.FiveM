Volia = Volia or {}

local Dimensions = Volia.Dimensions
local DimensionEnvironment = Volia.DimensionEnvironment
local MainDimension = {}

Volia.MainDimension = MainDimension

local function configureMainDimension()
	SetRoutingBucketPopulationEnabled(Dimensions.BaseBucket, true)
	SetRoutingBucketEntityLockdownMode(Dimensions.BaseBucket, 'inactive')
	DimensionEnvironment.configure(
		Dimensions.BaseBucket,
		'time',
		{ mode = 'kyiv' })
	DimensionEnvironment.configure(
		Dimensions.BaseBucket,
		'weather',
		{ mode = 'live' })
end

---@return Dimension
function MainDimension.get()
	return {
		type = 'main',
		key = nil,
		bucket = Dimensions.BaseBucket,
		autoRelease = false,
	}
end

---@param playerSource number
---@return Dimension|nil
function MainDimension.assign(playerSource)
	configureMainDimension()
	return Dimensions.assignPlayer(playerSource, MainDimension.get())
end

AddEventHandler('onServerResourceStart', function(resourceName)
	if resourceName ~= GetCurrentResourceName() then
		return
	end

	configureMainDimension()
end)
