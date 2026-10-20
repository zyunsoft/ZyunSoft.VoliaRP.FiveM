Volia = Volia or {}
Volia.Player = Volia.Player or {}

local selectionActive = false
local selectedCharacterId

local presentationProfile = {
	camera = {
		fov = 45.0,
		initialFocus = 'character',
		initialAngle = 0.0,
		initialElevation = math.atan(1.7 / 3.2),
		distance = math.sqrt(3.2 * 3.2 + 1.7 * 1.7),
		transitionMilliseconds = 500,
		idleMotion = { rightAmplitude = 0.3, rightSpeed = 0.18, heightAmplitude = 0.05, heightSpeed = 0.7 },
		focusPoints = { character = { offset = { x = 0.0, y = 0.0, z = 0.0 } } },
	},
	ped = { freeze = true, invincible = true, restoreFrozen = false },
}

local function closeSelection()
	if not selectionActive then return end
	selectionActive = false
	selectedCharacterId = nil
	Volia.Presentation.stop('character-selection')
end

local function updateCamera()
	if Volia.Player.Character.isSpawning() then return end
	local ped = PlayerPedId()
	if ped == 0 or not DoesEntityExist(ped) then return end
	if not Volia.Presentation.isActive('character-selection') then
		if not Volia.Presentation.start('character-selection', presentationProfile) then return end
	end
	Volia.Presentation.update('character-selection')
end

local function openCamera()
	if not selectionActive then return end
	updateCamera()
end

local function openSelection(screen)
	if type(screen) ~= 'table' or screen.id ~= 'character-selection' or type(screen.data) ~= 'table' then
		closeSelection()
		return
	end

	local wasActive = selectionActive
	local previousCharacterId = selectedCharacterId
	local selection = screen.data
	selectionActive = true
	selectedCharacterId = selection.selectedCharacterId
	if not wasActive or previousCharacterId ~= selectedCharacterId then
		Volia.Logger.info(('Відкрито екран вибору персонажа гравця %s: персонаж=%s.'):format(
			tostring(GetPlayerServerId(PlayerId())), tostring(selectedCharacterId)))
	end
	openCamera()
end

Volia.UI.registerScreen('character-selection', {
	focus = true,
	hideRadar = true,
	suppressNativeFrontend = true,
	disableControls = true,
	onState = openSelection,
	onClose = closeSelection,
	onFrame = updateCamera,
})

AddEventHandler('volia:player:character:spawned', openCamera)

RegisterNUICallback('character-selection-preview', function(data, callback)
	if selectionActive
		and type(data) == 'table'
		and type(data.characterId) == 'string'
		and type(data.requestId) == 'number' then
		TriggerServerEvent('volia:player:character:select', data.characterId, data.requestId)
	end
	callback({ ok = true })
end)

RegisterNUICallback('character-selection-play', function(data, callback)
	if selectionActive and type(data) == 'table' and type(data.characterId) == 'string' then
		TriggerServerEvent('volia:player:character:play', data.characterId)
	end
	callback({ ok = true })
end)


RegisterNUICallback('character-selection-create', function(data, callback)
	if type(data) ~= 'table' or (data.gender ~= 1 and data.gender ~= 2) then
		Volia.Logger.warn('Відхилено NUI-запит створення персонажа без коректно обраної статі.')
		callback({ ok = false })
		return
	end
	TriggerServerEvent('volia:player:character-selection:create', data.gender)
	callback({ ok = true })
end)

RegisterNUICallback('character-creation-back', function(_, callback)
	Volia.Logger.info('NUI запросила повернення до вибору персонажа.')
	TriggerServerEvent('volia:player:character-creation:back')
	callback({ ok = true })
end)

RegisterNUICallback('character-selection-continue', function(data, callback)
	if type(data) == 'table' and type(data.characterId) == 'string' then
		TriggerServerEvent('volia:player:character-selection:continue', data.characterId)
	end
	callback({ ok = true })
end)

RegisterNUICallback('character-selection-edit', function(data, callback)
	if type(data) == 'table' and type(data.characterId) == 'string' then
		TriggerServerEvent('volia:player:character-selection:edit', data.characterId)
	end
	callback({ ok = true })
end)

AddEventHandler('onClientResourceStop', function(resourceName)
	if resourceName == GetCurrentResourceName() then closeSelection() end
end)
