local function preloadHair(ped, drawable)
    SetPedPreloadVariationData(ped, 2, drawable, 0)
    local deadline = GetGameTimer() + 5000
    while not HasPedPreloadVariationDataFinished(ped) and GetGameTimer() < deadline do Wait(0) end
end

---@type table
VoliaRegisterPreviewScenario({
    id = 'hair_female',
    label = 'Волосся — жіночий персонаж',
    logCatalog = true,
    subject = {
        type = 'ped', model = 'mp_f_freemode_01',
        position = { x = -1037.50, y = -2737.50, z = 1120.05, heading = 0.0 },
        streaming = { warmupMs = 2000, timeoutMs = 15000, settleMs = 500 }
    },
    camera = function(subject)
        local head, heading = VoliaPreviewPed.cameraTarget(subject.entity, 31086, 180.0)
        local target = vector3(head.x, head.y, head.z + 0.15)
        return target, heading, { distance = 0.85, angle = -15.0, pitch = -5.0, height = 0.20, fov = 27.0 }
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
    end,
    beforeCapture = function(ped)
		VoliaPreviewActor.lockFemaleNeutralFace(ped)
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
						gender = 'female',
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
