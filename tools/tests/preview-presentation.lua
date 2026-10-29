local root = 'txData/server/resources/volia/'
local callbacks = {}
local events = {}
local errors = {}
local noop = function() end
Volia = { Logger = {
	error = function(message)
		errors[#errors + 1] = message
	end,
} }
RegisterNUICallback = function(name, callback)
	callbacks[name] = callback
end

local playerPed = 10
local playerInvincible = false
local frozen = false
local freezeCalls = 0
local inWater = false
local worldPosition = { x = 5, y = 7, z = 10 }
local cameraPosition
local cameraTarget
local nextCamera = 77
local cameraReleased = {}
local ambientIdleCalls = {}
local ambientBaseCalls = {}
local facialLoaded = false
local male = true
local facialCalls = {}
local facialClears = {}
local releasedDictionaries = {}
local requestedDictionaries = {}
local facialTimes = {}
local facialSpeeds = {}

IsPedMale = function()
	return male
end
GetGameTimer = function()
	return 0
end
RequestAnimDict = function(dictionary)
	requestedDictionaries[#requestedDictionaries + 1] = dictionary
end
HasAnimDictLoaded = function()
	return facialLoaded
end
RemoveAnimDict = function(dictionary)
	releasedDictionaries[#releasedDictionaries + 1] = dictionary
end
SetFacialIdleAnimOverride = function(ped, animation, dictionary)
	facialCalls[#facialCalls + 1] = { ped = ped, animation = animation, dictionary = dictionary }
end
PlayFacialAnim = function(_, animation, dictionary)
	assert(animation == 'mood_normal_1' and dictionary == requestedDictionaries[#requestedDictionaries])
end
SetEntityAnimCurrentTime = function(_, _, _, value)
	facialTimes[#facialTimes + 1] = value
end
SetEntityAnimSpeed = function(_, _, _, value)
	facialSpeeds[#facialSpeeds + 1] = value
end
ClearFacialIdleAnimOverride = function(ped)
	facialClears[#facialClears + 1] = ped
end

PlayerPedId = function()
	return playerPed
end
PlayerId = function()
	return 0
end
DoesEntityExist = function(entity)
	return entity == playerPed or entity == 20
end
GetEntityCoords = function()
	return worldPosition
end
GetOffsetFromEntityInWorldCoords = function(_, x, y, z)
	return { x = worldPosition.x + x, y = worldPosition.y + y, z = worldPosition.z + z }
end
vector3 = function(x, y, z)
	return { x = x, y = y, z = z }
end
IsEntityPositionFrozen = function()
	return frozen
end
FreezeEntityPosition = function(_, value)
	frozen = value
	freezeCalls = freezeCalls + 1
end
IsEntityInWater = function()
	return inWater
end
GetPlayerInvincible = function()
	return playerInvincible
end
SetPlayerInvincible = function(_, value)
	playerInvincible = value
end
SetEntityVelocity = noop
CreateCam = function()
	return nextCamera
end
DoesCamExist = function(camera)
	return camera == nextCamera
end
SetCamFov = noop
SetCamActive = noop
SetCamCoord = function(_, x, y, z)
	cameraPosition = { x = x, y = y, z = z }
end
PointCamAtCoord = function(_, x, y, z)
	cameraTarget = { x = x, y = y, z = z }
end
RenderScriptCams = function(render)
	events[#events + 1] = render and 'render' or 'gameplay'
end
DestroyCam = function(camera)
	assert(events[#events] == 'gameplay', 'The gameplay camera must be restored before destroying the preview camera')
	cameraReleased[#cameraReleased + 1] = camera
	events[#events + 1] = 'destroy'
end
SetGameplayCamRelativeHeading = function()
	events[#events + 1] = 'heading'
end
SetGameplayCamRelativePitch = function()
	events[#events + 1] = 'pitch'
end
ClearPedTasksImmediately = function()
	events[#events + 1] = 'clear-pose'
end
TaskStartScenarioInPlace = function(_, name)
	events[#events + 1] = 'pose:' .. name
end

for _, native in ipairs({
	'SetPedCanPlayAmbientAnims',
	'SetPedCanPlayAmbientBaseAnims',
	'SetPedCanPlayGestureAnims',
	'SetPedCanPlayVisemeAnims',
	'SetPedCanRagdoll',
	'SetPedCanHeadIk',
	'SetPedCanArmIk',
	'SetPedCanTorsoIk',
	'SetPedCanTorsoReactIk',
	'SetPedCanUseAutoConversationLookat',
	'SetPedMoveRateOverride',
	'SetBlockingOfNonTemporaryEvents',
}) do
	_G[native] = noop
end
SetPedCanPlayAmbientBaseAnims = function(_, allowed)
	ambientBaseCalls[#ambientBaseCalls + 1] = allowed
end
SetPedCanPlayAmbientIdles = function(_, blockIdleClips, removeIdleClipIfPlaying)
	ambientIdleCalls[#ambientIdleCalls + 1] = {
		blockIdleClips = blockIdleClips,
		removeIdleClipIfPlaying = removeIdleClipIfPlaying,
	}
end

dofile('tools/tests/ui-contracts.lua')(_G)
AddEventHandler = function(name, callback) events[name] = callback end
dofile(root .. 'client/core/player/protection.lua')
dofile(root .. 'shared/core/clock.lua')
dofile(root .. 'client/core/presentation/preview.lua')

local profile = {
	camera = {
		fov = 35,
		initialFocus = 'head',
		initialAngle = 0,
		initialElevation = 0,
		zoomStep = 0.5,
		focusPoints = {
			head = { offset = { x = 0, y = 0, z = 1 }, distance = 1 },
			body = { offset = { x = 0, y = 0, z = 0.5 }, distance = 2 },
			torso = { offset = { x = 0, y = 0, z = 0.1 }, distance = 2.7 },
			full = { offset = { x = 0, y = 0, z = 0.1 }, distance = 3.6 },
		},
	},
	ped = {
		freeze = true,
		stopVelocity = true,
		invincible = true,
		allowBlink = false,
		pose = { kind = 'scenario', name = 'WORLD_HUMAN_STAND_IMPATIENT' },
	},
}

assert(Volia.Presentation.start('test-screen', profile))
assert(Volia.Presentation.isActive('test-screen'))
assert(not Volia.Presentation.isActive('another-screen'))
assert(Volia.Presentation.update('test-screen'))
assert(
	#facialCalls == 0 and requestedDictionaries[1] == 'facials@gen_male@base',
	'The facial dictionary must load before the face is frozen'
)
assert(frozen and playerInvincible, 'Preview must freeze and protect the player ped')
assert(
	ambientIdleCalls[1].blockIdleClips == true and ambientIdleCalls[1].removeIdleClipIfPlaying == true,
	'Preview sessions must block ambient idle clips when blinking is disabled'
)
assert(ambientBaseCalls[1] == false, 'Preview sessions must disable base animations when eye blinking is off')
assert(
	cameraPosition.z == 11 and cameraTarget.x == 5 and cameraTarget.y == 7 and cameraTarget.z == 11,
	'Camera position and focus must use world coordinates relative to the ped height'
)
local initialPoseCount = 0
for _, event in ipairs(events) do
	if event == 'pose:WORLD_HUMAN_STAND_IMPATIENT' then
		initialPoseCount = initialPoseCount + 1
	end
end
assert(initialPoseCount == 1, 'Preview must apply the configured pose')
facialLoaded = true
Volia.Presentation.update('test-screen')
assert(
	#facialCalls == 1 and facialCalls[1].animation == 'mood_normal_1' and facialTimes[1] == 0 and facialSpeeds[1] == 0,
	'No-blink previews must freeze the neutral facial animation independently of the body pose'
)
assert(#ambientIdleCalls == 2, 'Ambient idle blocking must be applied again on every preview frame')
local poseCount = 0
for _, event in ipairs(events) do
	if event == 'pose:WORLD_HUMAN_STAND_IMPATIENT' then
		poseCount = poseCount + 1
	end
end
assert(poseCount == 1, 'A scenario pose must only start once per preview session')

assert(Volia.Presentation.focus('test-screen', 'body'))
assert(Volia.Presentation.focus('test-screen', 'torso'))
assert(Volia.Presentation.focus('test-screen', 'full'))
assert(not Volia.Presentation.focus('test-screen', 'missing'))
assert(Volia.Presentation.zoom('test-screen', 1))
assert(Volia.Presentation.orbit('test-screen', 10, -5))
assert(Volia.Presentation.reset('test-screen'))
local wrongOwnerResult
callbacks['preview-camera-zoom']({ owner = 'another-screen', delta = 1 }, function(result)
	wrongOwnerResult = result
end)
assert(wrongOwnerResult.ok == false, 'Camera controls must reject an unrelated screen owner')
local correctOwnerResult
callbacks['preview-camera-focus']({ owner = 'test-screen', focus = 'head' }, function(result)
	correctOwnerResult = result
end)
assert(correctOwnerResult.ok == true, 'Shared NUI controls must route to the active preview')
assert(Volia.Presentation.configureCamera('test-screen', { distance = 2, angle = 45, elevation = 10, fov = 55, height = 0.2 }))
local configured = Volia.Presentation.cameraState('test-screen')
assert(configured.focus == 'head')
assert(Volia.Presentation.configureCamera('test-screen', { focus = 'body' }))
assert(Volia.Presentation.cameraState('test-screen').focus == 'body')
assert(Volia.Presentation.configureCamera('test-screen', configured))
assert(Volia.Presentation.cameraState('test-screen').focus == 'head')
assert(not Volia.Presentation.configureCamera('test-screen', { focus = 'missing', distance = 3 }))
assert(configured.distance == 2 and configured.fov == 55 and configured.height == 0.2 and math.abs(configured.angle - 45) < 0.001)
assert(not Volia.Presentation.configureCamera('test-screen', { distance = 3, fov = 1000 }))
assert(Volia.Presentation.cameraState('test-screen').distance == 2, 'Invalid camera settings must not partially apply')
assert(Volia.Presentation.reset('test-screen'))
assert(Volia.Presentation.cameraState('test-screen').height == 0 and Volia.Presentation.cameraState('test-screen').fov == 35)

inWater = true
assert(Volia.Presentation.update('test-screen'))
assert(not frozen, 'A presentation preview must not keep the player frozen in water')
assert(
	facialClears[1] == playerPed and facialSpeeds[#facialSpeeds] == 1 and releasedDictionaries[1] == 'facials@gen_male@base',
	'Releasing a preview in water must restore facial playback and release its dictionary'
)
assert(playerInvincible, 'Invincibility must remain active while the preview owns the ped')
assert(Volia.Presentation.stop('test-screen'))
assert(not Volia.Presentation.isActive())
assert(not playerInvincible, 'Stopping preview must restore the captured invincibility')
assert(
	cameraReleased[1] == 77 and table.concat(events, ',', #events - 3) == 'gameplay,destroy,heading,pitch',
	'Stopping preview must hand control back before releasing the camera and reset its offsets'
)
assert(not Volia.Presentation.stop('test-screen'), 'Stopping an inactive session must be harmless')
assert(#errors == 0, table.concat(errors, '\n'))

local previewTarget
local genericProfile = {
	camera = { initialFocus = 'item', focusPoints = { item = { distance = 2 } } },
	getTarget = function()
		return previewTarget
	end,
}
assert(Volia.Presentation.start('photo-studio', genericProfile))
assert(not Volia.Presentation.update('photo-studio'), 'A missing photo subject must wait instead of showing the player ped')
previewTarget = 20
assert(Volia.Presentation.update('photo-studio'), 'The camera can follow an explicitly selected entity')
assert(not frozen, 'A camera-only profile must not freeze its target by default')
Volia.Presentation.stop('photo-studio')

for _, pedProfile in ipairs({ false, { freeze = false, restoreFrozen = false } }) do
	frozen = true
	inWater = true
	local beforeFreezeCalls = freezeCalls
	genericProfile.ped = pedProfile or nil
	assert(Volia.Presentation.start('camera-only', genericProfile))
	assert(Volia.Presentation.update('camera-only'))
	Volia.Presentation.stop('camera-only')
	assert(
		frozen and freezeCalls == beforeFreezeCalls,
		'A camera-only session must preserve an already frozen target in water, including restoreFrozen=false profiles'
	)
end

inWater = false
frozen = false
profile.ped.pose.lockAmbient = false
local beforePoseEvents = #events
assert(Volia.Presentation.start('unlocked-pose', profile))
assert(Volia.Presentation.update('unlocked-pose'))
local beforeRepeatedFace = #facialCalls
assert(Volia.Presentation.update('unlocked-pose'))
assert(#facialCalls == beforeRepeatedFace + 1, 'The facial animation must remain fixed on every preview frame')
Volia.Presentation.stop('unlocked-pose')
local unlockedPoseCalls, unlockedPoseClears = 0, 0
for index = beforePoseEvents + 1, #events do
	if events[index] == 'pose:WORLD_HUMAN_STAND_IMPATIENT' then
		unlockedPoseCalls = unlockedPoseCalls + 1
	end
	if events[index] == 'clear-pose' then
		unlockedPoseClears = unlockedPoseClears + 1
	end
end
assert(
	unlockedPoseCalls == 1 and unlockedPoseClears == 1,
	'Stopping a pose without ambient locks must still clear the preview task exactly once'
)

profile.ped.pose.lockAmbient = true
profile.ped.allowBlink = true
local beforeBlinkCalls = #ambientIdleCalls
local beforeAmbientBaseCalls = #ambientBaseCalls
local beforeFacialCalls = #facialCalls
assert(Volia.Presentation.start('blinking-pose', profile))
assert(Volia.Presentation.update('blinking-pose'))
assert(
	ambientIdleCalls[beforeBlinkCalls + 1].blockIdleClips == false
		and ambientIdleCalls[beforeBlinkCalls + 1].removeIdleClipIfPlaying == false
		and ambientBaseCalls[beforeAmbientBaseCalls + 1] == true,
	'Presentation profiles must enable ambient idles and base animations when blinking is allowed'
)
assert(#facialCalls == beforeFacialCalls, 'Allowing blinking must not override or freeze the face')
Volia.Presentation.stop('blinking-pose')

male = false
profile.ped.allowBlink = false
assert(Volia.Presentation.start('female-face', profile))
assert(Volia.Presentation.update('female-face'))
assert(facialCalls[#facialCalls].dictionary == 'facials@gen_female@base', 'Female previews must use the female facial animation dictionary')
local beforeFaceClears = #facialClears
Volia.Presentation.stop('female-face')
assert(
	#facialClears == beforeFaceClears + 1 and releasedDictionaries[#releasedDictionaries] == 'facials@gen_female@base',
	'Leaving the studio must clear the facial override and release its dictionary'
)

male = true
assert(Volia.Presentation.start('replaced-face', profile))
assert(Volia.Presentation.update('replaced-face'))
playerPed = 30
male = false
assert(Volia.Presentation.update('replaced-face'))
assert(
	releasedDictionaries[#releasedDictionaries] == 'facials@gen_male@base'
		and facialCalls[#facialCalls].ped == 30
		and facialCalls[#facialCalls].dictionary == 'facials@gen_female@base',
	'Replacing a deleted ped must release its facial dictionary and select the new model gender'
)
playerPed = 40
Volia.Presentation.stop('replaced-face')
assert(
	releasedDictionaries[#releasedDictionaries] == 'facials@gen_female@base',
	'Stopping after the target was deleted must still release the facial dictionary'
)

-- A failing camera destructor must not skip the remaining ped restoration.
playerPed = 10
frozen, playerInvincible = false, false
assert(Volia.Presentation.start('failing-cleanup', profile))
assert(Volia.Presentation.update('failing-cleanup'))
local destroy = DestroyCam
DestroyCam = function()
	error('injected camera cleanup failure')
end
assert(not Volia.Presentation.stop('failing-cleanup'))
assert(not frozen and not playerInvincible and not Volia.Presentation.isActive())
assert(#errors > 0, 'A failed native cleanup must be reported')
DestroyCam = destroy
print('PASS: reusable presentation camera, owner-scoped controls, ped pose lifecycle, water handling, and gameplay camera restoration')
