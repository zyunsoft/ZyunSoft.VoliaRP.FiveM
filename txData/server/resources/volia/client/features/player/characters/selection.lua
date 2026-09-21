local PlayerCharacter = Volia.Player.Character
local PlayerAppearance = Volia.Player.Appearance

local characters = {}
local selectionOpen = false
local characterSpawned = false
local currentCharacter
local currentOpening
local currentPreparation

local function getCharacterSelectionCamera()
	return Volia.Player.CharacterSelectionCamera
end

local function isCurrent()
	return selectionOpen and NetworkIsPlayerActive(PlayerId())
end

local function identifier(character)
	return character ~= nil and character.itemInstanceId or nil
end

local function sendUiMessage(messageType, payload)
	SendNUIMessage({
		type = messageType,
		payload = payload,
	})
end

local function openSelectionInterface(character, closeBaseLoadingScreen)
	SetNuiFocus(true, true)
	sendUiMessage('character-selection:open', {
		characters = characters,
		selectedCharacterId = identifier(character),
	})
	if closeBaseLoadingScreen then
		ShutdownLoadingScreen()
	end
	ShutdownLoadingScreenNui()
end

local function prepareCharacter(character)
	if type(character) ~= 'table' or not isCurrent() then return false end

	local ready = false
	local preparationStage = 'спавн'
	local attempt = {}
	currentPreparation = attempt
	CreateThread(function()
		local isAttemptCurrent = function()
			return attempt == currentPreparation and isCurrent()
		end
		local position = {
			x = character.positionX,
			y = character.positionY,
			z = character.positionZ,
			heading = character.positionHeading,
		}
		local firstSpawn = not characterSpawned

		if firstSpawn then
			ready = PlayerCharacter.spawnAt(position, character.gender, isAttemptCurrent)
			if ready then characterSpawned = true end
		else
			preparationStage = 'модель'
			ready = PlayerCharacter.applyModel(character.gender, isAttemptCurrent)
		end
		if ready then
			preparationStage = 'зовнішність'
			ready = PlayerAppearance.apply(character, isAttemptCurrent)
		end
		if ready and not firstSpawn then
			preparationStage = 'позиція'
			ready = PlayerCharacter.moveTo(position, isAttemptCurrent)
		end
		if ready then
			preparationStage = 'камера'
			local camera = getCharacterSelectionCamera()
			ready = camera ~= nil and camera.open(PlayerPedId()) == true
		end
		if not ready then
			if not isAttemptCurrent() then return end
			print(('[volia] Не вдалося підготувати персонажа %s до вибору (етап: %s).'):format(
				tostring(identifier(character)), preparationStage))
			TriggerServerEvent('volia:player:character-selection:preview-failed', identifier(character),
				'Не вдалося підготувати персонажа.')
			return
		end
		if not isAttemptCurrent() then return end

		currentCharacter = character
		TriggerServerEvent('volia:player:character-selection:preview-ready', identifier(character))
	end)
end

local function requestFirstCharacter()
	local opening = {}
	currentOpening = opening
	CreateThread(function()
		local deadline = GetGameTimer() + 30000
		while currentOpening == opening
			and selectionOpen
			and not NetworkIsPlayerActive(PlayerId())
			and GetGameTimer() < deadline do
			Wait(100)
		end

		if currentOpening ~= opening or not selectionOpen then return end
		if not NetworkIsPlayerActive(PlayerId()) then
			print('[volia] Клієнт не став мережево активним для вибору персонажа протягом 30 секунд.')
			return
		end

		local character = characters[1]
		if type(character) ~= 'table' or identifier(character) == nil then
			print('[volia] Немає доступного персонажа для автоматичного спавну.')
			return
		end

		TriggerServerEvent('volia:player:character-selection:preview', identifier(character))
	end)
end

RegisterNetEvent('volia:player:character-selection:open', function(payload)
	if source ~= 65535 or type(payload) ~= 'table' then return end
	if selectionOpen then
		characters = payload
		if #characters == 0 then
			openSelectionInterface(nil, false)
		else
			openSelectionInterface(currentCharacter or characters[1], false)
		end
		return
	end
	selectionOpen = true
	characterSpawned = false
	currentCharacter = nil
	currentPreparation = nil
	if Volia.Interface ~= nil and Volia.Interface.Map ~= nil then
		Volia.Interface.Map.setVisible(false)
	end
	characters = payload
	if #characters == 0 then
		openSelectionInterface(nil, true)
		return
	end

	requestFirstCharacter()
end)

RegisterNetEvent('volia:player:character-selection:preview', function(character)
	if source ~= 65535 or not isCurrent() then return end
	prepareCharacter(character)
end)

RegisterNetEvent('volia:player:character-selection:ready', function(payload, character)
	if source ~= 65535 or not isCurrent() then return end
	characters = payload or characters
	openSelectionInterface(character, false)
end)

RegisterNetEvent('volia:player:character-selection:changed', function(character)
	if source ~= 65535 or not isCurrent() then return end
	currentCharacter = character
	sendUiMessage('character-selection:previewed', character)
end)

RegisterNetEvent('volia:player:character-selection:activated', function(character)
	if source ~= 65535 then return end
	selectionOpen = false
	currentCharacter = nil
	currentOpening = nil
	currentPreparation = nil
	local camera = getCharacterSelectionCamera()
	if camera ~= nil then camera.close() end
	SetNuiFocus(false, false)
	sendUiMessage('character-selection:activated', character)
end)

RegisterNetEvent('volia:player:character-selection:editing', function(character)
	if source ~= 65535 then return end
	sendUiMessage('character-selection:editing', character)
end)

RegisterNetEvent('volia:player:character-selection:creating', function()
	if source ~= 65535 then return end
	sendUiMessage('character-selection:creating', nil)
end)

RegisterNetEvent('volia:player:character-selection:error', function(message)
	if source ~= 65535 then return end
	sendUiMessage('character-selection:error', { message = message })
end)

RegisterNUICallback('character-selection-preview', function(data, callback)
	if type(data) == 'table' and data.characterId ~= nil then
		TriggerServerEvent('volia:player:character-selection:preview', data.characterId)
	end
	callback({ ok = true })
end)

RegisterNUICallback('character-selection-play', function(data, callback)
	if type(data) == 'table' and data.characterId ~= nil then
		TriggerServerEvent('volia:player:character-selection:play', data.characterId)
	end
	callback({ ok = true })
end)

RegisterNUICallback('character-selection-edit', function(data, callback)
	if type(data) == 'table' and data.characterId ~= nil then
		TriggerServerEvent('volia:player:character-selection:edit', data.characterId)
	end
	callback({ ok = true })
end)

RegisterNUICallback('character-selection-continue', function(data, callback)
	if type(data) == 'table' and data.characterId ~= nil then
		TriggerServerEvent('volia:player:character-selection:continue', data.characterId)
	end
	callback({ ok = true })
end)

RegisterNUICallback('character-selection-create', function(_, callback)
	TriggerServerEvent('volia:player:character-selection:create')
	callback({ ok = true })
end)

RegisterNUICallback('character-selection-ready', function(_, callback)
	TriggerServerEvent('volia:player:character-selection:request-open')
	callback({ ok = true })
end)

AddEventHandler('onClientResourceStart', function(resourceName)
	if resourceName ~= GetCurrentResourceName() then return end
	TriggerServerEvent('volia:player:character-selection:request-open')
end)
