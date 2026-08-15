VoliaCharacterPreviewConfig = {
    location = {
        x = -1037.50,
        y = -2737.50,
        z = 20.00,
        heading = 328.90,
        spawnHeightOffset = 0.05
    },
    camera = {
        offset = { x = 0.0, y = 0.0, z = 0.05 },
        targetOffset = { x = 0.10, y = 0.0, z = 0.10 },
        fov = 30.0,
        yaw = 0.0,
        pitch = 0.0,
        distance = 1.35,
        transitionMilliseconds = 200
    },
    clock = {
        hour = 12,
        minute = 0,
        freeze = true
    },
    frozen = true
}

local previewModelLoadTimeoutMilliseconds = 15000
local previewCollisionTimeoutMilliseconds = 5000

VoliaCharacterPreview = {}

local active = false
local starting = false
local camera = nil
local modelRequestId = 0
local activeModel = nil
local previewRetryPending = false
local previewRetryCount = 0
local previewRetryGeneration = 0
local appearanceApplyRevision = 0
local lastAppearanceSnapshot = nil
local pendingPreviewData = nil
local pendingPreviewRevision = nil
local lastLocalPreviewRevision = -1

local function sendPreviewStatus(action, message)
    SendNUIMessage({
        action = action,
        data = { message = message }
    })
end

function VoliaCharacterPreview.isActive()
    return active
end

function VoliaCharacterPreview.acceptsUpdates()
    return active or starting
end

local function isFiniteNumber(value)
    return type(value) == "number" and value == value and value ~= math.huge and value ~= -math.huge
end

local function readNumber(value, fallback, minimum, maximum)
    if not isFiniteNumber(value) then return fallback end
    if minimum ~= nil and value < minimum then return minimum end
    if maximum ~= nil and value > maximum then return maximum end
    return value
end

local function requestModel(modelName)
    if type(modelName) ~= "string" or modelName == "" or #modelName > 128 then
        return nil
    end

    local modelHash = joaat(modelName)
    local inCdImage = IsModelInCdimage(modelHash)
    local isValid = IsModelValid(modelHash)
    if not inCdImage or not isValid then
        print(("[Volia] Preview: модель %s недоступна (inCdImage=%s, valid=%s, hash=%s)")
            :format(modelName, tostring(inCdImage), tostring(isValid), tostring(modelHash)))
        return nil
    end

    modelRequestId = modelRequestId + 1
    local requestId = modelRequestId
    RequestModel(modelHash)
    local deadline = GetGameTimer() + previewModelLoadTimeoutMilliseconds
    while not HasModelLoaded(modelHash) do
        if requestId ~= modelRequestId or GetGameTimer() >= deadline then
            print(("[Volia] Preview: timeout завантаження моделі %s (hash=%s, loaded=%s)")
                :format(modelName, tostring(modelHash), tostring(HasModelLoaded(modelHash))))
            return nil
        end
        Wait(0)
    end

    return modelHash
end

local function unwrapValue(value)
    if type(value) == "table" then return value.value end
    return value
end

local faceFeatureNames = {
    "noseWidth", "nosePeakHeight", "nosePeakLength", "noseBoneHeight",
    "nosePeakLowering", "noseBoneTwist", "eyebrowHeight", "eyebrowDepth",
    "cheekboneHeight", "cheekboneWidth", "cheekWidth", "eyesSize",
    "lipsThickness", "jawBoneWidth", "jawBoneBackLength", "chinBoneLowering",
    "chinBoneLength", "chinBoneWidth", "chinDimple", "neckThickness"
}

-- Деякі GTA face-feature мають обернений напрямок native відносно UI.
local invertedFaceFeatureNames = {
    nosePeakLength = true,
    noseBoneHeight = true,
    noseBoneTwist = true,
    eyebrowHeight = true,
    eyesSize = true,
    cheekboneHeight = true,
    cheekWidth = true,
    lipsThickness = true,
    chinDimple = true,
    nosePeakLowering = true
}

local function applyFaceFeatures(ped, features)
    if type(features) ~= "table" then return end

    for index, name in ipairs(faceFeatureNames) do
        local value = unwrapValue(features[name])
        value = readNumber(value, 0.0, -1.0, 1.0)
        if invertedFaceFeatureNames[name] then value = -value end
        SetPedFaceFeature(ped, index - 1, value)
    end
end

local function applyHeadBlend(ped, face)
    if type(face) ~= "table" then return end
    local headBlend = face.headBlend
    if type(headBlend) == "table" then
        SetPedHeadBlendData(
            ped,
            math.floor(readNumber(unwrapValue(headBlend.shapeFirst), 0, 0, 45)),
            math.floor(readNumber(unwrapValue(headBlend.shapeSecond), 0, 0, 45)),
            math.floor(readNumber(unwrapValue(headBlend.shapeThird), 0, 0, 45)),
            math.floor(readNumber(unwrapValue(headBlend.skinFirst), 0, 0, 45)),
            math.floor(readNumber(unwrapValue(headBlend.skinSecond), 0, 0, 45)),
            math.floor(readNumber(unwrapValue(headBlend.skinThird), 0, 0, 45)),
            readNumber(unwrapValue(headBlend.shapeMix), 0.0, 0.0, 1.0),
            readNumber(unwrapValue(headBlend.skinMix), 0.0, 0.0, 1.0),
            readNumber(unwrapValue(headBlend.thirdMix), 0.0, 0.0, 1.0),
            false)
    end
end

local function applyEyeColor(ped, face)
    if type(face) ~= "table" then return end
    local eyeColor = face.eyeColor
    if type(eyeColor) == "table" then eyeColor = eyeColor.value end
    if isFiniteNumber(eyeColor) then
        SetPedEyeColor(ped, math.floor(readNumber(eyeColor, 0, 0, 31)))
    end
end

local function applyHairStyle(ped, hair)
    if type(hair) ~= "table" then return end

    local maxHairStyle = math.max(0, GetNumberOfPedDrawableVariations(ped, 2) - 1)
    local style = math.floor(readNumber(unwrapValue(hair.style), 0, 0, maxHairStyle))
    local color = math.floor(readNumber(unwrapValue(hair.color), 0, 0, 63))
    local highlight = math.floor(readNumber(unwrapValue(hair.highlight), 0, 0, 63))
    SetPedComponentVariation(ped, 2, style, 0, 0)
    SetPedHairColor(ped, color, highlight)
end

local function applyEyebrows(ped, hair)
    if type(hair) ~= "table" then return end
    local color = math.floor(readNumber(unwrapValue(hair.color), 0, 0, 63))
    local eyebrowStyle = math.floor(readNumber(unwrapValue(hair.eyebrowStyle), 0, -1, math.max(0, GetNumHeadOverlayValues(2) - 1)))
    SetPedHeadOverlay(ped, 2, eyebrowStyle < 0 and 255 or eyebrowStyle, eyebrowStyle < 0 and 0.0 or 1.0)
    local eyebrowColor = math.floor(readNumber(unwrapValue(hair.eyebrowColor), color, 0, 63))
    SetPedHeadOverlayColor(ped, 2, 1, eyebrowColor, eyebrowColor)
end

local function applyBeard(ped, hair)
    if type(hair) ~= "table" then return end
    local color = math.floor(readNumber(unwrapValue(hair.color), 0, 0, 63))
    local maxBeardStyle = math.max(0, GetNumHeadOverlayValues(1) - 1)
    local beardStyle = math.floor(readNumber(unwrapValue(hair.beardStyle), -1, -1, maxBeardStyle))
    local beardOpacity = readNumber(unwrapValue(hair.beardOpacity), 1.0, 0.0, 1.0)
    SetPedHeadOverlay(ped, 1, beardStyle < 0 and 255 or beardStyle, beardStyle < 0 and 0.0 or beardOpacity)
    if beardStyle >= 0 then
        local beardColor = math.floor(readNumber(unwrapValue(hair.beardColor), color, 0, 63))
        SetPedHeadOverlayColor(ped, 1, 1, beardColor, beardColor)
    end
end

local headBlendSnapshotFields = {
    "shapeFirst", "shapeSecond", "shapeThird", "skinFirst", "skinSecond", "skinThird",
    "shapeMix", "skinMix", "thirdMix"
}

local hairStyleSnapshotFields = { "style", "color", "highlight" }
-- `color` входить у snapshot overlays, бо використовується як fallback, якщо
-- окремий колір брів або бороди відсутній у старих даних персонажа.
local eyebrowSnapshotFields = { "color", "eyebrowStyle", "eyebrowColor" }
local beardSnapshotFields = { "color", "beardStyle", "beardColor", "beardOpacity" }

local function snapshotFields(source, fields)
    local snapshot = {}
    source = type(source) == "table" and source or {}
    for _, name in ipairs(fields) do
        snapshot[name] = unwrapValue(source[name])
    end
    return snapshot
end

local function sameFields(first, second, fields)
    if first == nil or second == nil then return false end
    for _, name in ipairs(fields) do
        if first[name] ~= second[name] then return false end
    end
    return true
end

local function captureAppearanceSnapshot(appearance)
    appearance = type(appearance) == "table" and appearance or {}
    local face = type(appearance.face) == "table" and appearance.face or {}
    local hair = type(appearance.hair) == "table" and appearance.hair or {}
    return {
        headBlend = snapshotFields(face.headBlend, headBlendSnapshotFields),
        features = snapshotFields(face.features, faceFeatureNames),
        eyeColor = unwrapValue(face.eyeColor),
        hairStyle = snapshotFields(hair, hairStyleSnapshotFields),
        eyebrows = snapshotFields(hair, eyebrowSnapshotFields),
        beard = snapshotFields(hair, beardSnapshotFields)
    }
end

-- Єдина точка застосування зовнішності персонажа до ped.
-- Нові категорії (шкіра, волосся, одяг тощо) підключаються сюди.
local function applyCharacterAppearance(ped, appearance, force)
    if not DoesEntityExist(ped) or type(appearance) ~= "table" then return false end
    appearanceApplyRevision = appearanceApplyRevision + 1
    local revision = appearanceApplyRevision
    local previous = lastAppearanceSnapshot
    local current = captureAppearanceSnapshot(appearance)
    local face = appearance.face
    local hair = appearance.hair
    local headBlendChanged = force == true
        or not sameFields(previous and previous.headBlend, current.headBlend, headBlendSnapshotFields)

    if headBlendChanged then
        applyHeadBlend(ped, face)
        -- Head blend застосовується рушієм не миттєво та може скинути волосся й
        -- overlays. Чекаємо кадр і відновлюємо всі залежні частини лише для
        -- найновішого preview-запиту.
        Wait(0)
        if revision ~= appearanceApplyRevision or not DoesEntityExist(ped) then return false end
        applyFaceFeatures(ped, face and face.features)
        applyEyeColor(ped, face)
        applyHairStyle(ped, hair)
        applyEyebrows(ped, hair)
        applyBeard(ped, hair)
    else
        if not sameFields(previous and previous.features, current.features, faceFeatureNames) then
            applyFaceFeatures(ped, face and face.features)
        end
        if previous == nil or previous.eyeColor ~= current.eyeColor then
            applyEyeColor(ped, face)
        end
        if not sameFields(previous and previous.hairStyle, current.hairStyle, hairStyleSnapshotFields) then
            applyHairStyle(ped, hair)
        end
        if not sameFields(previous and previous.eyebrows, current.eyebrows, eyebrowSnapshotFields) then
            applyEyebrows(ped, hair)
        end
        if not sameFields(previous and previous.beard, current.beard, beardSnapshotFields) then
            applyBeard(ped, hair)
        end
    end

    if revision ~= appearanceApplyRevision then return false end
    lastAppearanceSnapshot = current
    return true
end

local function loadPreviewScene(location)
    SetFocusPosAndVel(location.x, location.y, location.z, 0.0, 0.0, 0.0)
    RequestCollisionAtCoord(location.x, location.y, location.z)
end

local function resolveGroundZ(location)
    return location.z + (location.spawnHeightOffset or 0.0)
end

local function waitForPreviewCollision(ped, location)
    local deadline = GetGameTimer() + previewCollisionTimeoutMilliseconds
    RequestCollisionAtCoord(location.x, location.y, location.z)

    while DoesEntityExist(ped) and not HasCollisionLoadedAroundEntity(ped) and GetGameTimer() < deadline do
        RequestCollisionAtCoord(location.x, location.y, location.z)
        Wait(0)
    end

    return DoesEntityExist(ped) and HasCollisionLoadedAroundEntity(ped)
end

local function stopCamera()
    if camera == nil then return end
    RenderScriptCams(false, true, VoliaCharacterPreviewConfig.camera.transitionMilliseconds, true, true)
    DestroyCam(camera, false)
    camera = nil
end

local function setPreviewPhysics(ped, frozen)
    FreezeEntityPosition(ped, frozen)
    SetEntityHasGravity(ped, not frozen)
    SetEntityDynamic(ped, not frozen)
    SetEntityInvincible(ped, frozen)
    SetBlockingOfNonTemporaryEvents(ped, frozen)
end

local function getCameraOrbit(ped)
    local settings = VoliaCharacterPreviewConfig.camera
    local offset = settings.offset
    local head = GetPedBoneCoords(ped, 31086, 0.0, 0.0, 0.0)
    local pedPosition = GetEntityCoords(ped)
    local yaw = math.rad(settings.yaw)
    local pitch = math.rad(settings.pitch)
    local horizontalDistance = math.cos(pitch) * settings.distance
    local targetOffset = settings.targetOffset or { x = 0.0, y = 0.0, z = 0.0 }
    local position = GetOffsetFromEntityInWorldCoords(
        ped,
        offset.x + math.sin(yaw) * horizontalDistance,
        offset.y + math.cos(yaw) * horizontalDistance,
        (head.z - pedPosition.z) + offset.z + math.sin(pitch) * settings.distance)

    local target = GetOffsetFromEntityInWorldCoords(
        ped,
        readNumber(targetOffset.x, 0.0, -1.0, 1.0),
        readNumber(targetOffset.y, 0.0, -1.0, 1.0),
        (head.z - pedPosition.z) + readNumber(targetOffset.z, 0.0, -1.0, 1.0))

    return position, target
end

local function startCamera(ped)
    stopCamera()
    local settings = VoliaCharacterPreviewConfig.camera
    camera = CreateCam("DEFAULT_SCRIPTED_CAMERA", true)
    if camera == nil or not DoesCamExist(camera) then
        camera = nil
        return false
    end
    SetCamActive(camera, true)
    SetCamFov(camera, readNumber(settings.fov, 42.0, 20.0, 80.0))
    local position, target = getCameraOrbit(ped)
    SetCamCoord(camera, position.x, position.y, position.z)
    PointCamAtCoord(camera, target.x, target.y, target.z)
    RenderScriptCams(true, true, settings.transitionMilliseconds, true, true)
    return true
end

local function updateCameraTransform(ped)
    if camera == nil or not DoesCamExist(camera) or not DoesEntityExist(ped) then return end
    local settings = VoliaCharacterPreviewConfig.camera
    local position, target = getCameraOrbit(ped)
    SetCamCoord(camera, position.x, position.y, position.z)
    SetCamFov(camera, readNumber(settings.fov, 42.0, 20.0, 80.0))
    PointCamAtCoord(camera, target.x, target.y, target.z)
end

function VoliaCharacterPreview.setFrozen(value)
    VoliaCharacterPreviewConfig.frozen = value == true
    local ped = PlayerPedId()
    if DoesEntityExist(ped) then
        setPreviewPhysics(ped, VoliaCharacterPreviewConfig.frozen)
        SetPedCanPlayAmbientAnims(ped, not VoliaCharacterPreviewConfig.frozen)
        SetPedCanPlayAmbientBaseAnims(ped, not VoliaCharacterPreviewConfig.frozen)
        SetPedCanPlayGestureAnims(ped, not VoliaCharacterPreviewConfig.frozen)
        SetPedCanPlayVisemeAnims(ped, not VoliaCharacterPreviewConfig.frozen, true)
        SetPedCanRagdoll(ped, not VoliaCharacterPreviewConfig.frozen)

        if VoliaCharacterPreviewConfig.frozen then
            ClearPedTasksImmediately(ped)
            TaskStandStill(ped, -1)
        end
    end
end

function VoliaCharacterPreview.setCamera(settings)
    if type(settings) ~= "table" then return false end
    local current = VoliaCharacterPreviewConfig.camera
    if type(settings.fov) == "number" then current.fov = readNumber(settings.fov, current.fov, 20.0, 80.0) end
    if type(settings.yaw) == "number" then current.yaw = readNumber(settings.yaw, current.yaw, -90.0, 90.0) end
    if type(settings.pitch) == "number" then current.pitch = readNumber(settings.pitch, current.pitch, -30.0, 30.0) end
    if type(settings.distance) == "number" then current.distance = readNumber(settings.distance, current.distance, 1.2, 5.0) end
    if type(settings.offset) == "table" then
        current.offset.x = readNumber(settings.offset.x, current.offset.x, -10.0, 10.0)
        current.offset.y = readNumber(settings.offset.y, current.offset.y, -10.0, 10.0)
        current.offset.z = readNumber(settings.offset.z, current.offset.z, -5.0, 10.0)
    end
    if type(settings.targetOffset) == "table" then
        current.targetOffset.x = readNumber(settings.targetOffset.x, current.targetOffset.x, -1.0, 1.0)
        current.targetOffset.y = readNumber(settings.targetOffset.y, current.targetOffset.y, -1.0, 1.0)
        current.targetOffset.z = readNumber(settings.targetOffset.z, current.targetOffset.z, -1.0, 1.0)
    end
    if active then updateCameraTransform(PlayerPedId()) end
    return true
end

function VoliaCharacterPreview.adjustCamera(yawDelta, distanceDelta, pitchDelta)
    local current = VoliaCharacterPreviewConfig.camera
    current.yaw = readNumber(current.yaw + readNumber(yawDelta, 0.0, -30.0, 30.0), current.yaw, -90.0, 90.0)
    current.distance = readNumber(current.distance + readNumber(distanceDelta, 0.0, -1.0, 1.0), current.distance, 1.2, 5.0)
    current.pitch = readNumber(current.pitch + readNumber(pitchDelta, 0.0, -8.0, 8.0), current.pitch, -30.0, 30.0)
    if active then updateCameraTransform(PlayerPedId()) end
end

function VoliaCharacterPreview.start(data)
    if starting then return true end
    starting = true
    sendPreviewStatus("characterPreviewLoading", "Готуємо модель персонажа та камеру…")
    local startGeneration = previewRetryGeneration
    print(("[Volia] Отримано подію character preview: data=%s, model=%s")
        :format(type(data), type(data) == "table" and type(data.model) or "nil"))
    if type(data) ~= "table" or type(data.model) ~= "table" then
        print("[Volia] Preview пропущено: відсутня модель персонажа")
        starting = false
        return false
    end
    local modelName = data.model.id
    local modelHash = requestModel(modelName)
    if modelHash == nil then
        print(("[Volia] Не вдалося завантажити модель preview: %s"):format(tostring(modelName)))
        if startGeneration == previewRetryGeneration then starting = false end
        return false
    end
    if startGeneration ~= previewRetryGeneration then
        SetModelAsNoLongerNeeded(modelHash)
        return false
    end

    SetPlayerModel(PlayerId(), modelHash)
    SetModelAsNoLongerNeeded(modelHash)
    Wait(0)
    if startGeneration ~= previewRetryGeneration then return false end
    activeModel = modelName
    local ped = PlayerPedId()
    setPreviewPhysics(ped, true)
    local location = VoliaCharacterPreviewConfig.location
    loadPreviewScene(location)
    local spawnZ = resolveGroundZ(location)
    SetEntityCoordsNoOffset(ped, location.x, location.y, spawnZ, false, false, false)
    SetEntityHeading(ped, location.heading)
    SetEntityVisible(ped, true, false)
    SetEntityAlpha(ped, 255, false)
    SetEntityCollision(ped, true, true)
    RequestCollisionAtCoord(location.x, location.y, spawnZ)
    SetEntityCoordsNoOffset(ped, location.x, location.y, spawnZ, false, false, false)
    local collisionLoaded = waitForPreviewCollision(ped, location)
    if startGeneration ~= previewRetryGeneration then return false end
    if not collisionLoaded then
        print("[Volia] Preview: collision не встиг завантажитися, продовжуємо запуск")
    end
    -- Повторне встановлення координат після streaming прибирає випадки,
    -- коли ped залишається на попередньому місці в повільного клієнта.
    SetEntityCoordsNoOffset(ped, location.x, location.y, spawnZ, false, false, false)
    SetPedDefaultComponentVariation(ped)
    Wait(0)
    if startGeneration ~= previewRetryGeneration then return false end
    applyCharacterAppearance(ped, data.appearance, true)
    if startGeneration ~= previewRetryGeneration then return false end
    active = true
    starting = false
    VoliaCharacterPreview.setFrozen(true)
    if not startCamera(ped) then
        active = false
        starting = false
        print("[Volia] Preview: не вдалося створити scripted camera")
        return false
    end
    Wait(0)
    if startGeneration ~= previewRetryGeneration then return false end
    updateCameraTransform(ped)
    ClearFocus()
    local queuedData = pendingPreviewData
    local queuedRevision = pendingPreviewRevision
    pendingPreviewData = nil
    pendingPreviewRevision = nil
    if queuedData ~= nil then
        VoliaCharacterPreview.update(queuedData, queuedRevision)
    end
    previewRetryCount = 0
    sendPreviewStatus("characterPreviewReady", "Модель персонажа готова")
    print(("[Volia] Character preview активовано: модель=%s, камера=%.1f, FOV=%.1f")
        :format(tostring(modelName), VoliaCharacterPreviewConfig.camera.offset.z, VoliaCharacterPreviewConfig.camera.fov))
    return true
end

local function schedulePreviewRetry(data)
    if previewRetryPending then return end
    if previewRetryCount >= 3 then
        sendPreviewStatus(
            "characterPreviewFailed",
            "Не вдалося завантажити модель персонажа або камеру. Спробуйте ще раз.")
        return
    end

    previewRetryPending = true
    previewRetryCount = previewRetryCount + 1
    local attempt = previewRetryCount
    local generation = previewRetryGeneration
    Citizen.SetTimeout(1000, function()
        if generation ~= previewRetryGeneration then return end
        previewRetryPending = false
        if active or type(data) ~= "table" then return end

        print(("[Volia] Preview: повторна спроба запуску %d/3"):format(attempt))
        if not VoliaCharacterPreview.start(data) and generation == previewRetryGeneration then
            schedulePreviewRetry(data)
        end
    end)
end

function VoliaCharacterPreview.update(data, localRevision)
    if type(data) ~= "table" or type(data.model) ~= "table" then return false end
    if starting then
        -- Під час завантаження моделі зберігаємо останній, а не перший snapshot.
        if localRevision == nil and type(pendingPreviewRevision) == "number" then
            return false
        end
        if type(localRevision) == "number"
            and ((type(pendingPreviewRevision) == "number" and localRevision <= pendingPreviewRevision)
                or localRevision <= lastLocalPreviewRevision) then
            return false
        end
        pendingPreviewData = data
        pendingPreviewRevision = localRevision
        return true
    end
    if type(localRevision) == "number" then
        if localRevision <= lastLocalPreviewRevision then return false end
        lastLocalPreviewRevision = localRevision
    elseif active and lastLocalPreviewRevision >= 0 then
        -- Після початку локального редагування unversioned server snapshot не
        -- повинен візуально відкочувати модель. Збереження все одно перевіряє Service.
        return false
    end
    if not active or activeModel ~= data.model.id then
        local generation = previewRetryGeneration
        local started = VoliaCharacterPreview.start(data)
        if not started and generation == previewRetryGeneration then schedulePreviewRetry(data) end
        return started
    end

    return applyCharacterAppearance(PlayerPedId(), data.appearance, false)
end

function VoliaCharacterPreview.stop()
    local wasActive = active or starting or previewRetryPending or activeModel ~= nil
        or (camera ~= nil and DoesCamExist(camera))
    previewRetryGeneration = previewRetryGeneration + 1
    previewRetryPending = false
    previewRetryCount = 0
    modelRequestId = modelRequestId + 1
    if not wasActive then
        return false
    end

    active = false
    starting = false
    activeModel = nil
    appearanceApplyRevision = appearanceApplyRevision + 1
    lastAppearanceSnapshot = nil
    pendingPreviewData = nil
    pendingPreviewRevision = nil
    lastLocalPreviewRevision = -1
    stopCamera()
    local ped = PlayerPedId()
    if DoesEntityExist(ped) then
        setPreviewPhysics(ped, false)
        SetPedCanPlayAmbientAnims(ped, true)
        SetPedCanPlayAmbientBaseAnims(ped, true)
        SetPedCanPlayGestureAnims(ped, true)
        SetPedCanPlayVisemeAnims(ped, true, true)
        SetPedCanRagdoll(ped, true)
    end
    if NetworkClearClockTimeOverride ~= nil then
        NetworkClearClockTimeOverride()
    end
    print("[Volia] Character preview вимкнено")
    return true
end

RegisterNetEvent("volia:character:preview", function(data)
    print("[Volia] Подія character preview доставлена клієнту")
    VoliaCharacterPreview.update(data)
end)

RegisterNetEvent("volia:character:previewStop", function()
    VoliaCharacterPreview.stop()
end)

RegisterNetEvent("volia:character:previewCamera", function(settings)
    VoliaCharacterPreview.setCamera(settings)
end)

RegisterNetEvent("volia:character:previewFreeze", function(value)
    VoliaCharacterPreview.setFrozen(value)
end)

CreateThread(function()
    while true do
        if active and VoliaCharacterPreviewConfig.clock.freeze then
            NetworkOverrideClockTime(
                VoliaCharacterPreviewConfig.clock.hour,
                VoliaCharacterPreviewConfig.clock.minute,
                0)
            Wait(1000)
        else
            Wait(500)
        end
    end
end)

CreateThread(function()
    while true do
        if active then
            local ped = PlayerPedId()
            if DoesEntityExist(ped) then
                setPreviewPhysics(ped, VoliaCharacterPreviewConfig.frozen)
                SetPedCanPlayAmbientAnims(ped, not VoliaCharacterPreviewConfig.frozen)
                SetPedCanPlayAmbientBaseAnims(ped, not VoliaCharacterPreviewConfig.frozen)
                SetPedCanPlayGestureAnims(ped, not VoliaCharacterPreviewConfig.frozen)
                SetPedCanPlayVisemeAnims(ped, not VoliaCharacterPreviewConfig.frozen, true)
                SetPedCanRagdoll(ped, not VoliaCharacterPreviewConfig.frozen)
                if VoliaCharacterPreviewConfig.frozen then
                    TaskStandStill(ped, -1)
                end
            end
            Wait(250)
        else
            Wait(500)
        end
    end
end)
