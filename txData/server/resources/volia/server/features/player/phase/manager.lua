Volia = Volia or {}
Volia.Player = Volia.Player or {}

local PhaseManager = Volia.Player.PhaseManager or {}
Volia.Player.PhaseManager = PhaseManager

local State = Volia.Player.State
local stateKey = Volia.Player.StateKey
local playerPhase = Volia.Player.Phase
local enterHandlers = {}

local function normalizePlayerSource(playerSource)
	local normalizedPlayerSource = tonumber(playerSource)
	if normalizedPlayerSource == nil
		or GetPlayerName(normalizedPlayerSource) == nil then
		return nil
	end

	return normalizedPlayerSource
end

local function isSupportedPhase(phase)
	for _, supportedPhase in pairs(playerPhase) do
		if supportedPhase == phase then
			return true
		end
	end

	return false
end

---@param phase string
---@param handler fun(playerSource: number): boolean
---@return boolean
function PhaseManager.registerEnterHandler(phase, handler)
	if not isSupportedPhase(phase) or type(handler) ~= 'function' then
		return false
	end

	if enterHandlers[phase] ~= nil then
		return false
	end

	enterHandlers[phase] = handler
	return true
end

---@param playerSource number|string
---@param phase string
---@return boolean
function PhaseManager.transition(playerSource, phase)
	local normalizedPlayerSource = normalizePlayerSource(playerSource)
	if normalizedPlayerSource == nil or not isSupportedPhase(phase) then
		return false
	end

	local enterHandler = enterHandlers[phase]
	if enterHandler ~= nil then
		local success, result = pcall(enterHandler, normalizedPlayerSource)
		if not success or result ~= true then
			if not success
				and Volia.Logger ~= nil
				and Volia.Logger.error ~= nil then
				Volia.Logger.error(
					('Не вдалося виконати вхід у фазу %s для гравця %s: %s'):format(
						tostring(phase),
						tostring(normalizedPlayerSource),
						tostring(result)))
			end

			return false
		end
	end

	return State.set(
		normalizedPlayerSource,
		stateKey.PHASE,
		phase,
		true)
end
