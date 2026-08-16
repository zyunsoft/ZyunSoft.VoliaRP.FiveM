VoliaPreviewActor = {}

local modelRequestId = 0

function VoliaPreviewActor.requestModel(modelName)
    if type(modelName) ~= 'string' or modelName == '' then return false end
    local hash = joaat(modelName)
    if not IsModelInCdimage(hash) or not IsModelValid(hash) then return false end
    modelRequestId = modelRequestId + 1
    local requestId = modelRequestId
    RequestModel(hash)

    local deadline = GetGameTimer() + 15000
    while not HasModelLoaded(hash) do
        if requestId ~= modelRequestId or GetGameTimer() >= deadline then return false end
        Wait(0)
    end
    return true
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
    while not HasPedHeadBlendFinished(ped) and GetGameTimer() < deadline do Wait(0) end
    return HasPedHeadBlendFinished(ped)
end

function VoliaPreviewActor.applyConstraints(ped, settings, continuous)
    if not DoesEntityExist(ped) then return end
    if settings.freeze then FreezeEntityPosition(ped, true) end
    if settings.zeroVelocity then SetEntityVelocity(ped, 0.0, 0.0, 0.0) end
    if settings.invincible then SetEntityInvincible(ped, true) end
    if settings.visible then SetEntityVisible(ped, true, false) end
    if settings.alpha ~= nil then SetEntityAlpha(ped, settings.alpha, false) end
    if settings.collision ~= nil then SetEntityCollision(ped, settings.collision, false) end
    if settings.collision == false then
        SetEntityCompletelyDisableCollision(ped, true, false)
        SetEntityDynamic(ped, false)
    end
    if settings.clearTasks and (not continuous or settings.enforceStaticPose) then ClearPedTasksImmediately(ped) end
    if settings.blockEvents then SetBlockingOfNonTemporaryEvents(ped, true) end
    if settings.ragdoll == false then SetPedCanRagdoll(ped, false) end
    if settings.ambientAnimations == false then SetPedCanPlayAmbientAnims(ped, false) end
    if settings.ambientBaseAnimations == false then SetPedCanPlayAmbientBaseAnims(ped, false) end
    if settings.gestureAnimations == false then SetPedCanPlayGestureAnims(ped, false) end
    if settings.visemeAnimations == false then SetPedCanPlayVisemeAnims(ped, false, false) end
    if settings.facial ~= nil then
        SetFacialIdleAnimOverride(ped, settings.facial.animation, settings.facial.dictionary)
        PlayFacialAnim(ped, settings.facial.animation, settings.facial.dictionary)
    end
    if settings.enforceStaticPose then
        SetPedCanHeadIk(ped, false)
        SetPedCanArmIk(ped, false)
        SetPedCanTorsoIk(ped, false)
        SetPedCanTorsoReactIk(ped, false)
        SetPedCanUseAutoConversationLookat(ped, false)
        SetPedMoveRateOverride(ped, 0.0)
    end
end

function VoliaPreviewActor.restore(ped)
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
    SetPedCanPlayGestureAnims(ped, true)
    SetPedCanPlayVisemeAnims(ped, true, false)
    ClearFacialIdleAnimOverride(ped)
    SetPedCanHeadIk(ped, true)
    SetPedCanArmIk(ped, true)
    SetPedCanTorsoIk(ped, true)
    SetPedCanTorsoReactIk(ped, true)
    SetPedCanUseAutoConversationLookat(ped, true)
    ResetEntityAlpha(ped)
end
