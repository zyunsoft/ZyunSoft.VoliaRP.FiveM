Volia = Volia or {}

local DimensionEnvironment = Volia.DimensionEnvironment or {}
Volia.DimensionEnvironment = DimensionEnvironment

local environmentSyncEvent = 'volia:environment:sync'
local channelSyncEvent = 'volia:environment:channel-sync'
local environmentRequestEvent = 'volia:environment:request'
local channelProviders = {}
local bucketConfigurations = {}
local nextSnapshotRevision = 0

local function normalizeBucket(bucket)
	local normalizedBucket = tonumber(bucket)
	if normalizedBucket == nil
		or normalizedBucket < 0
		or normalizedBucket % 1 ~= 0 then
		return nil
	end

	return math.floor(normalizedBucket)
end

---@param bucket integer
---@param channel string
---@return table|nil
local function createChannelPayload(bucket, channel)
	local configuration = bucketConfigurations[bucket]
	if configuration == nil then
		return nil
	end

	local provider = channelProviders[channel]
	if provider == nil then
		return nil
	end

	local success, payloadOrError = pcall(
		provider,
		configuration[channel],
		bucket)

	if success then
		return payloadOrError
	end

	if Volia.Logger ~= nil and Volia.Logger.error ~= nil then
		Volia.Logger.error(
			('Не вдалося сформувати середовище каналу %s: %s'):format(
				tostring(channel),
				tostring(payloadOrError)))
	end

	return nil
end

---@param channel string
---@param provider fun(options: table|nil, bucket: integer): table|nil
---@return boolean
function DimensionEnvironment.registerChannel(channel, provider)
	if type(channel) ~= 'string'
		or channel == ''
		or type(provider) ~= 'function'
		or channelProviders[channel] ~= nil then
		return false
	end

	channelProviders[channel] = provider
	return true
end

---@param bucket integer|number|string
---@param channel string
---@param options table|nil
---@return boolean
function DimensionEnvironment.configure(bucket, channel, options)
	local normalizedBucket = normalizeBucket(bucket)
	if normalizedBucket == nil
		or type(channel) ~= 'string'
		or channel == '' then
		return false
	end

	local configuration = bucketConfigurations[normalizedBucket]
	if configuration == nil then
		configuration = {}
		bucketConfigurations[normalizedBucket] = configuration
	end

	configuration[channel] = options
	return true
end

---@param bucket integer|number|string
---@param channel string
---@return table|nil
function DimensionEnvironment.getChannel(bucket, channel)
	local normalizedBucket = normalizeBucket(bucket)
	if normalizedBucket == nil
		or type(channel) ~= 'string'
		or channel == '' then
		return nil
	end

	return createChannelPayload(normalizedBucket, channel)
end

---@param bucket integer|number|string
function DimensionEnvironment.clear(bucket)
	local normalizedBucket = normalizeBucket(bucket)
	if normalizedBucket == nil then
		return
	end

	bucketConfigurations[normalizedBucket] = nil
end

---@param bucket integer|number|string
---@return table
function DimensionEnvironment.createSnapshot(bucket)
	local normalizedBucket = normalizeBucket(bucket) or 0
	local configuration = bucketConfigurations[normalizedBucket] or {}
	local channels = {}

	for channel in pairs(configuration) do
		local payload = createChannelPayload(normalizedBucket, channel)
		if payload ~= nil then
			channels[channel] = payload
		end
	end

	nextSnapshotRevision = nextSnapshotRevision + 1
	return {
		bucket = normalizedBucket,
		revision = nextSnapshotRevision,
		channels = channels,
	}
end

---@param bucket integer|number|string
---@param channel string
---@return table|nil
local function createChannelSnapshot(bucket, channel)
	local normalizedBucket = normalizeBucket(bucket)
	if normalizedBucket == nil
		or type(channel) ~= 'string'
		or channel == '' then
		return nil
	end

	local payload = createChannelPayload(normalizedBucket, channel)
	if payload == nil then
		return nil
	end

	nextSnapshotRevision = nextSnapshotRevision + 1
	return {
		bucket = normalizedBucket,
		revision = nextSnapshotRevision,
		channel = channel,
		payload = payload,
	}
end

---@param playerSource number|string
---@return number|nil
local function getPlayerBucket(playerSource)
	local normalizedPlayerSource = tonumber(playerSource)
	if normalizedPlayerSource == nil
		or GetPlayerName(normalizedPlayerSource) == nil then
		return nil
	end

	return normalizeBucket(
		GetPlayerRoutingBucket(normalizedPlayerSource)) or 0
end

---@return table<integer, number[]>
local function getPlayersByBucket()
	local playersByBucket = {}

	for _, rawPlayerSource in ipairs(GetPlayers()) do
		local playerSource = tonumber(rawPlayerSource)
		local bucket = getPlayerBucket(playerSource)
		if playerSource ~= nil and bucket ~= nil then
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

---@param playerSource number|string
---@return boolean
function DimensionEnvironment.syncPlayer(playerSource)
	local normalizedPlayerSource = tonumber(playerSource)
	local bucket = getPlayerBucket(normalizedPlayerSource)
	if normalizedPlayerSource == nil or bucket == nil then
		return false
	end

	TriggerClientEvent(
		environmentSyncEvent,
		normalizedPlayerSource,
		DimensionEnvironment.createSnapshot(bucket))
	return true
end

---@param playerSource number|string
---@param channel string
---@return boolean
function DimensionEnvironment.syncPlayerChannel(playerSource, channel)
	local normalizedPlayerSource = tonumber(playerSource)
	local bucket = getPlayerBucket(normalizedPlayerSource)
	local snapshot = bucket ~= nil and createChannelSnapshot(bucket, channel) or nil
	if normalizedPlayerSource == nil or snapshot == nil then
		return false
	end

	TriggerClientEvent(channelSyncEvent, normalizedPlayerSource, snapshot)
	return true
end

function DimensionEnvironment.syncAll()
	for bucket, players in pairs(getPlayersByBucket()) do
		local snapshot = DimensionEnvironment.createSnapshot(bucket)
		for _, playerSource in ipairs(players) do
			TriggerClientEvent(environmentSyncEvent, playerSource, snapshot)
		end
	end
end

---@param channel string
function DimensionEnvironment.syncChannelAll(channel)
	if type(channel) ~= 'string' or channel == '' then
		return
	end

	for bucket, players in pairs(getPlayersByBucket()) do
		local snapshot = createChannelSnapshot(bucket, channel)
		if snapshot ~= nil then
			for _, playerSource in ipairs(players) do
				TriggerClientEvent(channelSyncEvent, playerSource, snapshot)
			end
		end
	end
end

RegisterNetEvent(environmentRequestEvent)
AddEventHandler(environmentRequestEvent, function()
	DimensionEnvironment.syncPlayer(source)
end)
