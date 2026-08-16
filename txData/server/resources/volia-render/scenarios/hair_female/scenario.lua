local function preloadHair(ped, drawable)
    SetPedPreloadVariationData(ped, 2, drawable, 0)
    local deadline = GetGameTimer() + 5000
    while not HasPedPreloadVariationDataFinished(ped) and GetGameTimer() < deadline do Wait(0) end
end

---@type table
VoliaRegisterPreviewScenario({
    id = 'hair_female',
    label = 'Волосся — жіночий персонаж',
    stage = {
        position = { x = -1037.50, y = -2737.50, z = 20.05, heading = 328.90 },
        camera = { distance = 0.90, offsetX = 0.0, height = 0.04, targetHeight = 0.01, fov = 32.0, settleMs = 500 },
        streaming = { warmupMs = 2000, timeoutMs = 15000, settleMs = 500 }
    },
    subject = { type = 'ped',
        gender = 'female',
        model = 'mp_f_freemode_01', cameraBone = 31086,
        teleport = true,
        freeze = true,
        enforceStaticPose = true,
        invincible = true,
        visible = true,
        alpha = 255,
        collision = false,
        clearTasks = true,
        blockEvents = true,
        ragdoll = false,
        ambientAnimations = false,
        ambientBaseAnimations = false, gestureAnimations = false, visemeAnimations = false,
        facial = { dictionary = 'facials@gen_female@variations@normal', animation = 'mood_normal_1' },
        headBlend = { shapeFirst = 21, shapeSecond = 23, skinFirst = 21, skinSecond = 23, shapeMix = 0.5, skinMix = 0.5 },
        zeroVelocity = true,
        disableControls = true
    },
    capture = {
        output = 'scenarios/hair_female/images',
        source = { encoding = 'png', maxWidth = 1920, maxHeight = 1080, quality = 1.0 },
        settleTime = 300,
        crop = { width = 1024, height = 1024, centerX = 0.5, centerY = 0.45, zoom = 1.12, quality = 1.0 }
    },
    prepare = function(ped)
        SetPedDefaultComponentVariation(ped)
        SetPedComponentVariation(ped, 2, 0, 0, 0)
        SetPedHairColor(ped, 0, 0)
        SetPedHeadOverlay(ped, 1, 255, 0.0)
        SetPedHeadOverlay(ped, 2, 255, 0.0)
    end,
    catalog = function(ped)
        local items = {}
        for value = 0, GetNumberOfPedDrawableVariations(ped, 2) - 1 do
            items[#items + 1] = { id = value, metadata = { category = 'hair', gender = 'female' } }
        end
        return items
    end,
    apply = function(ped, item)
        preloadHair(ped, item.id)
        SetPedComponentVariation(ped, 2, item.id, 0, 0)
        ReleasePedPreloadVariationData(ped)
        SetPedHairColor(ped, 0, 0)
        SetPedHeadOverlay(ped, 1, 255, 0.0)
        SetPedHeadOverlay(ped, 2, 255, 0.0)
    end
})
