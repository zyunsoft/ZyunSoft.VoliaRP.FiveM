Volia = Volia or {}
Volia.Player = Volia.Player or {}
local State = {}
Volia.Player.State = State
local statePrefix = 'volia:'
local stateKeys = { USER_ID = 'userId', SELECTED_CHARACTER_ID = 'player:selectedCharacterId' }

function State.key(key)
	if key:sub(1, #statePrefix) == statePrefix then
		return key
	end

	return statePrefix .. key
end

---@param playerSource number
---@param key string
---@return any
function State.get(playerSource, key)
	local player = Player(playerSource)
	if player == nil then
		return nil
	end

	return player.state[State.key(key)]
end

---@param playerSource number
---@param key string
---@param value any
---@param replicate boolean|nil
---@return boolean
function State.set(playerSource, key, value, replicate)
	local player = Player(playerSource)
	if player == nil then
		Volia.Logger.error(('Не вдалося записати state %s: гравця %s немає.'):format(key, tostring(playerSource)))
		return false
	end

	player.state:set(State.key(key), value, replicate == true)
	return true
end

---@param key string
---@param handler fun(playerSource: number, value: any, replicated: boolean)
---@return number
function State.onChange(key, handler)
	return AddStateBagChangeHandler(State.key(key), nil, function(bagName, _, value, _, replicated)
		local playerSource = GetPlayerFromStateBagName(bagName)
		if playerSource == 0 then
			return
		end

		handler(playerSource, value, replicated)
	end)
end

---@param playerSource number
---@return string|nil
function State.getUserId(playerSource)
	return State.get(playerSource, stateKeys.USER_ID)
end

---@param playerSource number
---@param userId number|string
---@return boolean
function State.setUserId(playerSource, userId)
	return State.set(playerSource, stateKeys.USER_ID, tostring(userId), false)
end

---@param playerSource number
---@return string|nil
function State.getSelectedCharacterId(playerSource)
	return State.get(playerSource, stateKeys.SELECTED_CHARACTER_ID)
end

---@param playerSource number
---@param characterId string|nil
---@return boolean
function State.setSelectedCharacterId(playerSource, characterId)
	return State.set(playerSource, stateKeys.SELECTED_CHARACTER_ID, characterId ~= nil and tostring(characterId) or nil, false)
end
