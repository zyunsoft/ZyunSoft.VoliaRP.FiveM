---@type table
VoliaRegisterPreviewScenario({
    id = 'eyebrows_male',
    label = 'Брови — чоловічий персонаж',
    stage = {
        position = { x = -1037.50, y = -2737.50, z = 20.05, heading = 328.90 },
        camera = { distance = 0.98, offsetX = 0.0, height = 0.04, targetHeight = 0.01, fov = 32.0, settleMs = 500 },
        streaming = { warmupMs = 2000, timeoutMs = 15000, settleMs = 500 }
    },
    subject = { type = 'ped',
        gender = 'male', model = 'mp_m_freemode_01', cameraBone = 31086, teleport = true,
        freeze = true, enforceStaticPose = true, invincible = true,
        visible = true, alpha = 255, collision = false, clearTasks = true,
        blockEvents = true, ragdoll = false, ambientAnimations = false,
        ambientBaseAnimations = false, gestureAnimations = false, visemeAnimations = false,
        facial = { dictionary = 'facials@gen_male@variations@normal', animation = 'mood_normal_1' },
        headBlend = { shapeFirst = 0, shapeSecond = 1, skinFirst = 0, skinSecond = 1, shapeMix = 0.5, skinMix = 0.5 },
        zeroVelocity = true, disableControls = true
    },
    capture = {
        output = 'scenarios/eyebrows_male/images',
        source = { encoding = 'png', maxWidth = 1920, maxHeight = 1080, quality = 1.0 },
        settleTime = 300,
        crop = { width = 1024, height = 1024, centerX = 0.5, centerY = 0.30, zoom = 1.75, quality = 1.0 }
    },
    prepare = function(ped)
        SetPedDefaultComponentVariation(ped)
        SetPedComponentVariation(ped, 2, 0, 0, 0)
        SetPedHairColor(ped, 0, 0)
        SetPedHeadOverlay(ped, 1, 255, 0.0)
    end,
    catalog = function(ped)
        local items = {}
        for value = 0, GetNumHeadOverlayValues(2) - 1 do
            items[#items + 1] = { id = value, metadata = { category = 'eyebrows', gender = 'male' } }
        end
        return items
    end,
    apply = function(ped, item)
        SetPedComponentVariation(ped, 2, 0, 0, 0)
        SetPedHeadOverlay(ped, 1, 255, 0.0)
        SetPedHeadOverlay(ped, 2, item.id, 1.0)
        SetPedHeadOverlayColor(ped, 2, 1, 0, 0)
    end
})
