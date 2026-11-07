local root = 'txData/server/resources/volia/'
local callbacks, events, screen, requests = {}, {}, nil, {}
local ped, currentModel, visible, invincible, frozen = 10, 'mp_m_freemode_01', true, false, false
local appliedHair, appliedOverlay, profile, presentationActive, headBlend
local camera = { distance = 1.25, angle = 0, elevation = 0, fov = 35, height = 0 }
local cameraStarts = 0
local cameraUpdates = 0
local bareComponents = {}
local screenshots, captureMessages, nextFrameTasks = {}, {}, {}
local function noop() end
local env
local appearance = {
	getStandardCatalogs = function()
		return {
			hair = { { value = 'hair1', label = '1' }, { value = 'hair2', label = '2' } },
			eyebrows = { { value = 'native:0', label = '1' } },
			beard = { { value = 'native:0', label = '1' } },
			chestHair = { { value = 'native:255', label = 'Без стилю' }, { value = 'native:0', label = '1' } },
			skinAgeing = { { value = 'native:0', label = '1' } },
		}
	end,
	applyHair = function(data)
		appliedHair = data.appearanceHairCode
		return true
	end,
	applyOverlay = function(group, data)
		appliedOverlay = { group = group, data = data }
		return true
	end,
}
env = setmetatable({
	Volia = {
		Admin = {},
		Logger = { warn = noop, error = noop },
		Player = {
			CharacterModels = { byGender = { [1] = 'mp_m_freemode_01', [2] = 'mp_f_freemode_01' } },
			CharacterAppearance = {
                beginExternalPreview = function() end,
                endExternalPreview = function() end,
				isSpawning = function()
					return false
				end,
				clearAppearancePreview = noop,
			},
			Appearance = appearance,
		},
		Presentation = {
			isActive = function()
				return presentationActive
			end,
			stop = function()
				presentationActive = false
			end,
			start = function(_, value)
				profile = value
				camera.focus = value.camera.initialFocus
				presentationActive = true
				cameraStarts = cameraStarts + 1
				return true
			end,
			update = function(owner)
				assert(owner == 'photo-studio')
				cameraUpdates = cameraUpdates + 1
				return true
			end,
			configureCamera = function(_, values)
				for key, value in pairs(values) do
					camera[key] = value
				end
				return true
			end,
			cameraState = function()
				local snapshot = {}
				for key, value in pairs(camera) do
					snapshot[key] = value
				end
				return snapshot
			end,
		},
		UI = {
			registerScreen = function(id, definition)
				screen = dofile('tests/lua/page-fixture.lua')(env, id, definition)
			end,
		},
		World = {
			Time = { setPresentationOverride = noop, clearPresentationOverride = noop },
			Weather = { setPresentationOverride = noop, clearPresentationOverride = noop },
		},
	},
	RegisterNUICallback = function(name, callback)
		callbacks[name] = callback
	end,
	RegisterNetEvent = function(name, callback)
		events[name] = callback
	end,
	AddEventHandler = noop,
	PlayerPedId = function()
		return ped
	end,
	PlayerId = function()
		return 0
	end,
	IsEntityVisible = function()
		return visible
	end,
	SetEntityVisible = function(_, value)
		visible = value
	end,
	GetPlayerInvincible = function()
		return invincible
	end,
	SetPlayerInvincible = function(_, value)
		invincible = value
	end,
	IsEntityPositionFrozen = function()
		return frozen
	end,
	FreezeEntityPosition = function(_, value)
		frozen = value
	end,
	DoesEntityExist = function()
		return true
	end,
	IsEntityInWater = function()
		return false
	end,
	GetEntityModel = function()
		return currentModel
	end,
	GetHashKey = function(value)
		return value
	end,
	SetPlayerModel = function(_, model)
		currentModel = model
		ped = 11
	end,
	RequestModel = noop,
	HasModelLoaded = function()
		return true
	end,
	SetModelAsNoLongerNeeded = noop,
	GetGameTimer = function()
		return 0
	end,
	Wait = function()
		error('Unexpected wait in a ready scene')
	end,
	CreateThread = function(callback)
		callback()
	end,
	SetTimeout = function(delay, callback)
		if delay == 0 then
			nextFrameTasks[#nextFrameTasks + 1] = callback
		end
	end,
	GetResourceState = function()
		return 'started'
	end,
	exports = { screencapture = {
		requestScreenshot = function(_, options, callback)
			screenshots[#screenshots + 1] = callback
		end,
	} },
	SendNUIMessage = function(message)
		captureMessages[#captureMessages + 1] = message
	end,
	HasPedHeadBlendFinished = function()
		return true
	end,
	SetPedHeadOverlay = noop,
	SetPedHeadBlendData = function(...)
		headBlend = { ... }
	end,
	SetPedComponentVariation = function(_, component, drawable)
		bareComponents[component] = drawable
	end,
	SetPedEyeColor = noop,
	SetPedFaceFeature = noop,
	ClearPedDecorations = noop,
	TriggerEvent = noop,
	TriggerLatentServerEvent = function(name, _, ...)
		env.TriggerServerEvent(name, ...)
	end,
	TriggerServerEvent = function(name, id, session, action, data)
		assert(name == 'volia:photo-studio:request' and session == 7, 'Preview changes must not call appearance persistence')
		requests[#requests + 1] = { action = action, data = data }
		events['volia:photo-studio:result'](id, { ok = true, networkId = 99, path = 'captures/test.webp' })
	end,
}, { __index = _G })
env.Volia.Player.Spawn = { isSpawning = env.Volia.Player.CharacterAppearance.isSpawning or function()
	return spawning
end }
dofile('tools/tests/ui-contracts.lua')(env)
env.Volia.UI.requestServer = function(name, packet, callback)
	assert(name == 'photo-studio-request' and packet.sessionId == 7)
	requests[#requests + 1] = { action = packet.action, data = packet.data }
	callback({ ok = true, networkId = 99, path = 'captures/test.webp' })
end
assert(loadfile(root .. 'shared/core/clock.lua', 't', env))()
assert(loadfile(root .. 'client/core/animations/poses.lua', 't', env))()
dofile('tests/lua/photo-studio-definitions-fixture.lua')(env)
assert(loadfile(root .. 'client/features/admin/photo-studio.lua', 't', env))()
screen.onState({ data = { sessionId = 7, gender = 1 } })
assert(invincible, 'The isolated session must protect the player')
local function choose(data)
	local result
	callbacks['photo-studio-subject'](data, function(value)
		result = value
	end)
	assert(result and result.ok, result and result.error)
	return result
end
choose({ subject = 'hair', gender = 1, code = 'hair2' })
local beforeCameraStarts, beforeCameraUpdates = cameraStarts, cameraUpdates
local cameraResult, cameraResponses = nil, 0
callbacks['photo-studio-camera']({ distance = 1.6, angle = 25, elevation = 8, fov = 40, height = 0.2 }, function(value)
	cameraResult, cameraResponses = value, cameraResponses + 1
end)
assert(cameraResponses == 1 and cameraResult.ok, 'Camera edits must answer NUI once without calling a missing global')
assert(cameraResult.camera.distance == 1.6 and cameraResult.camera.angle == 25 and cameraResult.camera.fov == 40
	and cameraResult.camera.elevation == 8 and cameraResult.camera.height == 0.2, 'NUI receives the updated camera state')
assert(cameraStarts == beforeCameraStarts and cameraUpdates == beforeCameraUpdates + 1,
	'Camera edits update the current scoped presentation without restarting it')
local configureCamera = env.Volia.Presentation.configureCamera
env.Volia.Presentation.configureCamera = function() return false end
local rejectedCamera
callbacks['photo-studio-camera']({ distance = -1 }, function(value) rejectedCamera = value end)
assert(rejectedCamera and not rejectedCamera.ok and rejectedCamera.error, 'Rejected camera edits answer NUI with an error')
assert(cameraUpdates == beforeCameraUpdates + 1, 'Rejected camera edits do not refresh the presentation')
env.Volia.Presentation.configureCamera = configureCamera
assert(
	appliedHair == 'hair2'
		and #requests == 0
		and profile.ped.allowBlink == false
		and profile.ped.pose.kind == 'animation'
		and profile.ped.pose.speed == 0,
	'Photo sessions must use one still pose and always keep blinking disabled'
)
assert(
	profile.camera.focusPoints.head
		and profile.camera.focusPoints.body
		and profile.camera.focusPoints.torso
		and profile.camera.focusPoints.full,
	'Photo sessions must expose head, body, torso, and full-character camera targets'
)
assert(
	headBlend[2] == 0 and headBlend[3] == 0 and headBlend[5] == 0 and headBlend[6] == 0,
	'Male previews must use the configured male heritage defaults'
)
local beforeStarts = cameraStarts
choose({ subject = 'hair', gender = 1, code = 'hair1', preserveCamera = true })
assert(cameraStarts == beforeStarts, 'Changing the variant must preserve the existing camera and static pose')
local chest = choose({ subject = 'chestHair', gender = 1, code = 'native:0' })
assert(
	#chest.options == 2
		and appliedOverlay.group == 'chestHair'
		and appliedOverlay.data.appearanceChestHairCode == 'native:0'
		and bareComponents[3] == 15
		and bareComponents[8] == 15
		and bareComponents[11] == 15
		and profile.camera.initialFocus == 'body',
	'Chest hair must use its male catalog, bare torso, and body camera focus'
)
choose({ subject = 'hair', gender = 1, code = 'hair1', preserveCamera = true })
assert(camera.focus == 'body', 'Mixed scenarios must preserve the body focus from the saved camera')
choose({ subject = 'eyebrows', gender = 2, code = 'native:0', preserveCamera = true })
assert(camera.focus == 'body', 'Changing models must preserve the camera focus before the old presentation stops')
choose({ subject = 'chestHair', gender = 1, code = 'native:0' })
local unsupportedChest
callbacks['photo-studio-subject']({ subject = 'chestHair', gender = 2 }, function(value)
	unsupportedChest = value
end)
assert(unsupportedChest and not unsupportedChest.ok, 'Chest hair must not support female models')
choose({ subject = 'eyebrows', gender = 2, code = 'native:0' })
assert(
	currentModel == 'mp_f_freemode_01' and appliedOverlay.group == 'eyebrows' and #requests == 0,
	'Gender and appearance changes must remain local to the studio'
)
assert(
	headBlend[2] == 21 and headBlend[3] == 21 and headBlend[5] == 21 and headBlend[6] == 21,
	'Female previews must use the same feminine heritage default as character creation'
)
local beforeNoBlinkOverride = cameraStarts
choose({ subject = 'eyebrows', gender = 2, code = 'native:0', noBlink = false, preserveCamera = true })
assert(cameraStarts == beforeNoBlinkOverride and profile.ped.allowBlink == false, 'Client requests must not be able to enable blinking')
local unsupported
callbacks['photo-studio-subject']({ subject = 'eyes', gender = 2 }, function(value)
	unsupported = value
end)
assert(unsupported and not unsupported.ok, 'Subjects not currently supported must be rejected')
local originalHair = appearance.applyHair
appearance.applyHair = function()
	error('Injected native failure')
end
local failedScene
callbacks['photo-studio-subject']({ subject = 'hair', gender = 2, code = 'hair1' }, function(value)
	failedScene = value
end)
assert(failedScene and not failedScene.ok, 'A failed native must answer the NUI request and release the busy flag')
appearance.applyHair = originalHair
appearance.applyHair = function()
	return false
end
local unappliedScene
callbacks['photo-studio-subject']({ subject = 'hair', gender = 2, code = 'hair1' }, function(value)
	unappliedScene = value
end)
assert(unappliedScene and not unappliedScene.ok, 'A rejected appearance change must not be reported as a ready scene for capture')
appearance.applyHair = originalHair
choose({ subject = 'hair', gender = 2, code = 'hair1' })
local capture
callbacks['photo-studio-capture']({ subject = 'hair', code = 'hair1' }, function(value)
	capture = value
end)
assert(capture == nil and #screenshots == 1, 'Capture must wait for the buffer warmup')
screenshots[1]('previous-buffer')
assert(#captureMessages == 0 and #nextFrameTasks == 1, 'The previous buffer must not be sent for saving')
nextFrameTasks[1]()
assert(#screenshots == 2, 'The current variant must be captured again after warmup completes')
screenshots[2]('current-variant')
assert(
	#captureMessages == 1 and captureMessages[1].payload.data == 'current-variant',
	'Only the second screenshot of the current variant may be cropped and saved'
)
callbacks['photo-studio-crop-result']({ captureId = captureMessages[1].payload.captureId, image = 'encoded-current-variant' }, noop)
assert(capture.ok and requests[#requests].data.camera.focus == camera.focus and requests[#requests].data.noBlink == true)
local cancelledCapture
callbacks['photo-studio-capture']({ subject = 'hair', code = 'hair1' }, function(value)
	cancelledCapture = value
end)
assert(#screenshots == 3)
screen.onClose()
assert(cancelledCapture and not cancelledCapture.ok, 'Closing during warmup must finish the outstanding request')
screenshots[3]('late-buffer')
assert(#nextFrameTasks == 1 and #captureMessages == 1, 'A late warmup must not start another capture after closing')
assert(
	visible and not invincible and not frozen and not presentationActive,
	'Closing the studio must release player visibility, protection, freeze, and camera'
)
print('PASS: supported photo subjects, gender-specific face defaults, forced no-blink, camera continuity, capture metadata, and cleanup')
