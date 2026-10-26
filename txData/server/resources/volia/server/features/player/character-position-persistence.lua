Volia = Volia or {}
Volia.Player = Volia.Player or {}

local State = Volia.Player.State
local Client = Volia.ServiceClient.Core.Client
local active = {}
local observedTimes = {}
local lastGameTimer = GetGameTimer()
local serverClockMilliseconds = os.time() * 1000
local pending = {}
local busy = false
local elapsed = 0
local saveIntervalMilliseconds = 30000
local sampleIntervalMilliseconds = 1000
local inFlight
local stopping = false
local journalKey = 'player:character-positions:pending'
local maximumBatchSize = 4096

local function finite(value)
	return type(value) == 'number' and value == value and value ~= math.huge and value ~= -math.huge
end

-- Resource shutdown cannot await HTTP callbacks. Keep the same queue durable locally.
local function persistQueue()
	local positions = {}
	for id, item in pairs(inFlight or {}) do positions[id] = item.position end
	for id, item in pairs(pending) do positions[id] = item.position end
	if next(positions) == nil then DeleteResourceKvp(journalKey)
	else SetResourceKvp(journalKey, json.encode(positions)) end
end

local savedQueue = GetResourceKvpString(journalKey)
if savedQueue then
	local ok, positions = pcall(json.decode, savedQueue)
	if ok and type(positions) == 'table' then
		for id, position in pairs(positions) do
			if type(id) == 'string' and type(position) == 'table' and position.characterId == id
				and finite(position.x) and finite(position.y) and finite(position.z) and finite(position.heading)
				and finite(position.observedAtUnixMilliseconds) then
				pending[id] = { position = position }
				observedTimes[id] = position.observedAtUnixMilliseconds
			end
		end
	else Volia.Logger.error('Не вдалося прочитати локальну чергу позицій персонажів.') end
end

local function currentTimestamp()
	local gameTimer = GetGameTimer()
	-- GetGameTimer wraps; carry its modular delta and re-anchor to the server wall clock.
	local elapsedMilliseconds = (gameTimer - lastGameTimer) % 4294967296
	lastGameTimer = gameTimer
	serverClockMilliseconds = math.max(serverClockMilliseconds + elapsedMilliseconds, os.time() * 1000)
	return serverClockMilliseconds
end

local function sample(playerSource, entry)
	-- Координати приймаються лише від сесії, яка успішно перейшла до гри.
	if GetPlayerRoutingBucket(playerSource) ~= 0 then
		entry.last = nil
		return nil
	end
	local ped = GetPlayerPed(playerSource)
	if ped == nil or ped == 0 or not DoesEntityExist(ped) then return entry.last end
	local position = GetEntityCoords(ped)
	local heading = GetEntityHeading(ped)
	if position == nil or not finite(position.x) or not finite(position.y) or not finite(position.z) or not finite(heading) then
		return entry.last
	end
	local observedAt = math.max(currentTimestamp(), (observedTimes[entry.characterId] or 0) + 1)
	observedTimes[entry.characterId] = observedAt
	entry.last = {characterId = entry.characterId, x = position.x, y = position.y, z = position.z, heading = heading % 360,
		observedAtUnixMilliseconds = observedAt}
	return entry.last
end

local function updateConnection(playerSource, entry, position)
	if entry == nil or active[playerSource] ~= entry then return end
	local connection = Volia.ServiceClient.Server.PlayerConnection.get(playerSource)
	if connection == nil then return end
	for _, character in ipairs(connection.characters or {}) do
		if character.id == position.characterId then
			character.positionX, character.positionY, character.positionZ = position.x, position.y, position.z
			character.positionHeading = position.heading
			break
		end
	end
end

local function flush()
	if stopping or busy or next(pending) == nil then return end
	local batch = {}
	local positions = {}
	for id, item in pairs(pending) do
		batch[id] = item
		positions[#positions + 1] = item.position
		pending[id] = nil
		if #positions >= maximumBatchSize then break end
	end
	busy = true
	inFlight = batch
	persistQueue()
	Client.execute({scope = 'server', operation = 'server.characters.positions.save',
		path = '/api/fivem/server/characters/positions', method = 'PUT', body = {positions = positions}}, function(response, error)
		busy = false
		inFlight = nil
		local confirmed = {}
		local validResponse = type(response) == 'table' and type(response.updatedCharacterIds) == 'table'
		if validResponse then
			for _, id in ipairs(response.updatedCharacterIds) do
				if type(id) ~= 'string' or batch[id] == nil or confirmed[id] then validResponse = false break end
				confirmed[id] = true
			end
			validResponse = validResponse and response.updated == #response.updatedCharacterIds
		end
		if error ~= nil or not validResponse then
			-- Зберігаємо новіші координати, якщо гравці перемістилися під час виконання запиту.
			for id, item in pairs(batch) do if pending[id] == nil then pending[id] = item end end
			persistQueue()
			Volia.Logger.error(('Не вдалося зберегти позиції персонажів: %s'):format(error and error.message or 'некоректна відповідь сервісу'))
			return
		end
		persistQueue()
		for id in pairs(confirmed) do
			local item = batch[id]
			updateConnection(item.source, item.entry, item.position)
		end
		-- Збереження після виходу під час цього запиту не має чекати наступного інтервалу.
		flush()
	end)
end

Volia.Player.CharacterPositionPersistence = {}

function Volia.Player.CharacterPositionPersistence.suspend(playerSource)
	playerSource = tonumber(playerSource)
	local entry = active[playerSource]
	if entry == nil then return nil end
	local position = sample(playerSource, entry)
	if position == nil then return nil end
	pending[entry.characterId] = {source = playerSource, entry = entry, position = position}
	updateConnection(playerSource, entry, position)
	active[playerSource] = nil
	flush()
	return position
end

-- Локальна серверна подія: не реєструйте її як мережеву подію, доступну клієнту.
AddEventHandler('volia:player:character:playing', function(playerSource, characterId)
	if type(characterId) ~= 'string' or characterId == '' then return end
	local entry = {characterId = characterId}
	active[tonumber(playerSource)] = entry
	sample(tonumber(playerSource), entry)
end)

AddEventHandler('playerDropped', function()
	local playerSource = tonumber(source)
	local entry = active[playerSource]
	if entry == nil then return end
	local position = sample(playerSource, entry)
	if position ~= nil then pending[entry.characterId] = {source = playerSource, entry = entry, position = position} end
	active[playerSource] = nil
	flush()
end)

local currentResourceName = GetCurrentResourceName()
AddEventHandler('onResourceStop', function(resourceName)
	if resourceName ~= currentResourceName then return end

	stopping = true
	for playerSource, entry in pairs(active) do
		local position = sample(playerSource, entry)
		if position ~= nil then
			pending[entry.characterId] = {source = playerSource, entry = entry, position = position}
		end
	end
	persistQueue()
end)

CreateThread(function()
	flush() -- Replay a previous resource stop through the existing service client.
	while not stopping do
		Wait(sampleIntervalMilliseconds)
		elapsed = elapsed + sampleIntervalMilliseconds
		for playerSource, entry in pairs(active) do
			-- Новий вибір або персонаж не має повторно використовувати попередню ігрову сесію.
			if State.getSelectedCharacterId(playerSource) ~= entry.characterId then
				active[playerSource] = nil
			else
				local position = sample(playerSource, entry)
				if elapsed >= saveIntervalMilliseconds and position ~= nil then
					pending[entry.characterId] = {source = playerSource, entry = entry, position = position}
				end
			end
		end
		if elapsed >= saveIntervalMilliseconds then
			elapsed = 0
			flush()
		end
	end
end)
