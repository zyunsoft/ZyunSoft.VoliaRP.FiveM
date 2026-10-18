Volia = Volia or {}
Volia.Player = Volia.Player or {}

local selectionActive = false
local selectedCharacterId
local camera
local wasInvincible
local cameraDistance = 3.2
local cameraHeight = 1.7
local cameraTargetHeight = 0.0

local function closeSelection()
	if not selectionActive then return end
	selectionActive = false
	selectedCharacterId = nil
	SetPlayerInvincible(PlayerId(), wasInvincible == true)
	wasInvincible = nil
	if camera ~= nil then
		Volia.Player.Character.releasePreviewCamera(camera)
		camera = nil
	end
	local ped = PlayerPedId()
	if ped ~= 0 and DoesEntityExist(ped) then
		FreezeEntityPosition(ped, false)
	end
end

local function updateCamera()
	if Volia.Player.Character.isSpawning() then return end
	local ped = PlayerPedId()
	if ped == 0 or not DoesEntityExist(ped) then return end
	FreezeEntityPosition(ped, not IsEntityInWater(ped))
	SetPlayerInvincible(PlayerId(), true)
	if camera == nil then return end
	local time = GetGameTimer() / 1000
	local horizontalOffset = math.sin(time * 0.18) * 0.3
	local height = cameraHeight + math.sin(time * 0.7) * 0.05
	local position = GetOffsetFromEntityInWorldCoords(ped, horizontalOffset, cameraDistance, height)
	local target = GetOffsetFromEntityInWorldCoords(ped, 0.0, 0.0, cameraTargetHeight)
	SetCamCoord(camera, position.x, position.y, position.z)
	PointCamAtCoord(camera, target.x, target.y, target.z)
end

local function openCamera()
	if not selectionActive then return end
	local ped = PlayerPedId()
	if ped == 0 or not DoesEntityExist(ped) then return end
	if camera == nil then
		camera = CreateCam('DEFAULT_SCRIPTED_CAMERA', true)
		if camera == nil or camera == 0 then
			camera = nil
			Volia.Logger.error('Не вдалося створити камеру вибору персонажа.')
			return
		end
		SetCamFov(camera, 45.0)
		SetCamActive(camera, true)
		RenderScriptCams(true, true, 500, true, true)
	end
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
	if not wasActive then wasInvincible = GetPlayerInvincible(PlayerId()) end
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
