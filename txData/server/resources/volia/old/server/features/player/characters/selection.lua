local PhaseManager = Volia.Player.PhaseManager
local PlayerConnection = Volia.ServiceClient.Server.PlayerConnection
local State = Volia.Player.State
local playerPhase = Volia.Player.Phase
local stateKey = Volia.Player.StateKey

local function getCharacter(playerSource, characterId)
	local connection = PlayerConnection.get(playerSource)
	local normalizedId = tonumber(characterId)
	if connection == nil or normalizedId == nil or type(connection.characters) ~= 'table' then
		return nil, connection
	end

	for _, character in ipairs(connection.characters) do
		if tonumber(character.itemInstanceId) == normalizedId then
			return character, connection
		end
	end

	return nil, connection
end

local function isSelecting(playerSource)
	return State.get(playerSource, stateKey.PHASE) == playerPhase.SELECTING_CHARACTER
end

local function isSelected(playerSource, characterId)
	return State.get(playerSource, stateKey.CHARACTER_SELECTION_READY) == true
		and tostring(characterId) == State.get(playerSource, stateKey.SELECTED_CHARACTER_ID)
end

RegisterNetEvent('volia:player:character-selection:preview', function(characterId)
	local playerSource = source
	if not isSelecting(playerSource) then return end

	local character = getCharacter(playerSource, characterId)
	if character == nil then
		TriggerClientEvent('volia:player:character-selection:error', playerSource,
			'Не вдалося знайти персонажа для попереднього перегляду.')
		return
	end

	State.set(playerSource, stateKey.SELECTED_CHARACTER_ID, tostring(character.itemInstanceId), false)
	TriggerClientEvent('volia:player:character-selection:preview', playerSource, character)
end)

RegisterNetEvent('volia:player:character-selection:preview-ready', function(characterId)
	local playerSource = source
	if not isSelecting(playerSource)
		or tostring(characterId) ~= State.get(playerSource, stateKey.SELECTED_CHARACTER_ID) then
		return
	end

	local character, connection = getCharacter(playerSource, characterId)
	if character == nil or connection == nil then return end

	local selectionReady = State.get(playerSource, stateKey.CHARACTER_SELECTION_READY) == true
	if not selectionReady then
		State.set(playerSource, stateKey.CHARACTER_SELECTION_READY, true, false)
		TriggerClientEvent('volia:player:character-selection:ready', playerSource,
			connection.characters, character)
		return
	end

	TriggerClientEvent('volia:player:character-selection:changed', playerSource, character)
end)

RegisterNetEvent('volia:player:character-selection:preview-failed', function(characterId, message)
	local playerSource = source
	if not isSelecting(playerSource)
		or tostring(characterId) ~= State.get(playerSource, stateKey.SELECTED_CHARACTER_ID) then
		return
	end

	TriggerClientEvent('volia:player:character-selection:error', playerSource,
		type(message) == 'string' and message or 'Не вдалося підготувати персонажа.')
end)

RegisterNetEvent('volia:player:character-selection:play', function(characterId)
	local playerSource = source
	if not isSelecting(playerSource) then return end

	local character = getCharacter(playerSource, characterId)
	if character == nil or not isSelected(playerSource, characterId) or tonumber(character.status) ~= 3 then return end
	if not PhaseManager.transition(playerSource, playerPhase.PLAYING) then return end

	TriggerClientEvent('volia:player:character-selection:activated', playerSource, character)
end)

RegisterNetEvent('volia:player:character-selection:edit', function(characterId)
	local playerSource = source
	if not isSelecting(playerSource) then return end

	local character = getCharacter(playerSource, characterId)
	if character == nil or not isSelected(playerSource, characterId) then return end
	if tonumber(character.status) ~= 2 and tonumber(character.status) ~= 3 then return end

	TriggerClientEvent('volia:player:character-selection:editing', playerSource, character)
end)

RegisterNetEvent('volia:player:character-selection:continue', function(characterId)
	local playerSource = source
	if not isSelecting(playerSource) then return end

	local character = getCharacter(playerSource, characterId)
	if character == nil or not isSelected(playerSource, characterId) or tonumber(character.status) ~= 1 then return end

	TriggerClientEvent('volia:player:character-selection:creating', playerSource, character)
end)

RegisterNetEvent('volia:player:character-selection:create', function()
	local playerSource = source
	if not isSelecting(playerSource) then return end

	TriggerClientEvent('volia:player:character-selection:creating', playerSource)
end)

AddEventHandler('playerDropped', function()
	local playerSource = source
	State.set(playerSource, stateKey.SELECTED_CHARACTER_ID, nil, false)
	State.set(playerSource, stateKey.CHARACTER_SELECTION_READY, nil, false)
end)
