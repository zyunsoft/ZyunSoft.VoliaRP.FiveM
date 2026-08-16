---@type table
VoliaRegisterPreviewScenario({
    id = 'beard_male',
    label = 'Борода — чоловічий персонаж',
    stage = {
        position = { x = -1037.50, y = -2737.50, z = 1120.05, heading = 0.0 },
        camera = {
			distance = 0.75,
			angle = 170.0,
			pitch = -15.00,
			height = 0.04,
			targetHeight = 0.02,
			fov = 25.0
		},
        streaming = { warmupMs = 2000, timeoutMs = 15000, settleMs = 500 }
    },
    subject = { type = 'ped',
        gender = 'male', model = 'mp_m_freemode_01', cameraBone = 31086, teleport = true,
        freeze = true, enforceStaticPose = true, invincible = true,
        visible = true, alpha = 255, collision = false, clearTasks = true,
        blockEvents = true, ragdoll = false, ambientAnimations = false,
        ambientBaseAnimations = false, gestureAnimations = false, visemeAnimations = false,
        facial = { dictionary = 'facials@gen_male@variations@normal', animation = 'mood_normal_2' },
        headBlend = { shapeFirst = 21, shapeSecond = 0, skinFirst = 21, skinSecond = 0, shapeMix = 0.5, skinMix = 0.5 },
        zeroVelocity = true, disableControls = true
    },
    capture = {
        output = 'scenarios/beard_male/images',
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
        SetPedHeadOverlay(ped, 2, 255, 0.0)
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
    end,
	catalog = function(ped)
		local items = {
			-- {
			-- 	id = 'none',
			-- 	metadata = {
			-- 		category = 'beard',
			-- 		gender = 'male',
			-- 		overlay = 255
			-- 	}
			-- }
		}

		for value = 0, GetNumHeadOverlayValues(1) do
			items[#items + 1] = {
				id = value,
				metadata = {
					category = 'beard',
					gender = 'male',
					overlay = value
				}
			}
		end

		return items
	end,
	apply = function(ped, item)
		local overlay = item.metadata.overlay

		SetPedHeadOverlay(ped, 1, overlay, overlay == 255 and 0.0 or 1.0)

		if overlay ~= 255 then
			SetPedHeadOverlayColor(ped, 1, 1, 0, 0)
		end
	end
})
