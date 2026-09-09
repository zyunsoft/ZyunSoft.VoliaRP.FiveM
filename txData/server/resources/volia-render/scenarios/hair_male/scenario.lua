local function preloadHair(ped, drawable)
    SetPedPreloadVariationData(ped, 2, drawable, 0)
    local deadline = GetGameTimer() + 5000
    while not HasPedPreloadVariationDataFinished(ped) and GetGameTimer() < deadline do Wait(0) end
end

---@type table
VoliaRegisterPreviewScenario({
    id = 'hair_male',
    label = 'Волосся — чоловічий персонаж',
    logCatalog = true,
    subject = {
        type = 'ped', model = 'mp_m_freemode_01',
        position = { x = -2037.50, y = -3737.50, z = 100.05, heading = 180.0 },
        streaming = { warmupMs = 2000, timeoutMs = 15000, settleMs = 500 }
    },
    camera = function(subject)
        local target, heading = VoliaPreviewPed.cameraTarget(subject.entity, 31086, 180.0)
        return target, heading, { distance = 1.20, angle = -15.0, pitch = 10.0, height = 0.04, targetHeight = 0.02, fov = 25.0 }
    end,
    capture = function()
        return {
            source = { encoding = 'jpg', maxWidth = 1280, maxHeight = 720, quality = 0.9 },
            initialSettleTime = 2000,
            settleTime = 300,
            crop = { width = 512, height = 512, centerX = 0.48, centerY = 0.40, zoom = 1.45, quality = 0.9 }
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
    end,
	beforeCapture = function(ped)
		VoliaPreviewActor.lockMaleNeutralFace(ped)
	end,
	cleanup = function(ped)
        VoliaPreviewWorld.resetEnvironment()
	end,
	catalog = function(ped)
		local items = {}

		local drawableCount = GetNumberOfPedDrawableVariations(ped, 2)
		local hairColorCount = GetNumHairColors()

		for drawable = 0, drawableCount - 1 do
			local textureCount = math.max(1, GetNumberOfPedTextureVariations(ped, 2, drawable))
			for texture = 0, textureCount - 1 do
				items[#items + 1] = {
					id = drawable * 1000 + texture,
					metadata = {
						category = 'hair',
						gender = 'male',
						drawable = drawable,
						texture = texture,
						hairColorCount = hairColorCount
					}
				}
			end
		end

		return items
	end,
	apply = function(ped, item)
		local drawable = item.metadata.drawable
		local texture = item.metadata.texture or 0

		preloadHair(ped, drawable)
		SetPedComponentVariation(ped, 2, drawable, texture, 0)
		ReleasePedPreloadVariationData(ped)

		SetPedHairColor(ped, 0, 0)
		SetPedHeadOverlay(ped, 1, 255, 0.0)
		SetPedHeadOverlay(ped, 2, 255, 0.0)
	end
})
