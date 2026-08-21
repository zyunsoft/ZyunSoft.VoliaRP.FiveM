VoliaPreviewActor = {}

local modelRequestId = 0
local bodyPoseRequestId = 0
local bodyPosePed = nil
local bodyPoseLoaded = false

local bodyPoseDictionary = 'amb@world_human_stand_impatient@male@no_sign@base'
local bodyPoseAnimation = 'base'

local function releaseBodyPose()
    bodyPosePed = nil
    bodyPoseLoaded = false
    RemoveAnimDict(bodyPoseDictionary)
end

local function requestBodyPose()
    bodyPoseRequestId = bodyPoseRequestId + 1
    local requestId = bodyPoseRequestId
    RequestAnimDict(bodyPoseDictionary)

    local deadline = GetGameTimer() + 5000
    while not HasAnimDictLoaded(bodyPoseDictionary) do
        if requestId ~= bodyPoseRequestId or GetGameTimer() >= deadline then
            return false
        end
        Wait(0)
    end

    bodyPoseLoaded = true
    return true
end

local function applyBodyPose(ped)
    if not DoesEntityExist(ped) or not bodyPoseLoaded then return false end

    if bodyPosePed ~= ped or not IsEntityPlayingAnim(ped, bodyPoseDictionary, bodyPoseAnimation, 3) then
        TaskPlayAnim(
            ped,
            bodyPoseDictionary,
            bodyPoseAnimation,
            8.0,
            -8.0,
            -1,
            1 + 8,
            0.0,
            true,
            true,
            true)
        bodyPosePed = ped
    end

    -- Утримуємо один і той самий кадр анімації: це прибирає дихання та idle-рухи.
    SetEntityAnimCurrentTime(ped, bodyPoseDictionary, bodyPoseAnimation, 0.0)
    SetEntityAnimSpeed(ped, bodyPoseDictionary, bodyPoseAnimation, 0.0)
    return true
end

local function keepStill(ped)
    if not DoesEntityExist(ped) then return end
    SetPedCanPlayAmbientIdles(ped, false, false)
    SetPedCanPlayAmbientAnims(ped, false)
    SetPedCanPlayAmbientBaseAnims(ped, false)
    SetPedCanPlayGestureAnims(ped, false)
    SetPedCanPlayVisemeAnims(ped, false, false)
    applyBodyPose(ped)
    FreezeEntityPosition(ped, true)
    SetEntityVelocity(ped, 0.0, 0.0, 0.0)
end

function VoliaPreviewActor.requestModel(modelName)
    if type(modelName) ~= 'string' or modelName == '' then return false end
    local hash = joaat(modelName)
    if not IsModelInCdimage(hash) or not IsModelValid(hash) then return false end
    modelRequestId = modelRequestId + 1
    local requestId = modelRequestId
    RequestModel(hash)

    local deadline = GetGameTimer() + 15000
    while not HasModelLoaded(hash) do
        if requestId ~= modelRequestId or GetGameTimer() >= deadline then
            SetModelAsNoLongerNeeded(hash)
            return false
        end
        Wait(0)
    end
    if requestId ~= modelRequestId then
        SetModelAsNoLongerNeeded(hash)
        return false
    end
    return true
end

function VoliaPreviewActor.cancelModelRequest()
    modelRequestId = modelRequestId + 1
    bodyPoseRequestId = bodyPoseRequestId + 1
end

function VoliaPreviewActor.applyHeadBlend(ped, blend)
    if blend == nil then return true end
    SetPedHeadBlendData(
        ped,
        blend.shapeFirst,
        blend.shapeSecond,
        blend.shapeThird or 0,
        blend.skinFirst,
        blend.skinSecond,
        blend.skinThird or 0,
        blend.shapeMix,
        blend.skinMix,
        blend.thirdMix or 0.0,
        false)

    local deadline = GetGameTimer() + 5000
    while DoesEntityExist(ped) and not HasPedHeadBlendFinished(ped) and GetGameTimer() < deadline do Wait(0) end
    return DoesEntityExist(ped) and HasPedHeadBlendFinished(ped)
end

function VoliaPreviewActor.stabilize(ped)
    if not DoesEntityExist(ped) then error('Пед сценарію не існує') end
    ClearPedTasksImmediately(ped)
    releaseBodyPose()
    if not requestBodyPose() then error('Не вдалося завантажити статичну позу ped') end
    ClearFacialIdleAnimOverride(ped)
    SetEntityInvincible(ped, true)
    SetEntityVisible(ped, true, false)
    SetEntityAlpha(ped, 255, false)
    SetEntityCollision(ped, false, false)
    SetEntityCompletelyDisableCollision(ped, true, false)
    SetEntityDynamic(ped, false)
    SetBlockingOfNonTemporaryEvents(ped, true)
    SetPedCanRagdoll(ped, false)
    SetPedCanPlayAmbientAnims(ped, false)
    SetPedCanPlayAmbientBaseAnims(ped, false)
    SetPedCanPlayGestureAnims(ped, false)
    SetPedCanPlayVisemeAnims(ped, false, false)
    SetPedCanHeadIk(ped, false)
    SetPedCanArmIk(ped, false)
    SetPedCanTorsoIk(ped, false)
    SetPedCanTorsoReactIk(ped, false)
    SetPedCanUseAutoConversationLookat(ped, false)
    SetPedMoveRateOverride(ped, 0.0)
    keepStill(ped)
    VoliaPreviewActor.clearAppearance(ped)
    return {
        position = GetEntityCoords(ped),
        heading = GetEntityHeading(ped)
    }
end

function VoliaPreviewActor.clearAppearance(ped)
    if not DoesEntityExist(ped) then return end
    ClearPedBloodDamage(ped)
    ResetPedVisibleDamage(ped)
    ClearPedLastWeaponDamage(ped)
    ClearPedEnvDirt(ped)
    ClearPedWetness(ped)
    SetPedSweat(ped, 0.0)
    for zone = 0, 5 do
        ClearPedDamageDecalByZone(ped, zone, 'ALL')
    end
end

local function lockFacialAnimation(ped, dictionary, animation, eyeOpening)
    if not DoesEntityExist(ped) then return end
    SetFacialIdleAnimOverride(ped, animation, dictionary)
    PlayFacialAnim(ped, animation, dictionary)
    SetEntityAnimCurrentTime(ped, dictionary, animation, 0.0)
    SetEntityAnimSpeed(ped, dictionary, animation, 0.0)
    SetPedCanPlayAmbientAnims(ped, false)
    SetPedCanPlayAmbientBaseAnims(ped, false)
    SetPedCanPlayGestureAnims(ped, false)
    SetPedCanPlayVisemeAnims(ped, false, false)
    SetPedFaceFeature(ped, 11, eyeOpening)
end

function VoliaPreviewActor.lockMaleNeutralFace(ped)
    lockFacialAnimation(ped, 'facials@gen_male@base', 'mood_normal_1', -1.0)
end

function VoliaPreviewActor.lockFemaleNeutralFace(ped)
    lockFacialAnimation(ped, 'facials@gen_female@base', 'mood_normal_1', -1.0)
end

function VoliaPreviewActor.enforce(ped, anchor)
    if not DoesEntityExist(ped) then return end
    keepStill(ped)
    if anchor ~= nil then
        SetEntityCoordsNoOffset(ped, anchor.position.x, anchor.position.y, anchor.position.z, false, false, false)
        SetEntityHeading(ped, anchor.heading)
    end
end

function VoliaPreviewActor.restore(ped)
    releaseBodyPose()
    if not DoesEntityExist(ped) then return end
    ClearPedTasksImmediately(ped)
    FreezeEntityPosition(ped, false)
    SetEntityDynamic(ped, true)
    SetEntityCompletelyDisableCollision(ped, false, false)
    SetEntityCollision(ped, true, true)
    SetEntityInvincible(ped, false)
    SetBlockingOfNonTemporaryEvents(ped, false)
    SetPedCanRagdoll(ped, true)
    SetPedCanPlayAmbientAnims(ped, true)
    SetPedCanPlayAmbientBaseAnims(ped, true)
    SetPedCanPlayAmbientIdles(ped, true, true)
    SetPedCanPlayGestureAnims(ped, true)
    SetPedCanPlayVisemeAnims(ped, true, false)
    ClearFacialIdleAnimOverride(ped)
    SetPedCanHeadIk(ped, true)
    SetPedCanArmIk(ped, true)
    SetPedCanTorsoIk(ped, true)
    SetPedCanTorsoReactIk(ped, true)
    SetPedCanUseAutoConversationLookat(ped, true)
    SetPedMoveRateOverride(ped, 1.0)
    ResetEntityAlpha(ped)
end
