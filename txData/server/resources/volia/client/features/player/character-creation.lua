Volia = Volia or {}
Volia.Player = Volia.Player or {}

local active = false
local editorGender
local camera
local focusedPart = 'face'
local orbitAngle = 0.0
local orbitElevation = 0.0
local defaultCameraDistance = 1.25
local cameraDistance = defaultCameraDistance
local cameraDistanceLimits = { minimum = 0.75, maximum = 4.5 }
local focusBones = { face = 31086, torso = 24818, outfit = 11816 }
local wasFrozen
local poseRequestId = 0
local poseDictionariesLoaded = false
local bodyPosePed
local poseLockedPed
local bodyPoseDictionary = 'amb@world_human_stand_impatient@male@no_sign@base'
local bodyPoseAnimation = 'base'

local function requestPoseDictionaries()
	if poseDictionariesLoaded then return end

	poseRequestId = poseRequestId + 1
	local requestId = poseRequestId
	bodyPosePed = nil
	RequestAnimDict(bodyPoseDictionary)

	CreateThread(function()
		local deadline = GetGameTimer() + 5000
		while not HasAnimDictLoaded(bodyPoseDictionary) do
			if requestId ~= poseRequestId or GetGameTimer() >= deadline then
				if requestId == poseRequestId then
					Volia.Logger.error('Не вдалося завантажити нерухому позу персонажа для екрана створення.')
				end
				return
			end
			Wait(0)
		end

		if requestId == poseRequestId then poseDictionariesLoaded = true end
	end)
end

local function applyStaticPose(ped)
	if not poseDictionariesLoaded then return end

	if bodyPosePed ~= ped or not IsEntityPlayingAnim(ped, bodyPoseDictionary, bodyPoseAnimation, 3) then
		TaskPlayAnim(ped, bodyPoseDictionary, bodyPoseAnimation, 8.0, -8.0, -1, 1 + 8, 0.0, true, true, true)
		bodyPosePed = ped
	end
	SetEntityAnimCurrentTime(ped, bodyPoseDictionary, bodyPoseAnimation, 0.0)
	SetEntityAnimSpeed(ped, bodyPoseDictionary, bodyPoseAnimation, 0.0)
end

local function getPed()
	local ped = PlayerPedId()
	if ped == 0 or not DoesEntityExist(ped) then return nil end
	return ped
end

local function getCameraTarget(ped)
	local pedPosition = GetEntityCoords(ped)
	local target = GetPedBoneCoords(ped, focusBones[focusedPart] or focusBones.torso, 0.0, 0.0, 0.0)
	local targetRightOffset = cameraDistance * 0.1
	local targetOffset = GetOffsetFromEntityInWorldCoords(
		ped,
		math.cos(orbitAngle) * targetRightOffset,
		-math.sin(orbitAngle) * targetRightOffset,
		0.0)
	target = vector3(
		target.x + targetOffset.x - pedPosition.x,
		target.y + targetOffset.y - pedPosition.y,
		target.z + targetOffset.z - pedPosition.z)
	local horizontalDistance = math.cos(orbitElevation) * cameraDistance
	local position = GetOffsetFromEntityInWorldCoords(
		ped,
		math.sin(orbitAngle) * horizontalDistance,
		math.cos(orbitAngle) * horizontalDistance,
		target.z - pedPosition.z + math.sin(orbitElevation) * cameraDistance)
	return position, target
end

local function ensureCamera()
	if camera ~= nil and DoesCamExist(camera) then return true end
	camera = CreateCam('DEFAULT_SCRIPTED_CAMERA', true)
	if camera == nil or camera == 0 then
		camera = nil
		Volia.Logger.error('Не вдалося створити камеру створення персонажа.')
		return false
	end
	SetCamFov(camera, 35.0)
	SetCamActive(camera, true)
	RenderScriptCams(true, true, 450, true, true)
	return true
end

local function lockPedPose(ped)
	poseLockedPed = ped
	SetPedCanPlayAmbientAnims(ped, false)
	SetPedCanPlayAmbientBaseAnims(ped, false)
	SetPedCanPlayGestureAnims(ped, false)
	SetPedCanPlayVisemeAnims(ped, false, false)
	SetPedCanPlayAmbientIdles(ped, false, false)
	SetPedCanRagdoll(ped, false)
	SetPedCanHeadIk(ped, false)
	SetPedCanArmIk(ped, false)
	SetPedCanTorsoIk(ped, false)
	SetPedCanTorsoReactIk(ped, false)
	SetPedCanUseAutoConversationLookat(ped, false)
	SetPedMoveRateOverride(ped, 0.0)
	SetBlockingOfNonTemporaryEvents(ped, true)
end

local function restorePedPose(ped)
	poseLockedPed = nil
	ClearPedTasksImmediately(ped)
	bodyPosePed = nil
	SetPedCanPlayAmbientAnims(ped, true)
	SetPedCanPlayAmbientBaseAnims(ped, true)
	SetPedCanPlayGestureAnims(ped, true)
	SetPedCanPlayVisemeAnims(ped, true, false)
	SetPedCanPlayAmbientIdles(ped, true, true)
	SetPedCanHeadIk(ped, true)
	SetPedCanArmIk(ped, true)
	SetPedCanTorsoIk(ped, true)
	SetPedCanTorsoReactIk(ped, true)
	SetPedCanUseAutoConversationLookat(ped, true)
	SetPedMoveRateOverride(ped, 1.0)
	SetBlockingOfNonTemporaryEvents(ped, false)
	SetPedCanRagdoll(ped, true)
end

local function updateCamera()
	if not active or Volia.Player.Character.isSpawning() then return end
	local ped = getPed()
	if ped == nil then return end
	if wasFrozen == nil then
		wasFrozen = IsEntityPositionFrozen(ped)
	end
	if IsEntityInWater(ped) then
		if poseLockedPed == ped then restorePedPose(ped) end
		FreezeEntityPosition(ped, false)
	else
		lockPedPose(ped)
		FreezeEntityPosition(ped, true)
		SetEntityVelocity(ped, 0.0, 0.0, 0.0)
		applyStaticPose(ped)
	end
	if not ensureCamera() then return end
	local position, target = getCameraTarget(ped)
	SetCamCoord(camera, position.x, position.y, position.z)
	PointCamAtCoord(camera, target.x, target.y, target.z)
end

local function closeCreation()
	if not active then return end
	active = false
	editorGender = nil
	Volia.Player.Character.setOutfitPreview(nil)
	Volia.Player.Character.clearAppearancePreview()
	if camera ~= nil then
		Volia.Player.Character.releasePreviewCamera(camera)
		camera = nil
	end
	local ped = getPed()
	if ped ~= nil then
		if poseLockedPed == ped then restorePedPose(ped) end
		if wasFrozen ~= nil then FreezeEntityPosition(ped, wasFrozen and not IsEntityInWater(ped)) end
	end
	poseRequestId = poseRequestId + 1
	RemoveAnimDict(bodyPoseDictionary)
	poseDictionariesLoaded = false
	bodyPosePed = nil
	Volia.World.Time.clearPresentationOverride('character-creation')
	Volia.World.Weather.clearPresentationOverride('character-creation')
	wasFrozen = nil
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
	if not wasActive then
		focusedPart = 'face'
		orbitAngle = 0.0
		orbitElevation = 0.0
		cameraDistance = 1.25
	end
	requestPoseDictionaries()
	Volia.World.Time.setPresentationOverride('character-creation', 12, 0, 0)
	Volia.World.Weather.setPresentationOverride('character-creation', 'EXTRASUNNY')
	if Volia.Player.Character.isSpawning() then return end
	local ped = getPed()
	if ped == nil then
		Volia.Logger.warn('Екран створення персонажа відкрито без завантаженої моделі для попереднього перегляду.')
		return
	end
	if wasFrozen == nil then wasFrozen = IsEntityPositionFrozen(ped) end
	if not wasActive and not IsEntityInWater(ped) then ClearPedTasksImmediately(ped) end
	if not ensureCamera() then return end
	updateCamera()
	Volia.Logger.info(('Відкрито створення персонажа гравця %s.'):format(tostring(GetPlayerServerId(PlayerId()))))
end

Volia.UI.registerScreen('character-creation', {
	focus = true,
	hideRadar = true,
	disableControls = true,
	onState = openCreation,
	onClose = closeCreation,
	onFrame = updateCamera,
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
        focusedPart = 'outfit'
        cameraDistance = 3.6
        orbitElevation = 0.0
        updateCamera()
    end
    callback({ok = true})
end)

RegisterNUICallback('character-creation-camera-focus', function(data, callback)
	if active and type(data) == 'table' and (data.focus == 'face' or data.focus == 'torso') then
		focusedPart = data.focus
		cameraDistance = data.focus == 'face' and 1.25 or 2.4
		updateCamera()
	end
	callback({ ok = true })
end)

RegisterNUICallback('character-creation-camera-orbit', function(data, callback)
	if active and type(data) == 'table'
		and type(data.deltaX) == 'number'
		and type(data.deltaY) == 'number' then
		local deltaX = math.max(-200, math.min(200, data.deltaX))
		local deltaY = math.max(-200, math.min(200, data.deltaY))
		orbitAngle = orbitAngle + deltaX * 0.006
		orbitElevation = math.max(-0.3, math.min(0.5, orbitElevation - deltaY * 0.004))
		updateCamera()
	end
	callback({ ok = true })
end)

RegisterNUICallback('character-creation-camera-zoom', function(data, callback)
	if active and type(data) == 'table' and type(data.delta) == 'number' and math.abs(data.delta) <= 1 then
		cameraDistance = math.max(cameraDistanceLimits.minimum, math.min(
			cameraDistanceLimits.maximum,
			cameraDistance + data.delta * 0.35))
		updateCamera()
	end
	callback({ ok = true })
end)

RegisterNUICallback('character-creation-camera-reset', function(_, callback)
	if active then
		focusedPart = 'face'
		orbitAngle = 0.0
		orbitElevation = 0.0
		cameraDistance = defaultCameraDistance
		updateCamera()
	end
	callback({ ok = true })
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
