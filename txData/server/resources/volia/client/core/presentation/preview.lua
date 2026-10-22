Volia = Volia or {}
Volia.Presentation = Volia.Presentation or {}

local activeSession
local nextAnimationRequestId = 0

local function validEntity(entity)
	return entity ~= nil and entity ~= 0 and DoesEntityExist(entity)
end

local function releaseCamera(camera, cleanup)
	if camera == nil then
		return
	end
	cleanup(function()
		RenderScriptCams(false, false, 0, true, true)
	end)
	cleanup(function()
		DestroyCam(camera, false)
	end)
	cleanup(function()
		SetGameplayCamRelativeHeading(0.0)
	end)
	cleanup(function()
		SetGameplayCamRelativePitch(0.0, 1.0)
	end)
end

local function releaseFacialAnimation(session, ped)
	if session.facialAnimationDictionary ~= nil then
		if session.facialAnimationApplied and validEntity(ped) then
			SetEntityAnimSpeed(ped, session.facialAnimationDictionary, 'mood_normal_1', 1.0)
			ClearFacialIdleAnimOverride(ped)
		end
		RemoveAnimDict(session.facialAnimationDictionary)
		session.facialAnimationDictionary = nil
		session.facialAnimationApplied = false
		session.facialAnimationFailed = false
	end
end

local function restorePedBehavior(session, ped)
	releaseFacialAnimation(session, ped)
	if session.poseApplied then
		ClearPedTasksImmediately(ped)
		session.poseApplied = false
	end
	if session.poseLocked then
		SetPedCanPlayAmbientAnims(ped, true)
		SetPedCanPlayAmbientBaseAnims(ped, true)
		SetPedCanPlayGestureAnims(ped, true)
		SetPedCanPlayVisemeAnims(ped, true, false)
		SetPedCanPlayAmbientIdles(ped, false, false)
		SetPedCanHeadIk(ped, true)
		SetPedCanArmIk(ped, true)
		SetPedCanTorsoIk(ped, true)
		SetPedCanTorsoReactIk(ped, true)
		SetPedCanUseAutoConversationLookat(ped, true)
		SetPedMoveRateOverride(ped, 1.0)
		SetBlockingOfNonTemporaryEvents(ped, false)
		SetPedCanRagdoll(ped, true)
		session.poseLocked = false
	end
end

local function applyFacialAnimation(session, ped)
	if session.profile.ped == nil or session.profile.ped.allowBlink ~= false then
		return
	end
	local dictionary = session.facialAnimationDictionary
	if dictionary == nil then
		dictionary = IsPedMale(ped) and 'facials@gen_male@base' or 'facials@gen_female@base'
		session.facialAnimationDictionary = dictionary
		session.facialAnimationDeadline = GetGameTimer() + 5000
		RequestAnimDict(dictionary)
	end
	if session.facialAnimationFailed then
		return
	end
	if not HasAnimDictLoaded(dictionary) then
		if GetGameTimer() >= session.facialAnimationDeadline then
			session.facialAnimationFailed = true
			Volia.Logger.error(
				('Не вдалося завантажити анімацію обличчя прев’ю: %s.'):format(dictionary)
			)
		end
		return
	end

	-- Фіксуємо окремий кадр обличчя, бо блокування фонових анімацій не зупиняє моргання.
	SetFacialIdleAnimOverride(ped, 'mood_normal_1', dictionary)
	PlayFacialAnim(ped, 'mood_normal_1', dictionary)
	SetEntityAnimCurrentTime(ped, dictionary, 'mood_normal_1', 0.0)
	SetEntityAnimSpeed(ped, dictionary, 'mood_normal_1', 0.0)
	session.facialAnimationApplied = true
end

local function captureEntity(session, entity)
	if session.entity == entity then
		return
	end
	if validEntity(session.entity) then
		restorePedBehavior(session, session.entity)
		if session.wasFrozen ~= nil then
			FreezeEntityPosition(session.entity, session.wasFrozen)
		end
	else
		releaseFacialAnimation(session, session.entity)
	end
	session.entity = entity
	session.wasFrozen = nil
	if session.profile.ped and session.profile.ped.freeze == true then
		session.wasFrozen = IsEntityPositionFrozen(entity)
	end
	session.poseLocked = false
	session.poseApplied = false
	if session.profile.ped and session.profile.ped.invincible and entity == PlayerPedId() then
		SetPlayerInvincible(PlayerId(), true)
	end
end

local function requestAnimation(session, pose)
	if pose == nil or pose.kind ~= 'animation' or type(pose.dictionary) ~= 'string' then
		return
	end
	if session.animationDictionary == pose.dictionary and session.animationRequested then
		return
	end

	nextAnimationRequestId = nextAnimationRequestId + 1
	local requestId = nextAnimationRequestId
	session.animationRequestId = requestId
	session.animationDictionary = pose.dictionary
	session.animationRequested = true
	session.animationLoaded = false
	RequestAnimDict(pose.dictionary)

	CreateThread(function()
		local deadline = GetGameTimer() + (pose.loadTimeout or 5000)
		while not HasAnimDictLoaded(pose.dictionary) do
			if activeSession ~= session or session.animationRequestId ~= requestId or GetGameTimer() >= deadline then
				if activeSession == session and session.animationRequestId == requestId then
					Volia.Logger.error(('Не вдалося завантажити анімацію прев’ю: %s.'):format(pose.dictionary))
				end
				return
			end
			Wait(0)
		end

		if activeSession == session and session.animationRequestId == requestId then
			session.animationLoaded = true
		end
	end)
end

local function lockPedBehavior(session, ped)
	if session.poseLocked then
		return
	end
	local allowBlink = session.profile.ped and session.profile.ped.allowBlink == true
	SetPedCanPlayAmbientAnims(ped, false)
	SetPedCanPlayAmbientBaseAnims(ped, allowBlink)
	SetPedCanPlayGestureAnims(ped, false)
	SetPedCanPlayVisemeAnims(ped, false, false)
	SetPedCanRagdoll(ped, false)
	SetPedCanHeadIk(ped, false)
	SetPedCanArmIk(ped, false)
	SetPedCanTorsoIk(ped, false)
	SetPedCanTorsoReactIk(ped, false)
	SetPedCanUseAutoConversationLookat(ped, false)
	SetPedMoveRateOverride(ped, 0.0)
	SetBlockingOfNonTemporaryEvents(ped, true)
	session.poseLocked = true
end

local function applyPose(session, ped, pose)
	if pose == nil then
		return
	end
	if pose.skipInWater ~= false and IsEntityInWater(ped) then
		restorePedBehavior(session, ped)
		return
	end

	local allowBlink = session.profile.ped and session.profile.ped.allowBlink
	if type(allowBlink) == 'boolean' then
		-- Цей native блокує фонові кліпи лише на поточний кадр.
		SetPedCanPlayAmbientIdles(ped, not allowBlink, not allowBlink)
	end
	if pose.lockAmbient ~= false then
		lockPedBehavior(session, ped)
	end
	if pose.kind == 'scenario' then
		if not session.poseApplied then
			TaskStartScenarioInPlace(ped, pose.name, 0, pose.playEnterAnimation ~= false)
			session.poseApplied = true
		end
		return
	end
	if pose.kind ~= 'animation' or not session.animationLoaded then
		return
	end

	if not session.poseApplied or not IsEntityPlayingAnim(ped, pose.dictionary, pose.name, pose.taskFlag or 3) then
		TaskPlayAnim(
			ped,
			pose.dictionary,
			pose.name,
			pose.blendIn or 8.0,
			pose.blendOut or -8.0,
			pose.duration or -1,
			pose.flags or 9,
			pose.speed or 0.0,
			true,
			true,
			true
		)
		session.poseApplied = true
	end
	SetEntityAnimCurrentTime(ped, pose.dictionary, pose.name, pose.frame or 0.0)
	SetEntityAnimSpeed(ped, pose.dictionary, pose.name, pose.speed or 0.0)
end

local function focusPosition(entity, focus)
	if focus.boneId ~= nil then
		return GetPedBoneCoords(entity, focus.boneId, 0.0, 0.0, 0.0)
	end
	if focus.boneName ~= nil then
		local boneIndex = GetEntityBoneIndexByName(entity, focus.boneName)
		if boneIndex ~= -1 then
			return GetWorldPositionOfEntityBone(entity, boneIndex)
		end
	end
	local offset = focus.offset or { x = 0.0, y = 0.0, z = 0.0 }
	return GetOffsetFromEntityInWorldCoords(entity, offset.x or 0.0, offset.y or 0.0, offset.z or 0.0)
end

local function updateCamera(session, entity)
	local cameraProfile = session.profile.camera
	if session.camera == nil or not DoesCamExist(session.camera) then
		session.camera = CreateCam('DEFAULT_SCRIPTED_CAMERA', true)
		if session.camera == nil or session.camera == 0 then
			session.camera = nil
			Volia.Logger.error(('Не вдалося створити камеру прев’ю «%s».'):format(session.owner))
			return false
		end
		SetCamActive(session.camera, true)
		RenderScriptCams(true, true, cameraProfile.transitionMilliseconds or 450, true, true)
	end
	SetCamFov(session.camera, session.fov)

	local focus = cameraProfile.focusPoints[session.focus]
	if focus == nil then
		return false
	end
	local entityPosition = GetEntityCoords(entity)
	local target = focusPosition(entity, focus)
	local targetRightOffset = session.distance * (cameraProfile.targetRightOffset or 0.0) + session.horizontalOffset
	local targetOffset =
		GetOffsetFromEntityInWorldCoords(entity, math.cos(session.angle) * targetRightOffset, -math.sin(session.angle) * targetRightOffset, 0.0)
	local targetRelative = vector3(
		target.x - entityPosition.x + targetOffset.x - entityPosition.x,
		target.y - entityPosition.y + targetOffset.y - entityPosition.y,
		target.z - entityPosition.z + targetOffset.z - entityPosition.z + session.height
	)

	local idleMotion = cameraProfile.idleMotion
	local idleRight = 0.0
	local idleHeight = 0.0
	if idleMotion ~= nil then
		local time = GetGameTimer() / 1000
		idleRight = math.sin(time * (idleMotion.rightSpeed or 0.0)) * (idleMotion.rightAmplitude or 0.0)
		idleHeight = math.sin(time * (idleMotion.heightSpeed or 0.0)) * (idleMotion.heightAmplitude or 0.0)
	end
	local horizontalDistance = math.cos(session.elevation) * session.distance
	local position = GetOffsetFromEntityInWorldCoords(
		entity,
		idleRight + math.sin(session.angle) * horizontalDistance,
		math.cos(session.angle) * horizontalDistance,
		targetRelative.z + math.sin(session.elevation) * session.distance + idleHeight
	)
	SetCamCoord(session.camera, position.x, position.y, position.z)
	PointCamAtCoord(
		session.camera,
		targetRelative.x + entityPosition.x,
		targetRelative.y + entityPosition.y,
		targetRelative.z + entityPosition.z
	)
	return true
end

function Volia.Presentation.isActive(owner)
	return activeSession ~= nil and (owner == nil or activeSession.owner == owner)
end

function Volia.Presentation.start(owner, profile)
	if type(owner) ~= 'string' or type(profile) ~= 'table' or type(profile.camera) ~= 'table' then
		return false
	end
	if activeSession ~= nil and activeSession.owner == owner then
		return true
	end
	if activeSession ~= nil then
		Volia.Presentation.stop()
	end

	local cameraProfile = profile.camera
	local focus = cameraProfile.initialFocus
	local focusDefinition = type(cameraProfile.focusPoints) == 'table' and cameraProfile.focusPoints[focus] or nil
	if type(cameraProfile.focusPoints) ~= 'table' or focusDefinition == nil then
		return false
	end
	local wasInvincible
	if profile.ped and profile.ped.invincible then
		wasInvincible = GetPlayerInvincible(PlayerId())
	end
	local session = {
		owner = owner,
		profile = profile,
		entity = nil,
		camera = nil,
		focus = focus,
		distance = focusDefinition.distance or cameraProfile.distance or 1.25,
		angle = cameraProfile.initialAngle or 0.0,
		elevation = focusDefinition.elevation or cameraProfile.initialElevation or 0.0,
		animationRequestId = nil,
		animationDictionary = nil,
		animationRequested = false,
		animationLoaded = false,
		poseLocked = false,
		poseApplied = false,
		wasInvincible = wasInvincible,
		fov = cameraProfile.fov or 35.0,
		horizontalOffset = 0.0,
		height = 0.0,
	}
	activeSession = session
	requestAnimation(session, profile.ped and profile.ped.pose)
	return true
end

function Volia.Presentation.update(owner)
	local session = activeSession
	if session == nil or session.owner ~= owner then
		return false
	end
	local entity
	if type(session.profile.getTarget) == 'function' then
		entity = session.profile.getTarget()
	else
		entity = PlayerPedId()
	end
	if not validEntity(entity) then
		return false
	end
	captureEntity(session, entity)

	local pedProfile = session.profile.ped or {}
	local inWater = IsEntityInWater(entity)
	if pedProfile.invincible and entity == PlayerPedId() then
		SetPlayerInvincible(PlayerId(), true)
	end
	if pedProfile.freeze == true then
		if inWater and pedProfile.releaseInWater ~= false then
			restorePedBehavior(session, entity)
			FreezeEntityPosition(entity, false)
		else
			if pedProfile.pose ~= nil then
				applyPose(session, entity, pedProfile.pose)
			end
			FreezeEntityPosition(entity, true)
			if pedProfile.stopVelocity ~= false then
				SetEntityVelocity(entity, 0.0, 0.0, 0.0)
			end
		end
	elseif pedProfile.pose ~= nil then
		applyPose(session, entity, pedProfile.pose)
	end
	if not inWater then
		applyFacialAnimation(session, entity)
	end

	return updateCamera(session, entity)
end

function Volia.Presentation.focus(owner, focus)
	local session = activeSession
	if session == nil or session.owner ~= owner then
		return false
	end
	local focusDefinition = session.profile.camera.focusPoints[focus]
	if focusDefinition == nil then
		return false
	end
	session.focus = focus
	session.distance = focusDefinition.distance or session.profile.camera.distance or session.distance
	if focusDefinition.elevation ~= nil then
		session.elevation = focusDefinition.elevation
	end
	return true
end

function Volia.Presentation.orbit(owner, deltaX, deltaY)
	local session = activeSession
	if session == nil or session.owner ~= owner or type(deltaX) ~= 'number' or type(deltaY) ~= 'number' then
		return false
	end
	local cameraProfile = session.profile.camera
	local limits = cameraProfile.limits or {}
	deltaX = math.max(-200, math.min(200, deltaX))
	deltaY = math.max(-200, math.min(200, deltaY))
	session.angle = session.angle + deltaX * (cameraProfile.horizontalSensitivity or 0.006)
	session.elevation = math.max(
		limits.minimumElevation or -0.3,
		math.min(limits.maximumElevation or 0.5, session.elevation - deltaY * (cameraProfile.verticalSensitivity or 0.004))
	)
	return true
end

function Volia.Presentation.zoom(owner, delta)
	local session = activeSession
	if session == nil or session.owner ~= owner or type(delta) ~= 'number' or math.abs(delta) > 1 then
		return false
	end
	local limits = session.profile.camera.limits or {}
	session.distance = math.max(
		limits.minimumDistance or 0.75,
		math.min(limits.maximumDistance or 4.5, session.distance + delta * (session.profile.camera.zoomStep or 0.35))
	)
	return true
end

function Volia.Presentation.reset(owner)
	local session = activeSession
	if session == nil or session.owner ~= owner then
		return false
	end
	local cameraProfile = session.profile.camera
	session.focus = cameraProfile.initialFocus
	local focus = cameraProfile.focusPoints[session.focus]
	session.distance = focus.distance or cameraProfile.distance or 1.25
	session.angle = cameraProfile.initialAngle or 0.0
	session.elevation = focus.elevation or cameraProfile.initialElevation or 0.0
	session.fov = cameraProfile.fov or 35.0
	session.horizontalOffset = 0.0
	session.height = 0.0
	return true
end

function Volia.Presentation.cameraState(owner)
	local session = activeSession
	if session == nil or session.owner ~= owner then
		return nil
	end
	return {
		focus = session.focus,
		distance = session.distance,
		horizontalOffset = session.horizontalOffset,
		angle = (math.deg(session.angle) + 180) % 360 - 180,
		elevation = math.deg(session.elevation),
		fov = session.fov,
		height = session.height,
	}
end

function Volia.Presentation.configureCamera(owner, values)
	local session = activeSession
	if session == nil or session.owner ~= owner or type(values) ~= 'table' then
		return false
	end
	local limits = session.profile.camera.limits or {}
	local fields = {
		distance = { limits.minimumDistance or 0.75, limits.maximumDistance or 4.5 },
		horizontalOffset = { -3, 3 },
		angle = { -180, 180 },
		elevation = { math.deg(limits.minimumElevation or -0.3), math.deg(limits.maximumElevation or 0.5) },
		fov = { 10, 90 },
		height = { -3, 3 },
	}
	for field, value in pairs(values) do
		if field == 'focus' then
			if type(value) ~= 'string' or session.profile.camera.focusPoints[value] == nil then
				return false
			end
		else
			local range = fields[field]
			if range == nil or type(value) ~= 'number' or value ~= value or value < range[1] or value > range[2] then
				return false
			end
		end
	end
	for field, value in pairs(values) do
		if field == 'angle' or field == 'elevation' then
			value = math.rad(value)
		end
		if field == 'focus' then
			session.focus = value
		elseif field == 'angle' then
			session.angle = value
		elseif field == 'distance' then
			session.distance = value
		elseif field == 'elevation' then
			session.elevation = value
		elseif field == 'fov' then
			session.fov = value
		elseif field == 'horizontalOffset' then
			session.horizontalOffset = value
		elseif field == 'height' then
			session.height = value
		end
	end
	return true
end

function Volia.Presentation.stop(owner)
	local session = activeSession
	if session == nil or (owner ~= nil and session.owner ~= owner) then
		return false
	end
	activeSession = nil
	nextAnimationRequestId = nextAnimationRequestId + 1
	local released = true
	local function cleanup(action)
		local ok, failure = xpcall(action, debug.traceback)
		if not ok then
			released = false
			Volia.Logger.error(('Помилка очищення прев’ю %s: %s'):format(session.owner, tostring(failure)))
		end
	end
	if session.animationDictionary then
		cleanup(function()
			RemoveAnimDict(session.animationDictionary)
		end)
	end
	if session.camera then
		releaseCamera(session.camera, cleanup)
	end
	cleanup(function()
		releaseFacialAnimation(session, session.entity)
	end)
	if validEntity(session.entity) then
		cleanup(function()
			restorePedBehavior(session, session.entity)
		end)
		local pedProfile = session.profile.ped or {}
		if session.wasFrozen ~= nil then
			cleanup(function()
				local restore = pedProfile.restoreFrozen ~= false
					and session.wasFrozen
					and (pedProfile.keepFrozenInWater == true or not IsEntityInWater(session.entity))
				FreezeEntityPosition(session.entity, restore)
			end)
		end
	end
	if session.wasInvincible ~= nil then
		cleanup(function()
			SetPlayerInvincible(PlayerId(), session.wasInvincible)
		end)
	end
	return released
end

Volia.UI.callback('preview-camera-focus', function(data, callback)
	local result = type(data) == 'table' and Volia.Presentation.focus(data.owner or '', data.focus) or false
	callback({ ok = result, camera = type(data) == 'table' and Volia.Presentation.cameraState(data.owner) or nil })
end)

Volia.UI.callback('preview-camera-orbit', function(data, callback)
	local result = type(data) == 'table' and Volia.Presentation.orbit(data.owner or '', data.deltaX, data.deltaY) or false
	callback({ ok = result, camera = type(data) == 'table' and Volia.Presentation.cameraState(data.owner) or nil })
end)

Volia.UI.callback('preview-camera-zoom', function(data, callback)
	local result = type(data) == 'table' and Volia.Presentation.zoom(data.owner or '', data.delta) or false
	callback({ ok = result, camera = type(data) == 'table' and Volia.Presentation.cameraState(data.owner) or nil })
end)

Volia.UI.callback('preview-camera-reset', function(data, callback)
	local result = type(data) == 'table' and Volia.Presentation.reset(data.owner or '') or false
	callback({ ok = result, camera = type(data) == 'table' and Volia.Presentation.cameraState(data.owner) or nil })
end)
