Volia = Volia or {}
Volia.Admin = Volia.Admin or {}

local Presentation = Volia.Presentation
local owner = 'photo-studio'
local active, busy = false, false
local capturing = false
local shotMetadata
local generation = 0
local sessionId
local subject = 'hair'
local gender = 1
local model, catalogs
local presentationFocus, presentationAllowBlink
local previousVisible, previousInvincible, previousFrozen
local overlayFields = { eyebrows = 'Eyebrows', beard = 'Beard', chestHair = 'ChestHair', ageing = 'SkinAgeing' }
local photoSubjects = { hair = true, eyebrows = true, beard = true, chestHair = true, ageing = true }
local defaultHeritageByGender = { [1] = 0, [2] = 21 }
local activeCapture
local captureSequence = 0
local staticPose = {
	kind = 'animation',
	dictionary = 'amb@world_human_stand_impatient@male@no_sign@base',
	name = 'base',
	flags = 9,
	frame = 0,
	speed = 0,
}

local function requestServer(action,data,callback)
	Volia.UI.requestServer('photo-studio-request',{sessionId=sessionId,action=action,data=data},callback)
end

local function finishCapture(capture, result)
	if activeCapture ~= capture then
		return
	end
	activeCapture = nil
	capturing = false
	capture.callback(result)
end

RegisterNetEvent('volia:photo-studio:notice', function(message)
	Volia.Logger.warn(tostring(message))
	Volia.UI.send({
		type = 'ui:notification',
		payload = { type = 'error', title = 'Зйомка сценаріїв', message = tostring(message) },
	})
end)

local function showPlayer(visible)
	local ped = PlayerPedId()
	if ped ~= 0 and DoesEntityExist(ped) then
		SetEntityVisible(ped, visible, false)
	end
end

local function startPresentation(focus, allowBlink, preserveCamera)
	if preserveCamera and presentationFocus == focus and presentationAllowBlink == allowBlink and Presentation.isActive(owner) then
		return
	end
	local camera = preserveCamera and Presentation.cameraState(owner) or nil
	Presentation.stop(owner)
	Presentation.start(owner, {
		camera = {
			fov = 35,
			initialFocus = focus,
			initialAngle = 0,
			initialElevation = 0,
			limits = { minimumDistance = 0.3, maximumDistance = 15, minimumElevation = -0.8, maximumElevation = 1.2 },
			focusPoints = {
				head = { boneId = 31086, distance = 1.25 },
				body = { boneId = 24818, distance = 2.4 },
				torso = { boneId = 11816, distance = 2.7 },
				full = { boneId = 11816, distance = 3.6 },
			},
		},
		ped = { freeze = true, allowBlink = allowBlink, pose = staticPose },
	})
	if camera ~= nil then
		Presentation.configureCamera(owner, camera)
	end
	presentationFocus = focus
	presentationAllowBlink = allowBlink
end

local function update()
	if not active or busy or Volia.Player.Spawn.isSpawning() then
		return
	end
	local ped = PlayerPedId()
	if ped == 0 or not DoesEntityExist(ped) then
		return
	end
	SetPlayerInvincible(PlayerId(), true)
	Presentation.update(owner)
end

local function close()
	if not active then
		return
	end
	if activeCapture ~= nil then
		finishCapture(activeCapture, { ok = false, error = 'Режим зйомки завершено.' })
	end
	active = false
	generation = generation + 1
	busy = false
	capturing = false
	shotMetadata = nil
	Presentation.stop(owner)
	showPlayer(previousVisible ~= false)
	local ped = PlayerPedId()
	if ped ~= 0 and DoesEntityExist(ped) then
		FreezeEntityPosition(ped, previousFrozen == true and not IsEntityInWater(ped))
	end
	SetPlayerInvincible(PlayerId(), previousInvincible == true)
	Volia.Player.CharacterAppearance.clearAppearancePreview()
	Volia.World.Time.clearPresentationOverride(owner)
	Volia.World.Weather.clearPresentationOverride(owner)
	catalogs, model, sessionId = nil, nil, nil
	presentationFocus, presentationAllowBlink = nil, nil
end

Volia.UI.registerScreen(owner, {
	onState = function(screen)
		if active then
			return
		end
		active = true
		generation = generation + 1
		sessionId = screen.data.sessionId
		gender = 1
		subject = 'hair'
		local ped = PlayerPedId()
		previousVisible = IsEntityVisible(ped)
		previousFrozen = IsEntityPositionFrozen(ped)
		previousInvincible = GetPlayerInvincible(PlayerId())
		SetPlayerInvincible(PlayerId(), true)
		Volia.World.Time.setPresentationOverride(owner, 12, 0, 0)
		Volia.World.Weather.setPresentationOverride(owner, 'EXTRASUNNY')
	end,
	onClose = close,
	onFrame = update,
})

local function prepareModel(nextGender, expectedGeneration)
	local nextModel = Volia.Player.CharacterModels.byGender[nextGender]
	local hash = GetHashKey(nextModel)
	if model ~= nextModel or GetEntityModel(PlayerPedId()) ~= hash then
		Presentation.stop(owner)
		RequestModel(hash)
		local deadline = GetGameTimer() + 10000
		while not HasModelLoaded(hash) and active and generation == expectedGeneration and GetGameTimer() < deadline do
			Wait(0)
		end
		if not active or generation ~= expectedGeneration or not HasModelLoaded(hash) then
			SetModelAsNoLongerNeeded(hash)
			return false
		end
		SetPlayerModel(PlayerId(), hash)
		SetModelAsNoLongerNeeded(hash)
	end
	gender = nextGender
	if model ~= nextModel or catalogs == nil then
		model = nextModel
		catalogs = Volia.Player.Appearance.getStandardCatalogs(model, PlayerPedId(), gender)
		local heritage = defaultHeritageByGender[nextGender]
		SetPedHeadBlendData(PlayerPedId(), heritage, heritage, heritage, heritage, heritage, heritage, 0.5, 0.5, 0, false)
		for index = 0, 19 do
			SetPedFaceFeature(PlayerPedId(), index, 0.0)
		end
		ClearPedDecorations(PlayerPedId())
		local deadline = GetGameTimer() + 2000
		while not HasPedHeadBlendFinished(PlayerPedId()) and active and generation == expectedGeneration and GetGameTimer() < deadline do
			Wait(0)
		end
	end
	return active and generation == expectedGeneration and catalogs ~= nil
end

local function optionsFor(nextSubject, slot)
	local options = {}
	local catalogKey = nextSubject == 'ageing' and 'skinAgeing' or nextSubject
	for _, item in ipairs(catalogs[catalogKey] or {}) do
		options[#options + 1] = { value = item.value, label = item.label }
	end
	return options
end

Volia.UI.callback('photo-studio-subject', function(data, callback)
	if not active or busy or capturing or type(data) ~= 'table' then
		callback({ ok = false, error = 'Режим зйомки зайнятий.' })
		return
	end
	local supported = { hair = true, eyebrows = true, beard = data.gender == 1, chestHair = data.gender == 1, ageing = true }
	if not supported[data.subject] or (data.gender ~= 1 and data.gender ~= 2) then
		callback({ ok = false, error = 'Некоректний сценарій.' })
		return
	end
	busy = true
	shotMetadata = nil
	local expectedGeneration = generation
	CreateThread(function()
		local completed = false
		local function finish(result)
			if completed then
				return
			end
			completed = true
			if generation == expectedGeneration then
				busy = false
			end
			callback(result)
		end
		local success, errorMessage = pcall(function()
			local savedCamera = data.preserveCamera == true and Presentation.cameraState(owner) or nil
			if not prepareModel(data.gender, expectedGeneration) then
				finish({ ok = false, error = 'Не вдалося завантажити модель.' })
				return
			end
			local options = optionsFor(data.subject)
			if options == nil or #options == 0 then
				finish({ ok = false, error = 'Для цього сценарію немає варіантів.' })
				return
			end
			local option = options[1]
			if data.code ~= nil then
				option = nil
				for _, item in ipairs(options) do
					if item.value == data.code then
						option = item
						break
					end
				end
				if option == nil then
					finish({ ok = false, error = 'Варіант відсутній у каталозі.' })
					return
				end
			end
			local ped = PlayerPedId()
			local previousSubject = subject
			local applied = true
			if data.subject == 'hair' then
				applied = Volia.Player.Appearance.applyHair(
					{ appearanceHairCode = option.value, appearanceHairPrimaryColorCode = 0, appearanceHairHighlightColorCode = 0 },
					model,
					ped
				)
			elseif overlayFields[data.subject] ~= nil then
				local prefix = 'appearance' .. overlayFields[data.subject]
				applied = Volia.Player.Appearance.applyOverlay(
					data.subject == 'ageing' and 'skinAgeing' or data.subject,
					{
						[prefix .. 'Code'] = option.value,
						[prefix .. 'Opacity'] = 1,
						[prefix .. 'ColorCode'] = 0,
						[prefix .. 'SecondaryColorCode'] = 0,
					},
					gender,
					ped
				)
			end
			if applied ~= true then
				finish({ ok = false, error = 'Не вдалося застосувати обраний варіант до персонажа.' })
				return
			end
			if data.subject == 'chestHair' then
				-- Прибираємо верхній одяг на ізольованій моделі, щоб шар грудей було видно на кадрі.
				SetPedComponentVariation(ped, 3, 15, 0, 0)
				SetPedComponentVariation(ped, 8, 15, 0, 0)
				SetPedComponentVariation(ped, 11, 15, 0, 0)
			end
			if not active or generation ~= expectedGeneration then
				finish({ ok = false, error = 'Сеанс завершено.' })
				return
			end
			subject = data.subject
			showPlayer(true)
			local noBlink = true
			startPresentation(subject == 'chestHair' and 'body' or 'head', false, previousSubject == subject and data.preserveCamera == true)
			if savedCamera ~= nil then
				Presentation.configureCamera(owner, savedCamera)
			end
			busy = false
			update()
			shotMetadata = {
				subject = subject,
				gender = gender,
				pose = 'neutral',
				noBlink = noBlink,
				code = option.value,
			}
			finish({ ok = true, options = options, code = option.value, camera = Presentation.cameraState(owner) })
		end)
		if not success then
			Volia.Logger.error(
				('Не вдалося підготувати сцену для зйомки сценаріїв: %s.'):format(tostring(errorMessage))
			)
			finish({
				ok = false,
				error = 'Не вдалося підготувати сцену. Оберіть інший варіант або вийдіть зі студії.',
			})
		end
	end)
end)

Volia.UI.callback('photo-studio-camera', function(data, callback)
	local ok = active and not busy and Presentation.configureCamera(owner, data)
	if ok then
		update()
	end
	callback({
		ok = ok,
		camera = Presentation.cameraState(owner),
		error = not ok and 'Некоректні параметри камери.' or nil,
	})
end)

Volia.UI.callback('photo-studio-camera-state', function(_, callback)
	local camera = active and not busy and Presentation.cameraState(owner) or nil
	callback({ ok = camera ~= nil, camera = camera, error = camera == nil and 'Камера ще не готова.' or nil })
end)

Volia.UI.callback('photo-studio-batch-start', function(data, callback)
	if
		not active
		or busy
		or capturing
		or type(data) ~= 'table'
		or (data.gender ~= 1 and data.gender ~= 2)
		or photoSubjects[data.subject] ~= true
		or ((data.subject == 'beard' or data.subject == 'chestHair') and data.gender ~= 1)
	then
		callback({ ok = false, error = 'Некоректний сценарій пакетної зйомки.' })
		return
	end
	requestServer('batch-start', { subject = data.subject, gender = data.gender }, callback)
end)

Volia.UI.callback('photo-studio-capture', function(data, callback)
	if not active or busy or capturing or shotMetadata == nil then
		callback({ ok = false, error = 'Сцена ще не готова до зйомки.' })
		return
	end
	if GetResourceState('screencapture') ~= 'started' then
		callback({ ok = false, error = 'Сервіс знімків не запущений.' })
		return
	end
	capturing = true
	captureSequence = captureSequence + 1
	local capture = {
		id = captureSequence,
		generation = generation,
		callback = callback,
		batchScenarioId = type(data) == 'table' and data.batchScenarioId or nil,
	}
	activeCapture = capture
	local function requestFrame(warmup)
		if activeCapture ~= capture or not active or generation ~= capture.generation then
			return
		end
		local requested = pcall(function()
			exports['screencapture']:requestScreenshot({ encoding = 'jpg', quality = 0.95, maxWidth = 1920, maxHeight = 1080 }, function(image)
				if activeCapture ~= capture then
					return
				end
				if not active or generation ~= capture.generation or type(image) ~= 'string' or image == '' then
					finishCapture(capture, { ok = false, error = 'Не вдалося отримати кадр гри.' })
					return
				end
				if warmup then
					-- Перше захоплення оновлює буфер screencapture; зберігаємо наступне для цього ж варіанта.
					SetTimeout(0, function()
						requestFrame(false)
					end)
					return
				end
				Volia.UI.send({ type = 'photo-studio:capture', payload = { captureId = capture.id, data = image } })
			end)
		end)
		if not requested then
			finishCapture(capture, { ok = false, error = 'Не вдалося запустити зйомку кадру.' })
		end
	end
	requestFrame(true)
	SetTimeout(60000, function()
		if activeCapture == capture and not capture.saving then
			finishCapture(capture, { ok = false, error = 'Час очікування кадру вичерпано.' })
		end
	end)
end)

Volia.UI.callback('photo-studio-crop-result', function(data, callback)
	callback({ ok = true })
	local capture = activeCapture
	if capture == nil or type(data) ~= 'table' or data.captureId ~= capture.id then
		return
	end
	if not active or generation ~= capture.generation then
		finishCapture(capture, { ok = false, error = 'Режим зйомки завершено.' })
		return
	end
	if type(data.error) == 'string' then
		finishCapture(capture, { ok = false, error = 'Не вдалося обрізати кадр: ' .. data.error:sub(1, 160) })
		return
	end
	if type(data.image) ~= 'string' or #data.image > 4 * 1024 * 1024 then
		finishCapture(capture, { ok = false, error = 'Обрізаний кадр має некоректний розмір.' })
		return
	end
	local metadata = {}
	for field, value in pairs(shotMetadata or {}) do
		metadata[field] = value
	end
	metadata.camera = Presentation.cameraState(owner)
	metadata.image = data.image
	metadata.batchScenarioId = capture.batchScenarioId
	capture.saving=true
	requestServer('capture', metadata, function(result)
		finishCapture(capture, result)
	end, 60000)
end)

Volia.UI.callback('photo-studio-close', function(_, callback)
	if not active or busy or capturing then
		callback({ ok = false, error = 'Дочекайтеся завантаження сцени або знімка.' })
		return
	end
	requestServer('close', {}, callback)
end)

AddEventHandler('onClientResourceStop', function(resourceName)
	if resourceName == GetCurrentResourceName() then
		close()
	end
end)
