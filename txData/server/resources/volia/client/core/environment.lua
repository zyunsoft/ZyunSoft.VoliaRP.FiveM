Volia = Volia or {}

local DimensionEnvironment = Volia.DimensionEnvironment or {}
Volia.DimensionEnvironment = DimensionEnvironment

local environmentSyncEvent = 'volia:environment:sync'
local channelSyncEvent = 'volia:environment:channel-sync'
local environmentRequestEvent = 'volia:environment:request'
local channelHandlers = {}

function DimensionEnvironment.requestSync()
	TriggerServerEvent(environmentRequestEvent)
end

local function notifyChannel(channel, payload, snapshot)
	local handlers = channelHandlers[channel]
	if handlers == nil then
		return
	end

	for _, handler in ipairs(handlers) do
		handler(payload, snapshot)
	end
end

---@param channel string
---@param handler fun(payload: table|nil, snapshot: table)
---@return integer
function DimensionEnvironment.on(channel, handler)
	if type(channel) ~= 'string'
		or channel == ''
		or type(handler) ~= 'function' then
		return 0
	end

	local handlers = channelHandlers[channel]
	if handlers == nil then
		handlers = {}
		channelHandlers[channel] = handlers
	end

	handlers[#handlers + 1] = handler
	return #handlers
end

RegisterNetEvent(environmentSyncEvent)
AddEventHandler(environmentSyncEvent, function(snapshot)
	if type(snapshot) ~= 'table' then
		return
	end

	local channels = snapshot.channels
	if type(channels) ~= 'table' then
		channels = {}
	end

	for channel, handlers in pairs(channelHandlers) do
		local payload = channels[channel]
		for _, handler in ipairs(handlers) do
			handler(payload, snapshot)
		end
	end
end)

RegisterNetEvent(channelSyncEvent)
AddEventHandler(channelSyncEvent, function(snapshot)
	if type(snapshot) ~= 'table'
		or type(snapshot.channel) ~= 'string' then
		return
	end

	notifyChannel(snapshot.channel, snapshot.payload, snapshot)
end)
