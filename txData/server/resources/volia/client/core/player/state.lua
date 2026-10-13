Volia = Volia or {}
Volia.Player = Volia.Player or {}

local State = Volia.Player.State or {}
Volia.Player.State = State

local statePrefix = 'volia:'

local function composeKey(key)
	if key:sub(1, #statePrefix) == statePrefix then
		return key
	end

	return statePrefix .. key
end

---@param playerServerId number
---@param key string
---@return any
function State.getPlayer(playerServerId, key)
	local player = Player(playerServerId)
	if player == nil then return nil end
	return player.state[composeKey(key)]
end

---@param key string
---@param handler fun(playerServerId: number, value: any, replicated: boolean)
---@return number
function State.onPlayerChange(key, handler)
	return AddStateBagChangeHandler(composeKey(key), nil, function(
		bagName,
		_,
		value,
		_,
		replicated)
		local playerServerId = tonumber(bagName:match('^player:(%d+)$'))
		if playerServerId == nil then return end

		-- Під час native-обробника state bag ще містить попереднє значення.
		CreateThread(function()
			Wait(0)
			handler(playerServerId, value, replicated)
		end)
	end)
end
