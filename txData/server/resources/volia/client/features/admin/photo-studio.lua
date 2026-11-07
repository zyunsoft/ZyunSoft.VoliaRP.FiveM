Volia = Volia or {}
Volia.Admin = Volia.Admin or {}

local Presentation = Volia.Presentation
local Studio = Volia.Admin.PhotoStudio
local optionCache = {}
local outfitSubject, outfitPed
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
local pageScope
local overlayFields = { eyebrows = 'Eyebrows', beard = 'Beard', chestHair = 'ChestHair', ageing = 'SkinAgeing' }
local defaultHeritageByGender = { [1] = 0, [2] = 21 }
local activeCapture
local captureSequence = 0
local staticPose = Volia.Animations.Poses.neutralStanding

local function requestServer(action, data, callback)
	Volia.UI.requestServer('photo-studio-request', { sessionId = sessionId, action = action, data = data }, callback)
end

local function finishCapture(capture, result)
	if activeCapture ~= capture then
		return
	end
	activeCapture = nil
	capturing = false
	capture.callback(result)
end


local function showPlayer(visible)
	return pageScope ~= nil and pageScope:setVisible(visible)
end

local function startPresentation(focus, allowBlink, preserveCamera)
	if preserveCamera and presentationFocus == focus and presentationAllowBlink == allowBlink and Presentation.isActive(owner) then
		return
	end
	local camera = preserveCamera and Presentation.cameraState(owner) or nil
	pageScope:present({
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
				legs = { boneId = 36864, distance=2.3 },
				feet = { boneId = 52301, distance=1.25 },
				leftWrist = { boneId = 60309, distance=0.85 },
				rightWrist = { boneId = 28422, distance=0.85 },
			},
		},
		ped = { freeze = true, allowBlink = allowBlink, pose = staticPose },
	}, true)
	if camera ~= nil then
		Presentation.configureCamera(owner, camera)
	end
	presentationFocus = focus
	presentationAllowBlink = allowBlink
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
	pageScope = nil
	Volia.Player.CharacterAppearance.clearAppearancePreview()
	Volia.Player.CharacterAppearance.endExternalPreview(owner)
	catalogs, model, sessionId = nil, nil, nil
	optionCache, outfitSubject, outfitPed = {}, nil, nil
	presentationFocus, presentationAllowBlink = nil, nil
end

Volia.UI.registerScreen(owner, {
	environment = { time = { 12, 0, 0 }, weather = 'EXTRASUNNY' },
	onState = function(screen, scope)
		if active then
			return
		end
		pageScope = scope
		active = true
		Volia.Player.CharacterAppearance.beginExternalPreview(owner)
		generation = generation + 1
		sessionId = screen.data.sessionId
		gender = 1
		subject = 'hair'
	end,
	onClose = close,
})

local function prepareModel(nextGender, expectedGeneration)
	local nextModel = Volia.Player.CharacterModels.byGender[nextGender]
	local hash = GetHashKey(nextModel)
	if model ~= nextModel or GetEntityModel(PlayerPedId()) ~= hash then
		pageScope:suspendPresentation()
		RequestModel(hash)
		local deadlineStartedAt = GetGameTimer()
		local deadlineDuration = 10000
		while not HasModelLoaded(hash) and active and generation == expectedGeneration and Volia.Clock.elapsed(deadlineStartedAt) < deadlineDuration do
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
		local deadlineStartedAt = GetGameTimer()
		local deadlineDuration = 2000
		while not HasPedHeadBlendFinished(PlayerPedId()) and active and generation == expectedGeneration and Volia.Clock.elapsed(deadlineStartedAt) < deadlineDuration do
			Wait(0)
		end
	end
	return active and generation == expectedGeneration and catalogs ~= nil
end

local function optionsFor(nextSubject, expectedGeneration)
	local modelCache = optionCache[model]
	if not modelCache then modelCache={};optionCache[model]=modelCache end
	if modelCache[nextSubject] then return modelCache[nextSubject] end
	local definition = Studio.byId[nextSubject]
	local result = {options={}, byCode={}}
	if definition.assetKind then
		local calls, started = 0, GetGameTimer()
		local catalogStarted=started
		local function checkpoint()
			if not active or generation ~= expectedGeneration then error('Studio cancelled') end
			if Volia.Clock.elapsed(catalogStarted)>15000 then error('Clothing catalog timed out') end
			calls=calls+1
			if calls>=256 or Volia.Clock.elapsed(started)>=2 then
				Wait(0);calls=0;started=GetGameTimer()
				if not active or generation ~= expectedGeneration then error('Studio cancelled') end
			end
		end
		local data = Volia.Player.AppearanceInspection.variations(PlayerPedId(), definition.slot, definition.assetKind=='prop', checkpoint, {hashes=false})
		if not data.complete then error('Clothing catalog could not be fully enumerated') end
		-- The exporter provides drawable order and nested texture order, including DLC collections.
		for _, drawable in ipairs(data.drawables) do
			for _, texture in ipairs(drawable.textures) do
				checkpoint()
				if texture.valid ~= false and texture.valid ~= 0 then
					result.options[#result.options+1]={value=Studio.variantCode(drawable.id,texture.id),
						label=('%s · модель %d · текстура %d'):format(definition.label,drawable.id,texture.id),
						asset={kind=definition.assetKind,slot=definition.slot,drawable=drawable.id,texture=texture.id,
							collection=drawable.collection,localIndex=drawable.localIndex}}
				end
			end
		end
	else
		local key = nextSubject == 'ageing' and 'skinAgeing' or nextSubject
		for _, item in ipairs(catalogs[key] or {}) do result.options[#result.options+1]={value=item.value,label=item.label} end
	end
	result.publicOptions={}
	for _, option in ipairs(result.options) do
		result.byCode[option.value]=option
		result.publicOptions[#result.publicOptions+1]={value=option.value,label=option.label}
	end
	modelCache[nextSubject]=result
	return result
end

local function applyClothing(definition, option, expectedGeneration)
	local ped, asset = PlayerPedId(), option.asset
	if outfitSubject~=definition.id or outfitPed~=ped then
		if not Volia.Player.Clothing.applyEmptyOutfit(model,ped) then return false end
		-- Prints are visible on a neutral top, while the photographed decal is varied independently.
		if definition.id=='decal' then SetPedComponentVariation(ped,11,0,0,0) end
		outfitSubject, outfitPed = definition.id, ped
	end
	local prop=definition.assetKind=='prop'
	local load=prop and SetPedPreloadPropData or SetPedPreloadVariationData
	local ready=prop and HasPedPreloadPropDataFinished or HasPedPreloadVariationDataFinished
	local release=prop and ReleasePedPreloadPropData or ReleasePedPreloadVariationData
	local ok, result=xpcall(function()
		local accepted=load(ped,asset.slot,asset.drawable,asset.texture)
		if prop and (accepted==false or accepted==0) then return false end
		local started=GetGameTimer()
		local loaded=ready(ped)
		while loaded~=true and loaded~=1 do
			if not active or generation~=expectedGeneration or PlayerPedId()~=ped or Volia.Clock.elapsed(started)>10000 then return false end
			Wait(0)
			loaded=ready(ped)
		end
		if not active or generation~=expectedGeneration or PlayerPedId()~=ped then return false end
		if prop then SetPedPropIndex(ped,asset.slot,asset.drawable,asset.texture,true)
		else SetPedComponentVariation(ped,asset.slot,asset.drawable,asset.texture,0) end
		local drawable=(prop and GetPedPropIndex or GetPedDrawableVariation)(ped,asset.slot)
		local texture=(prop and GetPedPropTextureIndex or GetPedTextureVariation)(ped,asset.slot)
		return drawable==asset.drawable and texture==asset.texture
	end,debug.traceback)
	release(ped)
	if not ok then error(result) end
	return result
end

Volia.UI.callback('photo-studio-subject', function(data, callback)
	if not active or busy or capturing or type(data) ~= 'table' then
		callback({ ok = false, error = 'Режим зйомки зайнятий.' })
		return
	end
	if not Studio.supports(data.subject,data.gender) then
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
			local savedCamera = data.preserveCamera == true and (subject == data.subject or not Studio.byId[data.subject].assetKind) and Presentation.cameraState(owner) or nil
			if not prepareModel(data.gender, expectedGeneration) then
				finish({ ok = false, error = 'Не вдалося завантажити модель.' })
				return
			end
			local variants = optionsFor(data.subject,expectedGeneration)
			local options = variants.options
			local definition = Studio.byId[data.subject]
			if options == nil or #options == 0 then
				finish({ ok = false, error = 'Для цього сценарію немає варіантів.' })
				return
			end
			local option = options[1]
			if data.code ~= nil then
				option = variants.byCode[data.code]
				if option == nil then finish({ok=false,error='Варіант відсутній у каталозі.'});return end
			end
			local ped = PlayerPedId()
			local previousSubject = subject
			local applied = true
			if not definition.assetKind then outfitSubject,outfitPed=nil,nil end
			if definition.assetKind then
				applied = applyClothing(definition,option,expectedGeneration)
			elseif data.subject == 'hair' then
				applied = Volia.Player.Appearance.applyHair(
					{ appearanceHairCode = option.value, appearanceHairPrimaryColorCode = 0, appearanceHairHighlightColorCode = 0 },
					model,
					ped
				)
			elseif overlayFields[data.subject] ~= nil then
				local prefix = 'appearance' .. overlayFields[data.subject]
				applied = Volia.Player.Appearance.applyOverlay(data.subject == 'ageing' and 'skinAgeing' or data.subject, {
					[prefix .. 'Code'] = option.value,
					[prefix .. 'Opacity'] = 1,
					[prefix .. 'ColorCode'] = 0,
					[prefix .. 'SecondaryColorCode'] = 0,
				}, gender, ped)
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
			startPresentation(definition.focus, false, previousSubject == subject and data.preserveCamera == true)
			if not savedCamera and definition.assetKind then Presentation.configureCamera(owner,{angle=definition.angle or 0}) end
			if savedCamera ~= nil then
				Presentation.configureCamera(owner, savedCamera)
			end
			busy = false
			shotMetadata = {
				subject = subject,
				gender = gender,
				pose = 'neutral',
				noBlink = noBlink,
				code = option.value,
				asset = option.asset,
				build = type(GetGameBuildNumber)=='function' and GetGameBuildNumber() or nil,
			}
			finish({ ok = true, options = data.includeOptions ~= false and variants.publicOptions or nil, code = option.value, camera = Presentation.cameraState(owner) })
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
		pageScope:present()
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
		or not Studio.supports(data.subject,data.gender)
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
	capture.saving = true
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
