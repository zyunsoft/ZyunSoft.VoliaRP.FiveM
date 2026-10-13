Volia = Volia or {}

local DimensionEnvironment = Volia.DimensionEnvironment or {}
Volia.DimensionEnvironment = DimensionEnvironment

local channelHandlers = {}
local channelReady = {}
local retiredEpochs = {}
local currentEpoch
local currentBucket
local lastRevision = 0
local lastFullRevision = 0
local lastSyncRequest

function DimensionEnvironment.requestSync()
	local now = GetGameTimer()
	if lastSyncRequest ~= nil and now - lastSyncRequest < 1000 then return end
	lastSyncRequest = now
	TriggerServerEvent('volia:environment:request')
end

local function isValidSnapshot(snapshot)
	return type(snapshot) == 'table'
		and type(snapshot.epoch) == 'string'
		and not retiredEpochs[snapshot.epoch]
		and type(snapshot.bucket) == 'number' and snapshot.bucket >= 0
		and snapshot.bucket % 1 == 0
		and type(snapshot.revision) == 'number' and snapshot.revision > 0
		and snapshot.revision % 1 == 0
end

local function applyChannel(channel, payload, snapshot)
	local handlers = channelHandlers[channel]
	local ready = handlers ~= nil and #handlers > 0
	for _, handler in ipairs(handlers or {}) do
		local success, result = pcall(handler, payload, snapshot)
		if not success then
			print(('[volia] Не вдалося застосувати канал %s: %s'):format(channel, tostring(result)))
		end
		ready = ready and success and result == true
	end
	channelReady[channel] = ready
	return ready
end

---@param channel string
---@param handler fun(payload: table|nil, snapshot: table): boolean
---@return integer
function DimensionEnvironment.on(channel, handler)
	if type(channel) ~= 'string' or channel == '' or type(handler) ~= 'function' then return 0 end
	local handlers = channelHandlers[channel] or {}
	channelHandlers[channel] = handlers
	handlers[#handlers + 1] = handler
	channelReady[channel] = false
	return #handlers
end

-- Часткове оновлення не може переключити вимір: для цього потрібен повний snapshot.
function DimensionEnvironment.applySnapshot(snapshot)
	if not isValidSnapshot(snapshot) or type(snapshot.channels) ~= 'table' then return false end
	if snapshot.epoch == currentEpoch then
		if snapshot.revision < lastRevision then return false end
		if snapshot.revision == lastRevision then
			if snapshot.bucket ~= currentBucket or snapshot.revision ~= lastFullRevision then return false end
			for channel in pairs(channelHandlers) do
				if channelReady[channel] ~= true then return false end
			end
			return true
		end
	elseif currentEpoch ~= nil then
		retiredEpochs[currentEpoch] = true
	end
	currentEpoch = snapshot.epoch
	currentBucket = snapshot.bucket
	lastRevision = snapshot.revision
	lastFullRevision = snapshot.revision
	channelReady = {}
	local ready = true
	for channel in pairs(channelHandlers) do
		local applied = applyChannel(channel, snapshot.channels[channel], snapshot)
		ready = applied and ready
	end
	return ready
end

function DimensionEnvironment.isReady(snapshot, requiredChannels)
	if not isValidSnapshot(snapshot)
		or snapshot.epoch ~= currentEpoch or snapshot.bucket ~= currentBucket then return false end
	for _, channel in ipairs(requiredChannels) do
		if channelReady[channel] ~= true then return false end
	end
	return true
end

RegisterNetEvent('volia:environment:sync', function(snapshot)
	if source ~= 65535 then return end
	DimensionEnvironment.applySnapshot(snapshot)
end)

RegisterNetEvent('volia:environment:channel-sync', function(snapshot)
	if source ~= 65535 or not isValidSnapshot(snapshot) or type(snapshot.channel) ~= 'string' then return end
	if snapshot.epoch ~= currentEpoch or snapshot.bucket ~= currentBucket then
		DimensionEnvironment.requestSync()
		return
	end
	if snapshot.revision <= lastRevision then return end
	lastRevision = snapshot.revision
	applyChannel(snapshot.channel, snapshot.payload, snapshot)
end)
