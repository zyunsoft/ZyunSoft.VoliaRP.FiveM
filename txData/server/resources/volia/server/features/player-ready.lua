Volia = Volia or {}
Volia.Player = Volia.Player or {}

local PlayerReady = Volia.Player.Ready or {}
Volia.Player.Ready = PlayerReady

local playerClientReadyEvent = 'volia:player:client-ready'
local playerReadyRequestEvent = 'volia:player:ready-request'
local readyPlayers = {}
local readyHandlers = {}

---@param playerSource number|string
---@return boolean
function PlayerReady.isReady(playerSource)
	local normalizedPlayerSource = tonumber(playerSource)
	return normalizedPlayerSource ~= nil
		and readyPlayers[normalizedPlayerSource] == true
end

---@param handler fun(playerSource: number)
---@return integer
function PlayerReady.onReady(handler)
	readyHandlers[#readyHandlers + 1] = handler
	return #readyHandlers
end

---@param playerSource number|string
---@return boolean
function PlayerReady.request(playerSource)
	local normalizedPlayerSource = tonumber(playerSource)
	if normalizedPlayerSource == nil
		or GetPlayerName(normalizedPlayerSource) == nil then
		return false
	end

	TriggerClientEvent(playerReadyRequestEvent, normalizedPlayerSource)
	return true
end

RegisterNetEvent(playerClientReadyEvent)
AddEventHandler(playerClientReadyEvent, function()
	local normalizedPlayerSource = tonumber(source)
	if normalizedPlayerSource == nil then
		return
	end

	readyPlayers[normalizedPlayerSource] = true
	for _, handler in ipairs(readyHandlers) do
		handler(normalizedPlayerSource)
	end
end)

AddEventHandler('playerDropped', function()
	readyPlayers[tonumber(source)] = nil
end)

AddEventHandler('onServerResourceStart', function(resourceName)
	if resourceName ~= GetCurrentResourceName() then
		return
	end

	for _, rawPlayerSource in ipairs(GetPlayers()) do
		PlayerReady.request(rawPlayerSource)
	end
end)
