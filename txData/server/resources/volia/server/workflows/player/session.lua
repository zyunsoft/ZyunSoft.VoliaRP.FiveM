Volia = Volia or {}
Volia.Player = Volia.Player or {}

local PlayerSession = Volia.Player.Session or {}
Volia.Player.Session = PlayerSession

local PhaseManager = Volia.Player.PhaseManager
local playerPhase = Volia.Player.Phase
local PlayerConnection = Volia.ServiceClient.Server.PlayerConnection
local starts = {}

local function startSession(playerSource, oldID)
	local player = tonumber(playerSource)
	if player == nil then return end
	local attempt = {}
	starts[player] = attempt
	CreateThread(function()
		for retry = 1, 10 do
			if starts[player] ~= attempt or GetPlayerName(player) == nil then return end
			local success, result = pcall(function()
				if oldID ~= nil then
					if not PlayerConnection.bind(player, oldID) then return false end
					oldID = nil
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

	return PhaseManager.transition(
		normalizedPlayerSource,
		playerPhase.INITIAL)
end

AddEventHandler('playerJoining', function(oldID)
	startSession(source, oldID)
end)

AddEventHandler('playerDropped', function()
	starts[tonumber(source)] = nil
end)

AddEventHandler('onServerResourceStart', function(resourceName)
	if resourceName ~= GetCurrentResourceName() then
		return
	end

	for _, rawPlayerSource in ipairs(GetPlayers()) do
		startSession(rawPlayerSource)
	end
end)
