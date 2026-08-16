---@type table
VoliaRegisterPreviewScenario({
    id = 'beard_male',
    label = 'Борода — чоловічий персонаж',
    create = function()
        return VoliaPreviewPed.create('mp_m_freemode_01',
            { x = -1037.50, y = -2737.50, z = 1120.05, heading = 0.0 },
            { warmupMs = 2000, timeoutMs = 15000, settleMs = 500 })
    end,
    camera = function(subject)
        local target, heading = VoliaPreviewPed.cameraTarget(subject.entity, 31086, 0.0)
        return target, heading, { distance = 0.75, angle = 0.0, pitch = -15.0, height = 0.04, targetHeight = 0.02, fov = 25.0 }
    end,
    capture = function()
        return {
            source = { encoding = 'jpg', maxWidth = 1280, maxHeight = 720, quality = 0.9 },
            initialSettleTime = 1500,
            settleTime = 300,
            crop = { width = 512, height = 512, centerX = 0.46, centerY = 0.40, zoom = 1.45, quality = 0.9 }
        }
    end,
    prepare = function(ped)
        VoliaPreviewWorld.useSunnyNoon()
        local anchor = VoliaPreviewActor.stabilize(ped)
        if not VoliaPreviewActor.applyHeadBlend(ped, {
            shapeFirst = 21, shapeSecond = 0, skinFirst = 21, skinSecond = 0, shapeMix = 0.5, skinMix = 0.5
        }) then error('Не вдалося застосувати форму голови') end
        SetPedDefaultComponentVariation(ped)
        SetPedComponentVariation(ped, 2, 0, 0, 0)
        SetPedHairColor(ped, 0, 0)
        SetPedHeadOverlay(ped, 1, 255, 0.0)
        SetPedHeadOverlay(ped, 2, 255, 0.0)
		VoliaPreviewActor.lockMaleNeutralFace(ped)
        return anchor
    end,
	 enforce = function(ped, subject)
        VoliaPreviewActor.enforce(ped, subject.anchor)
		VoliaPreviewActor.lockMaleNeutralFace(ped)
        DisableAllControlActions(0)
    end,
	beforeCapture = function(ped)
		VoliaPreviewActor.lockMaleNeutralFace(ped)
	end,
	cleanup = function(ped)
		VoliaPreviewActor.restore(ped)
		VoliaPreviewWorld.resetEnvironment()
	end,
	catalog = function(ped)
		local items = {}

		for value = 0, GetNumHeadOverlayValues(1) - 1 do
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

		SetPedHeadOverlay(ped, 1, overlay, 1.0)
		SetPedHeadOverlayColor(ped, 1, 1, 0, 0)
	end
})
