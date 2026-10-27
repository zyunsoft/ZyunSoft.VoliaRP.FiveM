local channels = {}
local Registry = {}
Volia.Voice.Channels = Registry

local function invoke(name, callback, ...)
	local ok, result = pcall(callback, ...)
	if not ok then Volia.Logger.error(('Голос: %s: %s'):format(name, tostring(result))) end
	return ok, result
end

function Registry.cleanup()
	for key, channel in pairs(channels) do
		if next(channel.players) == nil and invoke('видалення каналу', DeleteVoiceChannel, channel.id) then
			channels[key] = nil
		end
	end
end

function Registry.leave(key, player)
	local channel = channels[key]
	if not channel or not channel.players[player] then return true end
	if GetPlayerName(player) ~= nil then
		-- Обмежуємо старий маршрут до від'єднання, зокрема при помилці native.
		local muted = invoke('блокування передачі', SetPlayerMutedInVoiceChannel, channel.id, player, true)
		local deaf = invoke('блокування прийому', SetPlayerDeafInVoiceChannel, channel.id, player, true)
		if muted and deaf then channel.players[player] = { muted = true, deaf = true } end
		if not invoke("від'єднання учасника", RemovePlayerFromVoiceChannel, channel.id, player) then return false end
	end
	channel.players[player] = nil
	Registry.cleanup()
	return true
end

function Registry.join(key, definition, player, muted, deaf, reconnect)
	local channel = channels[key]
	if not channel then
		local ok, id = invoke('створення каналу', CreateVoiceChannel, definition.mode, definition.distance or 0)
		if not ok or type(id) ~= 'number' or id < 0 or id >= 65535 or id % 1 ~= 0 then
			Volia.Logger.error(('Голос: недоступний канал %s: %s.'):format(key, tostring(id)))
			return false
		end
		channel = { id = id, players = {} }
		channels[key] = channel
	end
	local member = channel.players[player]
	if not member or reconnect == true or member.reconnect == true then
		if member then member.reconnect = true end
		if not invoke('підключення учасника', AddPlayerToVoiceChannel, channel.id, player) then
			Registry.cleanup()
			return false
		end
		member = {}
		channel.players[player] = member
	end
	local ok = true
	if member.muted ~= muted then
		if invoke('стан передачі', SetPlayerMutedInVoiceChannel, channel.id, player, muted) then member.muted = muted
		else ok = false end
	end
	if member.deaf ~= deaf then
		if invoke('стан прийому', SetPlayerDeafInVoiceChannel, channel.id, player, deaf) then member.deaf = deaf
		else ok = false end
	end
	if not ok then Registry.leave(key, player) end
	return ok
end

function Registry.stop()
	for key, channel in pairs(channels) do
		invoke('зупинка каналу', DeleteVoiceChannel, channel.id)
		channels[key] = nil
	end
end
