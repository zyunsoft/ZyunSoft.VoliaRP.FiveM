Volia = Volia or {}
Volia.Player = Volia.Player or {}

local LocalState = Volia.Player.LocalState or {}
Volia.Player.LocalState = LocalState

local statePrefix = 'volia:'

local function composeKey(key)
	if type(key) ~= 'string' or key == '' then
		return nil
	end

	if key:sub(1, #statePrefix) == statePrefix then
		return key
	end

	return statePrefix .. key
end

---@param key string
---@return any
function LocalState.get(key)
	local composedKey = composeKey(key)
	if composedKey == nil
		or LocalPlayer == nil
		or LocalPlayer.state == nil then
		return nil
	end

	return LocalPlayer.state[composedKey]
end

---@param key string
---@param handler fun(value: any, replicated: boolean)
---@return number
function LocalState.onChange(key, handler)
	local composedKey = composeKey(key)
	if composedKey == nil or type(handler) ~= 'function' then
		return 0
	end

	return AddStateBagChangeHandler(composedKey, nil, function(
		bagName,
		_,
		value,
		_,
		replicated)
		local playerSource = GetPlayerFromStateBagName(bagName)
		local localPlayerSource = GetPlayerServerId(PlayerId())
		if playerSource == 0 or playerSource ~= localPlayerSource then
			return
		end

		handler(value, replicated)
	end)
end
