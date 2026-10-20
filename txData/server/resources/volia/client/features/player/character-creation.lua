Volia = Volia or {}
Volia.Player = Volia.Player or {}

local active = false
local editorGender

local presentationProfile = {
	camera = {
		fov = 35.0,
		initialFocus = 'face',
		initialAngle = 0.0,
		initialElevation = 0.0,
		distance = 1.25,
		targetRightOffset = 0.1,
		horizontalSensitivity = 0.006,
		verticalSensitivity = 0.004,
		zoomStep = 0.35,
		transitionMilliseconds = 450,
		limits = { minimumDistance = 0.75, maximumDistance = 4.5, minimumElevation = -0.3, maximumElevation = 0.5 },
		focusPoints = {
			face = { boneId = 31086, distance = 1.25 },
			torso = { boneId = 24818, distance = 2.4 },
			outfit = { boneId = 11816, distance = 3.6, elevation = 0.0 },
		},
	},
	ped = {
		freeze = true,
		stopVelocity = true,
		pose = {
			kind = 'animation',
			dictionary = 'amb@world_human_stand_impatient@male@no_sign@base',
			name = 'base',
			flags = 9,
			speed = 0.0,
			frame = 0.0,
			lockAmbient = true,
			skipInWater = true,
		},
	},
}

local function updatePreview()
	if not active or Volia.Player.Character.isSpawning() then return false end
	if not Volia.Presentation.isActive('character-creation') then
		if not Volia.Presentation.start('character-creation', presentationProfile) then return false end
	end
	return Volia.Presentation.update('character-creation')
end

local function closeCreation()
	if not active then return end
	active = false
	editorGender = nil
	Volia.Player.Character.setOutfitPreview(nil)
	Volia.Player.Character.clearAppearancePreview()
	Volia.Presentation.stop('character-creation')
	Volia.World.Time.clearPresentationOverride('character-creation')
	Volia.World.Weather.clearPresentationOverride('character-creation')
end

local function openCreation(screen)
	if type(screen) ~= 'table' or screen.id ~= 'character-creation' or type(screen.data) ~= 'table' then
		closeCreation()
		return
	end
	local wasActive = active
	active = true
	editorGender = screen.data.character ~= nil and tonumber(screen.data.character.gender) or nil
	if not wasActive then Volia.Player.Character.setOutfitPreview({}) end
	Volia.World.Time.setPresentationOverride('character-creation', 12, 0, 0)
	Volia.World.Weather.setPresentationOverride('character-creation', 'EXTRASUNNY')
	if not Volia.Presentation.isActive('character-creation') then
		if not Volia.Presentation.start('character-creation', presentationProfile) then return end
	end
	if Volia.Player.Character.isSpawning() then return end
	local ped = PlayerPedId()
	if ped == 0 or not DoesEntityExist(ped) then
		Volia.Logger.warn('Екран створення персонажа відкрито без завантаженої моделі для попереднього перегляду.')
		return
	end
	if not wasActive and not IsEntityInWater(ped) then ClearPedTasksImmediately(ped) end
	updatePreview()
	Volia.Logger.info(('Відкрито створення персонажа гравця %s.'):format(tostring(GetPlayerServerId(PlayerId()))))
end

Volia.UI.registerScreen('character-creation', {
	focus = true,
	hideRadar = true,
	suppressNativeFrontend = true,
	disableControls = true,
	onState = openCreation,
	onClose = closeCreation,
	onFrame = updatePreview,
})

RegisterNUICallback('character-creation-outfit-preview', function(data, callback)
    if not active or type(data) ~= 'table' then callback({ok = false}) return end
    if data.visible ~= true then
        Volia.Player.Character.setOutfitPreview({})
        callback({ok = true})
        return
    end
    if data.useEquipped == true then
        Volia.Player.Character.setOutfitPreview(nil)
        callback({ok = true})
        return
    end
    local preset
    for _, item in ipairs(Volia.Player.StarterOutfits) do
        if item.code == data.code and item.gender == editorGender then preset = item break end
    end
    if preset == nil then callback({ok = false}) return end
    Volia.Player.Character.setOutfitPreview(preset.items, Volia.Player.CharacterModels.byGender[preset.gender])
    if data.frame == true then
		Volia.Presentation.focus('character-creation', 'outfit')
		updatePreview()
    end
    callback({ok = true})
end)

RegisterNUICallback('character-creation-appearance-preview', function(data, callback)
	if active and type(data) == 'table' and type(data.values) == 'table' then
		Volia.Player.Character.applyAppearanceValues(data.values, function(requestId)
			TriggerServerEvent('volia:player:character-creation:appearance', data.values, requestId)
		end)
	end
	callback({ ok = true })
end)

local completionCallback
RegisterNUICallback('character-creation-complete', function(data, callback)
	if not active or completionCallback ~= nil or type(data) ~= 'table' then
		callback({ok = false, error = 'Редактор персонажа недоступний.'})
		return
	end
	completionCallback = callback
	TriggerServerEvent('volia:player:character-creation:complete', data.firstName, data.lastName, data.dateOfBirth, data.values, data.starterOutfitCode)
	SetTimeout(65000, function()
		if completionCallback ~= callback then return end
		completionCallback = nil
		callback({ok = false, error = 'Час очікування збереження вичерпано. Спробуйте ще раз.'})
	end)
end)
RegisterNetEvent('volia:player:character-creation:complete-result', function(result)
	if completionCallback == nil then return end
	local callback = completionCallback
	completionCallback = nil
	callback(result)
end)

RegisterNUICallback('character-creation-catalogs', function(data, callback)
	if not active or type(data) ~= 'table' or (data.gender ~= 1 and data.gender ~= 2) then
		callback({})
		return
	end

	CreateThread(function()
		local modelName = Volia.Player.CharacterModels.byGender[data.gender]
		if modelName == nil then
			callback({})
			return
		end
		local expectedModel = GetHashKey(modelName)
		local deadline = GetGameTimer() + 10000
		local ped = PlayerPedId()
		while active and (ped == 0 or not DoesEntityExist(ped) or GetEntityModel(ped) ~= expectedModel)
			and GetGameTimer() < deadline do
			Wait(50)
			ped = PlayerPedId()
		end
		if not active or ped == 0 or not DoesEntityExist(ped) or GetEntityModel(ped) ~= expectedModel then
			callback({})
			return
		end

		local catalogs = Volia.Player.Appearance.getStandardCatalogs(modelName, ped, data.gender)
		callback(catalogs or {})
	end)
end)

AddEventHandler('onClientResourceStop', function(resourceName)
	if resourceName == GetCurrentResourceName() then closeCreation() end
end)
