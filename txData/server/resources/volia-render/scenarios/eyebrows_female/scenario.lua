---@type table
VoliaRegisterPreviewScenario({
    id = 'eyebrows_female',
    label = 'Брови — жіночий персонаж',
    logCatalog = true,
    subject = {
        type = 'ped', model = 'mp_f_freemode_01',
        position = { x = -1037.50, y = -2737.50, z = 1120.05, heading = 0.0 },
        streaming = { warmupMs = 2000, timeoutMs = 15000, settleMs = 500 }
    },
    camera = function(subject)
        local head, heading = VoliaPreviewPed.cameraTarget(subject.entity, 31086, 180.0)
        local target = vector3(head.x, head.y, head.z + 0.08)
        return target, heading, { distance = 0.5, angle = -15.0, pitch = -5.0, height = 0.20, fov = 27.0 }
    end,
    capture = function()
        return {
            source = { encoding = 'jpg', maxWidth = 1280, maxHeight = 720, quality = 0.9 },
            initialSettleTime = 1500,
            settleTime = 300,
            crop = { width = 512, height = 512, centerX = 0.50, centerY = 0.48, zoom = 1.20, quality = 0.9 }
        }
    end,
    prepare = function(ped)
        VoliaPreviewWorld.useSunnyNoon()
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
    end,
	beforeCapture = function(ped)
		VoliaPreviewActor.lockFemaleNeutralFace(ped)
	end,
	cleanup = function(ped)
        VoliaPreviewWorld.resetEnvironment()
	end,
    catalog = function(ped)
        local items = {}
        for overlay = 0, GetNumHeadOverlayValues(2) - 1 do
            items[#items + 1] = {
                id = overlay,
                metadata = {
					category = 'eyebrows',
					gender = 'female',
					overlay = overlay
				}
            }
        end
        return items
    end,
    apply = function(ped, item)
        SetPedComponentVariation(ped, 2, 0, 0, 0)
        SetPedHeadOverlay(ped, 1, 255, 0.0)
        SetPedHeadOverlay(ped, 2, item.metadata.overlay, 1.0)
        SetPedHeadOverlayColor(ped, 2, 1, 0, 0)
    end
})
