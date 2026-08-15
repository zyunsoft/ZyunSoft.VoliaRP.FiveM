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

VoliaCharacterPreview = {}

local active = false
local starting = false
local camera = nil
local modelRequestId = 0
local activeModel = nil

function VoliaCharacterPreview.isActive()
    return active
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
    if not IsModelInCdimage(modelHash) or not IsModelValid(modelHash) then
        return nil
    end

    modelRequestId = modelRequestId + 1
    local requestId = modelRequestId
    RequestModel(modelHash)
    local deadline = GetGameTimer() + 2500
    while not HasModelLoaded(modelHash) do
        if requestId ~= modelRequestId or GetGameTimer() >= deadline then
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

local function applyFace(ped, face)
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

    local features = face.features
    if type(features) == "table" then
        local names = {
            "noseWidth", "nosePeakHeight", "nosePeakLength", "noseBoneHeight",
            "nosePeakLowering", "noseBoneTwist", "eyebrowHeight", "eyebrowDepth",
            "cheekboneHeight", "cheekboneWidth", "cheekWidth", "eyesSize",
            "lipsThickness", "jawBoneWidth", "jawBoneBackLength", "chinBoneLowering",
            "chinBoneLength", "chinBoneWidth", "chinDimple", "neckThickness"
        }
        for index, name in ipairs(names) do
            local value = features[name]
            if type(value) == "table" then value = value.value end
            SetPedFaceFeature(ped, index - 1, readNumber(value, 0.0, -1.0, 1.0))
        end
    end

    local eyeColor = face.eyeColor
    if type(eyeColor) == "table" then eyeColor = eyeColor.value end
    if isFiniteNumber(eyeColor) then
        SetPedEyeColor(ped, math.floor(readNumber(eyeColor, 0, 0, 31)))
    end
end

local function loadPreviewScene(location)
    SetFocusPosAndVel(location.x, location.y, location.z, 0.0, 0.0, 0.0)
    RequestCollisionAtCoord(location.x, location.y, location.z)
end

local function resolveGroundZ(location)
    return location.z + (location.spawnHeightOffset or 0.0)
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
    SetCamActive(camera, true)
    SetCamFov(camera, readNumber(settings.fov, 42.0, 20.0, 80.0))
    local position, target = getCameraOrbit(ped)
    SetCamCoord(camera, position.x, position.y, position.z)
    PointCamAtCoord(camera, target.x, target.y, target.z)
    RenderScriptCams(true, true, settings.transitionMilliseconds, true, true)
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
        starting = false
        return false
    end

    SetPlayerModel(PlayerId(), modelHash)
    SetModelAsNoLongerNeeded(modelHash)
    Wait(0)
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
    SetPedDefaultComponentVariation(ped)
    Wait(0)
    applyFace(ped, data.appearance and data.appearance.face)
    active = true
    starting = false
    VoliaCharacterPreview.setFrozen(true)
    startCamera(ped)
    Wait(0)
    updateCameraTransform(ped)
    ClearFocus()
    print(("[Volia] Character preview активовано: модель=%s, камера=%.1f, FOV=%.1f")
        :format(tostring(modelName), VoliaCharacterPreviewConfig.camera.offset.z, VoliaCharacterPreviewConfig.camera.fov))
    return true
end

function VoliaCharacterPreview.update(data)
    if type(data) ~= "table" or type(data.model) ~= "table" then return false end
    if not active or activeModel ~= data.model.id then
        return VoliaCharacterPreview.start(data)
    end

    applyFace(PlayerPedId(), data.appearance and data.appearance.face)
    return true
end

function VoliaCharacterPreview.stop()
    local wasActive = active or activeModel ~= nil
        or (camera ~= nil and DoesCamExist(camera))
    if not wasActive then
        return false
    end

    active = false
    starting = false
    activeModel = nil
    modelRequestId = modelRequestId + 1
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
