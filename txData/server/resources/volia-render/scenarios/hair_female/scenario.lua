local function preloadHair(ped, drawable)
    SetPedPreloadVariationData(ped, 2, drawable, 0)
    local deadline = GetGameTimer() + 5000
    while not HasPedPreloadVariationDataFinished(ped) and GetGameTimer() < deadline do Wait(0) end
end

---@type table
VoliaRegisterPreviewScenario({
    id = 'hair_female',
    label = 'Волосся — жіночий персонаж',
    create = function()
        return VoliaPreviewPed.create('mp_f_freemode_01',
            { x = -1037.50, y = -2737.50, z = 20.05, heading = 148.90 },
            { warmupMs = 2000, timeoutMs = 15000, settleMs = 500 })
    end,
    camera = function(subject)
        local target, heading = VoliaPreviewPed.cameraTarget(subject.entity, 31086, 148.90)
        return target, heading, {
            distance = 1.20, angle = 10.0, pitch = 5.0,
            height = 0.04, targetHeight = 0.02, fov = 25.0
        }
    end,
    capture = function()
        return {
            source = { encoding = 'png', maxWidth = 1920, maxHeight = 1080, quality = 1.0 },
            initialSettleTime = 1500,
            settleTime = 300,
            crop = { width = 1024, height = 1024, centerX = 0.5, centerY = 0.45, zoom = 1.12, quality = 1.0 }
        }
    end,
    prepare = function(ped)
        VoliaPreviewWorld.useStillClearNoon()
        local anchor = VoliaPreviewActor.stabilize(ped)
        if not VoliaPreviewActor.applyHeadBlend(ped, {
            shapeFirst = 21, shapeSecond = 23, skinFirst = 21, skinSecond = 23, shapeMix = 0.5, skinMix = 0.5
        }) then error('Не вдалося застосувати форму голови') end
        SetPedDefaultComponentVariation(ped)
        SetPedComponentVariation(ped, 2, 0, 0, 0)
        SetPedHairColor(ped, 0, 0)
        SetPedHeadOverlay(ped, 1, 255, 0.0)
        SetPedHeadOverlay(ped, 2, 255, 0.0)
		VoliaPreviewActor.lockFemaleNeutralFace(ped)
        return anchor
    end,
    enforce = function(ped, subject)
        VoliaPreviewActor.enforce(ped, subject.anchor)
		VoliaPreviewActor.lockFemaleNeutralFace(ped)
        DisableAllControlActions(0)
    end,
    beforeCapture = function(ped)
		VoliaPreviewActor.lockFemaleNeutralFace(ped)
    end,
    cleanup = function(ped)
        VoliaPreviewActor.restore(ped)
        VoliaPreviewWorld.resetEnvironment()
    end,
    catalog = function(ped)
        local items = {}
        for drawable = 0, GetNumberOfPedDrawableVariations(ped, 2) - 1 do
            items[#items + 1] = {
                id = drawable,
                metadata = { category = 'hair', gender = 'female', drawable = drawable }
            }
        end
        return items
    end,
    apply = function(ped, item)
        local drawable = item.metadata.drawable
        preloadHair(ped, drawable)
        SetPedComponentVariation(ped, 2, drawable, 0, 0)
        ReleasePedPreloadVariationData(ped)
        SetPedHairColor(ped, 0, 0)
        SetPedHeadOverlay(ped, 1, 255, 0.0)
        SetPedHeadOverlay(ped, 2, 255, 0.0)
    end
})
