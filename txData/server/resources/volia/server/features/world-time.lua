Volia = Volia or {}

local DimensionEnvironment = Volia.DimensionEnvironment
local Dimensions = Volia.Dimensions
local PlayerReady = Volia.Player.Ready

local WorldTime = Volia.WorldTime or {}
Volia.WorldTime = WorldTime

local timeChannel = 'time'
local kyivTimeMode = 'kyiv'
local fixedTimeMode = 'fixed'
local timeResyncIntervalMilliseconds = 30000

local function normalizeSeconds(seconds)
	local normalizedSeconds = tonumber(seconds)
	if normalizedSeconds == nil
		or normalizedSeconds < 0
		or normalizedSeconds >= 86400 then
		return nil
	end

	return math.floor(normalizedSeconds)
end

---@param mode string
---@param seconds number
---@return table|nil
local function createTime(mode, seconds)
	local normalizedSeconds = normalizeSeconds(seconds)
	if normalizedSeconds == nil then
		return nil
	end

	return {
		mode = mode,
		seconds = normalizedSeconds,
	}
end

---@return table|nil
local function getKyivTime()
	local currentTime = os.date('*t')
	return createTime(
		kyivTimeMode,
		currentTime.hour * 3600
			+ currentTime.min * 60
			+ currentTime.sec)
end

---@param options table|nil
---@return table|nil
local function createTimePayload(options)
	if type(options) ~= 'table' then
		return nil
	end

	local kyivTime = getKyivTime()
	if kyivTime == nil then
		return nil
	end

	local mode = options.mode
	local effectiveSeconds

	if mode == kyivTimeMode then
		effectiveSeconds = kyivTime.seconds
	elseif mode == fixedTimeMode then
		effectiveSeconds = normalizeSeconds(options.seconds)
	else
		return nil
	end

	if effectiveSeconds == nil then
		return nil
	end

	return {
		mode = mode,
		seconds = effectiveSeconds,
		kyiv = {
			mode = kyivTimeMode,
			seconds = kyivTime.seconds,
		},
	}
end

DimensionEnvironment.registerChannel(timeChannel, createTimePayload)

---@return table|nil
function WorldTime.getKyiv()
	return getKyivTime()
end

---@param bucket integer|number|string
---@return table|nil
function WorldTime.getForDimension(bucket)
	return DimensionEnvironment.getChannel(bucket, timeChannel)
end

---@param playerSource number|string
---@return table|nil
function WorldTime.getForPlayer(playerSource)
	local normalizedPlayerSource = tonumber(playerSource)
	if normalizedPlayerSource == nil
		or GetPlayerName(normalizedPlayerSource) == nil then
		return nil
	end

	return WorldTime.getForDimension(
		GetPlayerRoutingBucket(normalizedPlayerSource))
end

Dimensions.onPlayerAssigned(function(playerSource)
	DimensionEnvironment.syncPlayer(playerSource)
end)

Dimensions.onReleased(function(dimension)
	DimensionEnvironment.clear(dimension.bucket)
end)

PlayerReady.onReady(function(playerSource)
	DimensionEnvironment.syncPlayer(playerSource)
end)

AddEventHandler('onServerResourceStart', function(resourceName)
	if resourceName ~= GetCurrentResourceName() then
		return
	end

	CreateThread(function()
		Wait(0)
		DimensionEnvironment.syncAll()
	end)
end)

CreateThread(function()
	while true do
		Wait(timeResyncIntervalMilliseconds)
		DimensionEnvironment.syncChannelAll(timeChannel)
	end
end)
