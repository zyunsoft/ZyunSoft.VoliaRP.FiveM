---@type table
VoliaRegisterPreviewScenario({
    id = 'eyebrows_female',
    label = 'Брови — жіночий персонаж',
    stage = {
        position = { x = -1037.50, y = -2737.50, z = 1120.05, heading = 0.0 },
        camera = {
			distance = 0.75,
			angle = 180.0,
			pitch = -10.00,
			height = 0.04,
			targetHeight = 0.02,
			fov = 25.0
		},
        streaming = { warmupMs = 2000, timeoutMs = 15000, settleMs = 500 }
    },
    subject = { type = 'ped',
        gender = 'female', model = 'mp_f_freemode_01', cameraBone = 31086, teleport = true,
        freeze = true, enforceStaticPose = true, invincible = true,
        visible = true, alpha = 255, collision = false, clearTasks = true,
        blockEvents = true, ragdoll = false, ambientAnimations = false,
        ambientBaseAnimations = false, gestureAnimations = false, visemeAnimations = false,
        facial = { dictionary = 'facials@gen_female@variations@normal', animation = 'mood_normal_1' },
        headBlend = { shapeFirst = 21, shapeSecond = 23, skinFirst = 21, skinSecond = 23, shapeMix = 0.5, skinMix = 0.5 },
        zeroVelocity = true, disableControls = true
    },
    capture = {
        output = 'scenarios/eyebrows_female/images',
        source = {
			encoding = 'jpg',
			maxWidth = 1280,
			maxHeight = 720,
			quality = 0.9
		},
        settleTime = 300,
		crop = {
			width = 512,
			height = 512,
			centerX = 0.46,
			centerY = 0.40,
			zoom = 1.45,
			quality = 0.9
		}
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
            items[#items + 1] = { id = value, metadata = { category = 'eyebrows', gender = 'female' } }
        end
        return items
    end,
    apply = function(ped, item)
        SetPedComponentVariation(ped, 2, 0, 0, 0)
        SetPedHeadOverlay(ped, 1, 255, 0.0)
        SetPedHeadOverlay(ped, 2, item.id, 1.0)
        SetPedHeadOverlayColor(ped, 2, 1, 0, 0)
		SetPedFaceFeature(ped, 11, 0.0)
		ClearPedBloodDamage(ped)
		ResetPedVisibleDamage(ped)
		ClearPedLastWeaponDamage(ped)
		ClearPedEnvDirt(ped)
		ClearPedWetness(ped)
		SetPedSweat(ped, 0.0)
		ClearPedDamageDecalByZone(ped, 0, 'ALL')
		ClearPedDamageDecalByZone(ped, 1, 'ALL')
		ClearPedDamageDecalByZone(ped, 2, 'ALL')
		ClearPedDamageDecalByZone(ped, 3, 'ALL')
		ClearPedDamageDecalByZone(ped, 4, 'ALL')
		ClearPedDamageDecalByZone(ped, 5, 'ALL')
    end
})
