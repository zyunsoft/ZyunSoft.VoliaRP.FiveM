Volia = Volia or {}
Volia.Player = Volia.Player or {}

local PlayerSession = Volia.Player.Session or {}
Volia.Player.Session = PlayerSession

local PhaseManager = Volia.Player.PhaseManager
local playerPhase = Volia.Player.Phase

---@param playerSource number|string
---@return boolean
function PlayerSession.start(playerSource)
	local normalizedPlayerSource = tonumber(playerSource)
	if normalizedPlayerSource == nil
		or GetPlayerName(normalizedPlayerSource) == nil then
		return false
	end

	return PhaseManager.transition(
		normalizedPlayerSource,
		playerPhase.INITIAL)
end

AddEventHandler('playerJoining', function()
	PlayerSession.start(source)
end)

AddEventHandler('onServerResourceStart', function(resourceName)
	if resourceName ~= GetCurrentResourceName() then
		return
	end

	for _, rawPlayerSource in ipairs(GetPlayers()) do
		PlayerSession.start(rawPlayerSource)
	end
end)
