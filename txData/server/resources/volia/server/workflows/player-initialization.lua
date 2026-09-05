Volia = Volia or {}
Volia.Player = Volia.Player or {}

local PlayerInitialization = Volia.Player.Initialization or {}
Volia.Player.Initialization = PlayerInitialization

local PersonalDimensions = Volia.PersonalDimensions
local PlayerReady = Volia.Player.Ready
local State = Volia.Player.State
local playerResetEvent = 'volia:player:reset'
local playerInitializationEvent = 'volia:player:initialize'
local initializedPlayers = {}

---@param playerSource number|string
---@return boolean
function PlayerInitialization.initialize(playerSource)
	local normalizedPlayerSource = tonumber(playerSource)
	if normalizedPlayerSource == nil
		or GetPlayerName(normalizedPlayerSource) == nil then
		return false
	end

	State.resetPlayer(normalizedPlayerSource)
	if PersonalDimensions.assign(normalizedPlayerSource) == nil then
		if Volia.Logger ~= nil and Volia.Logger.error ~= nil then
			Volia.Logger.error(
				('Не вдалося призначити персональний вимір гравцю %s'):format(
					tostring(normalizedPlayerSource)))
		end

		return false
	end

	initializedPlayers[normalizedPlayerSource] = true
	if PlayerReady.isReady(normalizedPlayerSource) then
		TriggerClientEvent(playerResetEvent, normalizedPlayerSource)
	end

	return true
end

RegisterNetEvent(playerInitializationEvent)
AddEventHandler(playerInitializationEvent, function()
	PlayerInitialization.initialize(source)
end)

PlayerReady.onReady(function(playerSource)
	if initializedPlayers[playerSource] then
		TriggerClientEvent(playerResetEvent, playerSource)
	end
end)

AddEventHandler('playerJoining', function()
	PlayerInitialization.initialize(source)
end)

AddEventHandler('onServerResourceStart', function(resourceName)
	if resourceName ~= GetCurrentResourceName() then
		return
	end

	for _, rawPlayerSource in ipairs(GetPlayers()) do
		PlayerInitialization.initialize(rawPlayerSource)
	end
end)

AddEventHandler('playerDropped', function()
	initializedPlayers[tonumber(source)] = nil
end)
