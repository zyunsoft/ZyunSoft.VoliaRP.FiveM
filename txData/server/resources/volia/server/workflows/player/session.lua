Volia = Volia or {}
Volia.Player = Volia.Player or {}

local PlayerSession = Volia.Player.Session or {}
Volia.Player.Session = PlayerSession

local PhaseManager = Volia.Player.PhaseManager
local playerPhase = Volia.Player.Phase
local State = Volia.Player.State
local stateKey = Volia.Player.StateKey
local PlayerConnection = Volia.ServiceClient.Server.PlayerConnection
local starts = {}
local pendingOpenRequests = {}
local startSession

local function openCharacterSelection(playerSource)
	local connection = PlayerConnection.get(playerSource)
	if connection == nil or type(connection.characters) ~= 'table' then
		Volia.Logger.error(('Не вдалося відкрити вибір персонажа для гравця %s: відсутній контекст'):format(
			tostring(playerSource)))
		return false
	end

	if not PhaseManager.transition(playerSource, playerPhase.SELECTING_CHARACTER) then
		Volia.Logger.error(('Не вдалося перевести гравця %s до вибору персонажа'):format(
			tostring(playerSource)))
		return false
	end

	TriggerClientEvent('volia:player:character-selection:open', playerSource, connection.characters)
	return true
end

local function requestCharacterSelection(playerSource)
	local player = tonumber(playerSource)
	if player == nil or GetPlayerName(player) == nil then return end

	if starts[player] ~= nil then
		if pendingOpenRequests[player] ~= nil then return end

		local request = {}
		pendingOpenRequests[player] = request
		CreateThread(function()
			while pendingOpenRequests[player] == request
				and starts[player] ~= nil
				and GetPlayerName(player) ~= nil do
				Wait(100)
			end

			if pendingOpenRequests[player] ~= request then return end
			pendingOpenRequests[player] = nil
			requestCharacterSelection(player)
		end)
		return
	end

	if State.get(player, stateKey.PHASE) == playerPhase.SELECTING_CHARACTER then
		openCharacterSelection(player)
		return
	end

	startSession(player)
end

local function refreshConnection(playerSource)
	local completed = false
	local success = false
	PlayerConnection.refresh(playerSource, function(refreshed)
		success = refreshed
		completed = true
	end)

	local deadline = GetGameTimer() + 15000
	while not completed
		and GetPlayerName(playerSource) ~= nil
		and GetGameTimer() < deadline do
		Wait(100)
	end

	return completed and success
end

startSession = function(playerSource, oldID)
	local player = tonumber(playerSource)
	if player == nil then return end
	if starts[player] ~= nil then return end
	local attempt = {}
	starts[player] = attempt
	CreateThread(function()
		for retry = 1, 10 do
			if starts[player] ~= attempt or GetPlayerName(player) == nil then return end
			local success, result = pcall(function()
				if oldID ~= nil then
					if not PlayerConnection.bind(player, oldID) then return false end
					oldID = nil
				elseif PlayerConnection.get(player) == nil
					and not refreshConnection(player) then
					return false
				end
				return PlayerSession.start(player)
			end)
			if success and result then
				starts[player] = nil
				return
			end
			Volia.Logger.warn(('Не вдалося ініціалізувати гравця %s, спроба %s: %s'):format(
				tostring(player), tostring(retry), success and 'стан ще не готовий' or tostring(result)))
			Wait(1000)
		end
		if starts[player] == attempt then
			starts[player] = nil
			DropPlayer(player, 'Не вдалося підготувати ігрову сесію. Спробуйте підключитися повторно.')
		end
	end)
end

---@param playerSource number|string
---@return boolean
function PlayerSession.start(playerSource)
	local normalizedPlayerSource = tonumber(playerSource)
	if normalizedPlayerSource == nil
		or GetPlayerName(normalizedPlayerSource) == nil then
		return false
	end

	if not PhaseManager.transition(normalizedPlayerSource, playerPhase.INITIAL) then
		return false
	end

	return openCharacterSelection(normalizedPlayerSource)
end

AddEventHandler('playerJoining', function(oldID)
	startSession(source, oldID)
end)

RegisterNetEvent('volia:player:character-selection:request-open', function()
	requestCharacterSelection(source)
end)

AddEventHandler('playerDropped', function()
	local player = tonumber(source)
	starts[player] = nil
	pendingOpenRequests[player] = nil
end)

AddEventHandler('onResourceStart', function(resourceName)
	if resourceName ~= GetCurrentResourceName() then
		return
	end

	for _, rawPlayerSource in ipairs(GetPlayers()) do
		startSession(rawPlayerSource)
	end
end)
