local State = Volia.Player.State
local Screens = Volia.UI.Screens
local proximityDistance = Volia.Player.Chat.Contract.routing.radius
local channels = {}
local playerBuckets = {}
local stopped = false
local retries = {}
local reconcile

local function retryLater(playerSource)
	if retries[playerSource] ~= nil then return end
	local token = {}
	retries[playerSource] = token
	SetTimeout(2000, function()
		if stopped or retries[playerSource] ~= token then return end
		reconcile(playerSource)
	end)
end

local function deleteEmptyChannel(bucket)
	local channel = channels[bucket]
	if channel ~= nil and next(channel.players) == nil then
		DeleteVoiceChannel(channel.id)
		channels[bucket] = nil
	end
end

local function leave(playerSource)
	local bucket = playerBuckets[playerSource]
	if bucket == nil then return end
	local channel = channels[bucket]
	if GetPlayerName(playerSource) ~= nil then
		RemovePlayerFromVoiceChannel(channel.id, playerSource)
	end
	channel.players[playerSource] = nil
	playerBuckets[playerSource] = nil
	deleteEmptyChannel(bucket)
end

reconcile = function(playerSource)
	if stopped then return end
	retries[playerSource] = nil
	local screen = Screens.get(playerSource)
	if GetPlayerName(playerSource) == nil or screen == nil or screen.id ~= 'game' then
		leave(playerSource)
		return
	end

	local bucket = GetPlayerRoutingBucket(playerSource)
	if playerBuckets[playerSource] == bucket then return end
	leave(playerSource)

	local channel = channels[bucket]
	if channel == nil then
		local success, channelId = pcall(CreateVoiceChannel, 1, proximityDistance)
		if not success or type(channelId) ~= 'number' or channelId < 0 or channelId >= 65535 then
			Volia.Logger.error(('Не вдалося створити голосовий канал виміру %s: %s.'):format(tostring(bucket), tostring(channelId)))
			retryLater(playerSource)
			return
		end
		channel = { id = channelId, players = {} }
		channels[bucket] = channel
	end

	local success, failure = pcall(AddPlayerToVoiceChannel, channel.id, playerSource)
	if not success then
		deleteEmptyChannel(bucket)
		Volia.Logger.error(('Не вдалося підключити гравця %s до голосового каналу: %s.'):format(tostring(playerSource), tostring(failure)))
		retryLater(playerSource)
		return
	end

	channel.players[playerSource] = true
	playerBuckets[playerSource] = bucket
	Volia.Logger.info(('Гравця %s підключено до голосового каналу %s у вимірі %s, відстань — %s м.'):format(
		tostring(playerSource), tostring(channel.id), tostring(bucket), tostring(proximityDistance)
	))
end

local function scheduleReconcile(playerSource)
	-- Стан екрана публікується до завершення оновлення серверного реєстру екранів.
	SetTimeout(0, function() reconcile(playerSource) end)
end

Screens.onChange(reconcile)
State.onChange(Volia.Player.Dimension.StateKey, scheduleReconcile)

AddEventHandler('onResourceStart', function(resourceName)
	if resourceName ~= GetCurrentResourceName() then return end
	for _, playerSource in ipairs(GetPlayers()) do
		reconcile(tonumber(playerSource))
	end
end)

AddEventHandler('playerDropped', function()
	retries[source] = nil
	leave(source)
end)

AddEventHandler('onResourceStop', function(resourceName)
	if resourceName ~= GetCurrentResourceName() then return end
	stopped = true
	for _, channel in pairs(channels) do
		DeleteVoiceChannel(channel.id)
	end
	channels, playerBuckets, retries = {}, {}, {}
end)
