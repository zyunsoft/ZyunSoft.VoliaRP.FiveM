Volia = Volia or {}
Volia.Player = Volia.Player or {}

local State = Volia.Player.State
local Appearance = Volia.Player.Appearance
local Clothing = Volia.Player.Clothing
local CharacterModels = Volia.Player.CharacterModels

local overlayGroups = {
	'beard',
	'eyebrows',
	'makeup',
	'blush',
	'lipstick',
	'skinAgeing',
	'skinBlemish',
	'skinBodyBlemish',
	'skinAddBodyBlemishes',
	'skinComplexion',
	'skinSunDamage',
	'skinMole',
	'chestHair',
}

local appearanceOverlayPrefixes = {
	beard = { 'appearanceBeard' },
	eyebrows = { 'appearanceEyebrows' },
	makeup = { 'appearanceMakeup' },
	blush = { 'appearanceBlush' },
	lipstick = { 'appearanceLipstick' },
	skinAgeing = { 'appearanceSkinAgeing' },
	skinBlemish = { 'appearanceSkinBlemish' },
	skinComplexion = { 'appearanceSkinComplexion' },
	skinSunDamage = { 'appearanceSkinSunDamage' },
	skinMole = { 'appearanceSkinMole' },
	skinBodyBlemish = { 'appearanceSkinBodyBlemish' },
	skinAddBodyBlemishes = { 'appearanceSkinAddBodyBlemishes' },
	chestHair = { 'appearanceChestHair' },
}

local clothingSlots = {
	'mask',
	'upperBody',
	'trousers',
	'backpack',
	'footwear',
	'neckAccessory',
	'undershirt',
	'bodyArmor',
	'decal',
	'top',
	'hat',
	'glasses',
	'earrings',
	'watch',
	'bracelet',
}

local stateKeys = {
	model = 'player:character:model',
	visualCore = 'player:character:visualCore',
	uiScreen = 'player:ui:screen',
	spawnPosition = 'player:character:spawnPosition',
	face = 'player:character:appearance:face',
	hair = 'player:character:appearance:hair',
	tattoos = 'player:character:appearance:tattoos',
}

local generations = {}
local faceApplyRevisions = {}
local appearanceStatus = {}
local pendingReapply = {}
local Spawn = Volia.Player.Spawn
local CharacterSession = Volia.Player.CharacterSession
local observedState = {}
local nilState = {}
local appearancePreviewDrafts = {}
local appearancePreviewFieldRequests = {}
local appearancePreviewRequestId = 0
local ownerVisualRevision
local ownerVisualAuthority = false
local ownerVisualSnapshot
local pendingFullVisualRefresh
local ownerNeedsNewPed = false
local externalPreviews = {}
local ownerNativeDirty = false
local applyCharacter
local applyOwnerSnapshotChanges
local stopped = false
-- Only full remote reconstructions are queued. The owner and small field changes stay responsive.
local remoteJobs, remoteOrder = {}, {}
local remoteHead, remoteRunning, remoteScheduled = 1, 0, false
local wakeRemoteQueue
wakeRemoteQueue = function()
	if stopped or remoteScheduled or remoteRunning >= 2 or remoteHead > #remoteOrder then return end
	remoteScheduled = true
	CreateThread(function()
		Wait(0)
		remoteScheduled = false
		if stopped then return end
		local started, frameStarted = 0, GetGameTimer()
		while remoteRunning < 2 and remoteHead <= #remoteOrder and started < 2
			and Volia.Clock.elapsed(frameStarted) < 2 do
			local key = remoteOrder[remoteHead]
			remoteOrder[remoteHead] = false
			remoteHead = remoteHead + 1
			local job = remoteJobs[key]
			remoteJobs[key] = nil
			if job and generations[key] == job.generation then
				remoteRunning = remoteRunning + 1
				CreateThread(function()
					local ok, failure = xpcall(job.callback, debug.traceback)
					remoteRunning = remoteRunning - 1
					if not ok then Volia.Logger.error('Remote appearance failed: '..tostring(failure)) end
					wakeRemoteQueue()
				end)
			end
			started = started + 1
		end
		if remoteHead > #remoteOrder then remoteOrder, remoteHead = {}, 1 end
		wakeRemoteQueue()
	end)
end
local function scheduleApplication(playerKey, generation, isLocalPlayer, callback)
	if isLocalPlayer then CreateThread(callback); return end
	if remoteJobs[playerKey] == nil then remoteOrder[#remoteOrder + 1] = playerKey end
	remoteJobs[playerKey] = {generation=generation, callback=callback}
	wakeRemoteQueue()
end

local function valuesEqual(first, second)
	if first == second then return true end
	if type(first) ~= 'table' or type(second) ~= 'table' then return false end
	for key, value in pairs(first) do if not valuesEqual(value, second[key]) then return false end end
	for key in pairs(second) do if first[key] == nil then return false end end
	return true
end
local function observedValue(value)
	if value == nil then return nilState end
	if type(value) ~= 'table' then return value end
	local copy = {}
	for field, item in pairs(value) do copy[field] = observedValue(item) end
	return copy
end

local function getPed(playerServerId)
	local playerIndex = GetPlayerFromServerId(playerServerId)
	if playerIndex == -1 then
		return nil
	end
	local ped = GetPlayerPed(playerIndex)
	return ped ~= 0 and ped or nil
end

local function getGender(model)
	return CharacterModels.genderByModel[model]
end

local function mergeAppearance(base, overrides)
	if type(overrides) ~= 'table' then
		return base
	end
	local result = {}
	for field, value in pairs(type(base) == 'table' and base or {}) do
		result[field] = value
	end
	for field, value in pairs(overrides) do
		result[field] = value
	end
	return result
end

local function getAppearanceState(playerServerId, key)
	if playerServerId == GetPlayerServerId(PlayerId()) then
		local base
		if ownerVisualSnapshot ~= nil then base = ownerVisualSnapshot.values[key]
		else base = State.getPlayer(playerServerId, key) end
		return mergeAppearance(base, appearancePreviewDrafts[key])
	end
	local cached = observedState[tostring(playerServerId)]
	if cached and cached[key] ~= nil then
		if cached[key] == nilState then return nil end
		return cached[key]
	end
	local value = State.getPlayer(playerServerId, key)
	cached = cached or {}
	observedState[tostring(playerServerId)] = cached
	cached[key] = observedValue(value)
	return value
end

local function getExpectedModel(modelName)
	if CharacterModels.genderByModel[modelName] == nil then
		return nil
	end
	return GetHashKey(modelName)
end

local function isPedCurrent(playerServerId, ped, modelName, generation)
	return not stopped and generations[tostring(playerServerId)] == generation and getPed(playerServerId) == ped
		and DoesEntityExist(ped) and GetEntityModel(ped) == getExpectedModel(modelName)
end

local function loadLocalModel(modelName, generation, visualCore)
	local model = getExpectedModel(modelName)
	if model == nil or not IsModelInCdimage(model) or not IsModelValid(model) then
		Volia.Logger.error(('Непідтримувана модель персонажа %s.'):format(tostring(modelName)))
		return false
	end
	RequestModel(model)

	local startedAt = GetGameTimer()
	while not HasModelLoaded(model) and generations[tostring(GetPlayerServerId(PlayerId()))] == generation and Volia.Clock.elapsed(startedAt) < 10000 do
		Wait(0)
	end
	if generations[tostring(GetPlayerServerId(PlayerId()))] ~= generation or not HasModelLoaded(model) then
		SetModelAsNoLongerNeeded(model)
		if generations[tostring(GetPlayerServerId(PlayerId()))] == generation then
			Volia.Logger.error(
				('Не вдалося завантажити модель персонажа %s протягом 10 секунд.'):format(
					modelName
				)
			)
		end
		return false
	end

	local modelChanged = GetEntityModel(PlayerPedId()) ~= model
	local replacePed = modelChanged or ownerNeedsNewPed
	if replacePed then
		-- A different character gets a fresh native ped even when gender/model match.
		-- This also releases unowned GTA tasks, weapons and per-ped flags.
		SetPlayerModel(PlayerId(), model)
		ownerNeedsNewPed = false
	end
	Appearance.captureDefaultHair(modelName, PlayerPedId(), replacePed)
	SetModelAsNoLongerNeeded(model)
	Volia.Logger.debug(('Застосовано модель персонажа %s.'):format(modelName))
	return true
end

local function waitForRemoteModel(playerServerId, modelName, generation)
	local expectedModel = getExpectedModel(modelName)
	if expectedModel == nil then
		return nil
	end

	local startedAt = GetGameTimer()
	local ped = getPed(playerServerId)
	while
		(ped == nil or GetEntityModel(ped) ~= expectedModel)
		and generations[tostring(playerServerId)] == generation
		and Volia.Clock.elapsed(startedAt) < 10000
	do
		Wait(50)
		ped = getPed(playerServerId)
	end

	if generations[tostring(playerServerId)] ~= generation or ped == nil or GetEntityModel(ped) ~= expectedModel then
		return nil
	end
	return ped
end

local function applyAll(playerServerId, ped, modelName, visualCore, snapshot, isCurrent)
	local function read(key)
		if snapshot ~= nil then
			return snapshot[key]
		end
		return getAppearanceState(playerServerId, key)
	end
	local gender = getGender(modelName)
	local face = type(visualCore) == 'table' and Appearance.faceFromValues(visualCore.face)
		or getAppearanceState(playerServerId, stateKeys.face)
	local hair = read(stateKeys.hair)
	if type(face) ~= 'table' or type(hair) ~= 'table' then
		Volia.Logger.error(
			('Немає state обличчя або зачіски персонажа гравця %s.'):format(tostring(playerServerId))
		)
		return false
	end

	local succeeded = true
	local function apply(label, callback)
		if isCurrent ~= nil and not isCurrent() then return end
		local ok, result = xpcall(callback, debug.traceback)
		if isCurrent ~= nil and not isCurrent() then
			return
		end
		if ok and result == true then
			return
		end
		succeeded = false
		Volia.Logger.error(
			('Не застосовано параметр зовнішності %s гравця %s: %s.'):format(
				label,
				tostring(playerServerId),
				ok and 'обробник відхилив значення' or tostring(result)
			)
		)
	end
	apply('обличчя', function()
		return Appearance.applyFace(face, ped, nil, isCurrent)
	end)
	if isCurrent ~= nil and not isCurrent() then
		return false
	end
	apply('волосся', function()
		return Appearance.applyHair(hair, modelName, ped)
	end)
	for _, group in ipairs(overlayGroups) do
		apply(group, function()
			return Appearance.applyOverlay(group, read(('player:character:appearance:%s'):format(group)), gender, ped)
		end)
	end

	apply('татуювання', function()
		return Appearance.applyTattoos(read(stateKeys.tattoos), ped)
	end)

	for _, slot in ipairs(clothingSlots) do
		apply(('одяг:%s'):format(slot), function()
			return Clothing.applySlot(slot, read(('player:character:clothing:%s'):format(slot)), modelName, ped)
		end)
	end
	return succeeded
end

local function failAppearance(playerServerId, reason)
	local playerKey = tostring(playerServerId)
	appearanceStatus[playerKey] = 'failed'
	pendingReapply[playerKey] = nil
	Volia.Logger.error(
		('Застосування зовнішності гравця %s завершилося помилкою: %s'):format(
			playerKey,
			reason
		)
	)
	if playerServerId == GetPlayerServerId(PlayerId()) then
		Spawn.appearanceFailed()
	end
end

applyCharacter = function(playerServerId, visualCore, snapshot, preserveSpawnState)
	if stopped then return end
	if snapshot == nil and playerServerId == GetPlayerServerId(PlayerId()) and ownerVisualSnapshot ~= nil then
		visualCore = ownerVisualSnapshot.core
		snapshot = ownerVisualSnapshot.values
	end
	local playerKey = tostring(playerServerId)
	local function read(key)
		if snapshot ~= nil then
			return snapshot[key]
		end
		return getAppearanceState(playerServerId, key)
	end
	visualCore = type(visualCore) == 'table' and visualCore or getAppearanceState(playerServerId, stateKeys.visualCore)
	local modelName = type(visualCore) == 'table' and visualCore.model or State.getPlayer(playerServerId, stateKeys.model)
	local gender = getGender(modelName)
	if gender == nil then
		return
	end
	local isLocalPlayer = playerServerId == GetPlayerServerId(PlayerId())
	if isLocalPlayer then
		if CharacterSession.begin(visualCore.characterId) then preserveSpawnState = false end
	end

	local generation = (generations[playerKey] or 0) + 1
	generations[playerKey] = generation
	appearanceStatus[playerKey] = 'loading'
	local preservedRuntimeState
	if isLocalPlayer and preserveSpawnState == true then
		local ped = PlayerPedId()
		if ped ~= 0 and DoesEntityExist(ped) then
			preservedRuntimeState = {
				visible = IsEntityVisible(ped),
				invincible = GetPlayerInvincible(PlayerId()),
				frozen = IsEntityPositionFrozen(ped),
			}
		end
	end
	if isLocalPlayer then
		Spawn.appearanceLoading()
	end
	if isLocalPlayer and preserveSpawnState ~= true then
		CharacterSession.loading()
	end

	scheduleApplication(playerKey, generation, isLocalPlayer, function()
		if stopped or generations[playerKey] ~= generation then return end
		local ok, failure = xpcall(function()
			local startedAt = GetGameTimer()
			while
				generations[playerKey] == generation
				and (type(read(stateKeys.face)) ~= 'table' or type(read(stateKeys.hair)) ~= 'table' or (isLocalPlayer and not NetworkIsPlayerActive(
					PlayerId()
				)))
				and Volia.Clock.elapsed(startedAt) < 10000
			do
				Wait(50)
			end
			if generations[playerKey] ~= generation then
				return
			end
			if
				type(read(stateKeys.face)) ~= 'table'
				or type(read(stateKeys.hair)) ~= 'table'
				or (isLocalPlayer and not NetworkIsPlayerActive(PlayerId()))
			then
				failAppearance(
					playerServerId,
					'Не отримано готового гравця та повних даних зовнішності за 10 секунд.'
				)
				return
			end
			local ped
			if isLocalPlayer then
				if not loadLocalModel(modelName, generation, visualCore) then
					if generations[playerKey] ~= generation then
						return
					end
					failAppearance(playerServerId, 'Не вдалося завантажити модель персонажа.')
					return
				end
				ped = PlayerPedId()
			else
				ped = waitForRemoteModel(playerServerId, modelName, generation)
			end

			if generations[playerKey] ~= generation then
				return
			end
			if ped == nil then
				failAppearance(playerServerId, 'Не знайдено ped очікуваної моделі.')
				return
			end
			local function isCurrent()
				return isPedCurrent(playerServerId, ped, modelName, generation)
			end
			if not isCurrent() then return end
			Appearance.captureDefaultHair(modelName, ped)
			repeat
				pendingReapply[playerKey] = nil
				local applied = applyAll(playerServerId, ped, modelName, visualCore, snapshot, isCurrent)
				if not isCurrent() then
					return
				end
				if not applied then
					failAppearance(
						playerServerId,
						'Один або декілька параметрів зовнішності не застосовано.'
					)
					return
				end
				if not pendingReapply[playerKey] then
					break
				end
			until false
			if isLocalPlayer and Spawn.hasSpawned() and PlayerPedId() == ped and DoesEntityExist(ped) then
				Appearance.clearVisibleDamage(ped)
			end
			appearanceStatus[playerKey] = 'ready'
			if isLocalPlayer then
				if next(externalPreviews) == nil then ownerNativeDirty = false end
				Spawn.appearanceReady(preserveSpawnState ~= true)
			end
		end, debug.traceback)
		if isLocalPlayer and preserveSpawnState == true and generations[playerKey] == generation and preservedRuntimeState ~= nil then
			local ped = PlayerPedId()
			if ped ~= 0 and DoesEntityExist(ped) then
				SetEntityVisible(ped, preservedRuntimeState.visible, false)
				FreezeEntityPosition(ped, preservedRuntimeState.frozen)
			end
			Volia.Player.Protection.restore(preservedRuntimeState.invincible)
		end
		if not ok and generations[playerKey] == generation then
			failAppearance(playerServerId, tostring(failure))
		end
	end)
end

AddEventHandler('volia:player:character:reset', function(_, nextId)
	ownerNeedsNewPed = nextId ~= nil
	externalPreviews = {}
	ownerNativeDirty = false
	pendingFullVisualRefresh = nil
	ownerVisualRevision = nil
	ownerVisualSnapshot = nil
	appearancePreviewDrafts = {}
	appearancePreviewFieldRequests = {}
	Clothing.setPreview(nil)
	local key = tostring(GetPlayerServerId(PlayerId()))
	generations[key] = (generations[key] or 0) + 1
	appearanceStatus[key] = nil
	pendingReapply[key] = nil
	faceApplyRevisions[key] = nil
	observedState[key] = nil
end)

RegisterNetEvent('volia:player:character:visuals', function(core, snapshot)
	if stopped or (source ~= 65535 and source ~= '65535') then return end
	if core == nil and snapshot == nil then
		ownerVisualAuthority = true
		CharacterSession.clear()
		return
	end
	if type(core) ~= 'table' or type(snapshot) ~= 'table' or type(core.revision) ~= 'number'
		or type(core.characterId) ~= 'string' or core.characterId == '' or getExpectedModel(core.model) == nil then
		Volia.Logger.error('Отримано некоректну ревізію зовнішності персонажа.')
		return
	end
	ownerVisualAuthority = true
	if ownerVisualRevision ~= nil and core.revision <= ownerVisualRevision then
		return
	end
	CharacterSession.begin(core.characterId)
	local previousSnapshot = ownerVisualSnapshot
	ownerVisualRevision = core.revision
	ownerVisualSnapshot = { core = core, values = snapshot }
	Volia.Logger.debug(
		('Отримано повну зовнішність: ревізія=%s, модель=%s.'):format(tostring(core.revision), core.model)
	)
	local playerServerId = GetPlayerServerId(PlayerId())
	local preserveSpawnState = Spawn.hasSpawned()
		and previousSnapshot ~= nil
		and (core.change == 'full' or appearanceStatus[tostring(playerServerId)] == 'loading')
	local isGameScreenActive = Volia.UI.isScreenActive('game')
	local isPreviewScreen = Volia.UI.isScreenActive('character-selection') or Volia.UI.isScreenActive('character-creation')
	if Spawn.hasSpawned() and not isGameScreenActive and not isPreviewScreen and (pendingFullVisualRefresh ~= nil or preserveSpawnState) then
		pendingFullVisualRefresh = {core=core, values=snapshot,
			previous=pendingFullVisualRefresh and pendingFullVisualRefresh.previous or previousSnapshot}
		return
	end
	if
		previousSnapshot ~= nil
		and previousSnapshot.core.model == core.model
		and appearanceStatus[tostring(GetPlayerServerId(PlayerId()))] == 'ready'
		and not ownerNativeDirty
		and applyOwnerSnapshotChanges ~= nil
	then
		applyOwnerSnapshotChanges(previousSnapshot, ownerVisualSnapshot)
	else
		appearancePreviewDrafts = {}
		appearancePreviewFieldRequests = {}
		applyCharacter(playerServerId, core, snapshot, preserveSpawnState)
	end
end)

AddEventHandler('volia:ui:screen:applied', function(screen)
	local snapshot = pendingFullVisualRefresh
	if snapshot == nil and ownerNativeDirty and next(externalPreviews) == nil then snapshot = ownerVisualSnapshot end
	if snapshot == nil or type(screen) ~= 'table' or screen.id ~= 'game' or not Spawn.hasSpawned() then
		return
	end
	pendingFullVisualRefresh = nil
	local playerServerId=GetPlayerServerId(PlayerId())
	if not ownerNativeDirty and snapshot.previous and snapshot.previous.core.model==snapshot.core.model
		and appearanceStatus[tostring(playerServerId)]=='ready' then
		applyOwnerSnapshotChanges(snapshot.previous,snapshot)
	else
		applyCharacter(playerServerId, snapshot.core, snapshot.values, true)
	end
end)

local function applyChangedState(playerServerId, kind, group, changedField, appearanceOverride)
	local playerKey = tostring(playerServerId)
	local ownerSnapshot = playerServerId == GetPlayerServerId(PlayerId()) and ownerVisualSnapshot or nil
	if ownerSnapshot ~= nil and appearanceOverride == nil then
		return
	end
	if appearanceStatus[playerKey] == 'loading' then
		pendingReapply[playerKey] = true
		return
	end
	local visualCore = ownerSnapshot ~= nil and ownerSnapshot.core or getAppearanceState(playerServerId, stateKeys.visualCore)
	local modelName = type(visualCore) == 'table' and visualCore.model or State.getPlayer(playerServerId, stateKeys.model)
	local gender = getGender(modelName)
	local ped = getPed(playerServerId)
	if gender == nil or ped == nil then
		return
	end
	if GetEntityModel(ped) ~= getExpectedModel(modelName) then
		return
	end

	local generation = generations[playerKey]
	if kind == 'face' then
		if appearanceOverride == nil and getAppearanceState(playerServerId, stateKeys.visualCore) ~= nil then
			return
		end
		faceApplyRevisions[playerKey] = (faceApplyRevisions[playerKey] or 0) + 1
		local faceApplyRevision = faceApplyRevisions[playerKey]
		local function isCurrent()
			return isPedCurrent(playerServerId, ped, modelName, generation) and faceApplyRevisions[playerKey] == faceApplyRevision
		end
		local applied = Appearance.applyFace(appearanceOverride or getAppearanceState(playerServerId, stateKeys.face), ped, changedField, isCurrent)
		if applied and isCurrent() then
			-- Head blending can replace overlay colours after other state callbacks.
			-- Finish this face revision with the latest layers, without periodic repairs.
			for _, overlay in ipairs(overlayGroups) do
				Appearance.applyOverlay(overlay, getAppearanceState(playerServerId, ('player:character:appearance:%s'):format(overlay)), gender, ped)
			end
		end
	elseif kind == 'hair' then
		Appearance.applyHair(appearanceOverride or getAppearanceState(playerServerId, stateKeys.hair), modelName, ped, changedField)
	elseif kind == 'overlay' then
		Appearance.applyOverlay(
			group,
			appearanceOverride or getAppearanceState(playerServerId, ('player:character:appearance:%s'):format(group)),
			gender,
			ped
		)
	elseif kind == 'tattoos' then
		Appearance.applyTattoos(getAppearanceState(playerServerId, stateKeys.tattoos), ped)
	elseif kind == 'clothing' then
		local clothingCode = appearanceOverride or getAppearanceState(playerServerId, ('player:character:clothing:%s'):format(group))
		Clothing.applySlot(group, clothingCode, modelName, ped)
	end
end

applyOwnerSnapshotChanges = function(previous, current)
	local playerServerId = GetPlayerServerId(PlayerId())
	local ped = getPed(playerServerId)
	local modelName = current.core.model
	if ped == nil or GetEntityModel(ped) ~= getExpectedModel(modelName) then
		appearancePreviewDrafts = {}
		appearancePreviewFieldRequests = {}
		applyCharacter(playerServerId, current.core, current.values, Spawn.hasSpawned())
		return
	end

	local oldValues, newValues = {}, {}
	for key, value in pairs(previous.values) do
		oldValues[key] = value
	end
	for key, value in pairs(current.values) do
		newValues[key] = value
	end
	oldValues[stateKeys.face] = Appearance.faceFromValues(previous.core.face)
	newValues[stateKeys.face] = Appearance.faceFromValues(current.core.face)
	for key, draft in pairs(appearancePreviewDrafts) do
		oldValues[key] = mergeAppearance(oldValues[key], draft)
		local confirmed = newValues[key]
		local remaining = {}
		for field, value in pairs(draft) do
			local requestId = appearancePreviewFieldRequests[field]
			local acknowledged = type(current.core.appearanceRequestId) == 'number'
				and requestId ~= nil
				and current.core.appearanceRequestId >= requestId
			if not acknowledged or type(confirmed) ~= 'table' or confirmed[field] ~= value then
				remaining[field] = value
			else
				appearancePreviewFieldRequests[field] = nil
			end
		end
		appearancePreviewDrafts[key] = next(remaining) ~= nil and remaining or nil
		newValues[key] = mergeAppearance(confirmed, appearancePreviewDrafts[key])
	end
	local function changed(key)
		return not valuesEqual(oldValues[key], newValues[key])
	end
	local face = newValues[stateKeys.face]
	local oldFace, newFace = oldValues[stateKeys.face] or {}, face or {}
	local changedFaceField
	local changedFaceCount = 0
	for field, value in pairs(newFace) do
		if oldFace[field] ~= value then
			changedFaceCount = changedFaceCount + 1
			changedFaceField = changedFaceCount == 1 and field or nil
		end
	end
	for field, value in pairs(oldFace) do
		if newFace[field] == nil and value ~= nil then
			changedFaceCount = changedFaceCount + 1
			changedFaceField = changedFaceCount == 1 and field or nil
		end
	end
	if changedFaceCount > 0 and face ~= nil then
		applyChangedState(playerServerId, 'face', nil, changedFaceCount == 1 and changedFaceField or nil, face)
	end
	if changed(stateKeys.hair) then
		applyChangedState(playerServerId, 'hair', nil, nil, newValues[stateKeys.hair])
	end
	for _, group in ipairs(overlayGroups) do
		local key = ('player:character:appearance:%s'):format(group)
		if changed(key) then
			applyChangedState(playerServerId, 'overlay', group, nil, newValues[key])
		end
	end
	if changed(stateKeys.tattoos) then
		Appearance.applyTattoos(newValues[stateKeys.tattoos], ped)
	end
	for _, slot in ipairs(clothingSlots) do
		local key = ('player:character:clothing:%s'):format(slot)
		if changed(key) then
			applyChangedState(playerServerId, 'clothing', slot, nil, newValues[key])
		end
	end
end

local function getAppearancePreviewDraft(key, appearance, field, value)
	local draft = appearancePreviewDrafts[key] or {}
	appearancePreviewDrafts[key] = draft
	draft[field] = value
	appearancePreviewFieldRequests[field] = appearancePreviewRequestId
	return mergeAppearance(appearance, draft)
end

local function queueLocalAppearancePreview(field, value, pending)
	if
		type(field) ~= 'string'
		or (type(value) ~= 'number' and type(value) ~= 'string')
		or (type(value) == 'number' and (value ~= value or value == math.huge or value == -math.huge))
	then
		return false
	end
	local playerServerId = GetPlayerServerId(PlayerId())
	if field:match('^appearanceHair') then
		local appearance = getAppearancePreviewDraft(stateKeys.hair, getAppearanceState(playerServerId, stateKeys.hair), field, value)
		local previous = pending[stateKeys.hair]
		pending[stateKeys.hair] = { kind = 'hair', appearance = appearance, changedField = previous == nil and field or nil }
		return true
	end
	for _, group in ipairs(overlayGroups) do
		local matchesGroup = false
		for _, prefix in ipairs(appearanceOverlayPrefixes[group] or {}) do
			if field:sub(1, #prefix) == prefix then
				matchesGroup = true
				break
			end
		end
		if matchesGroup then
			local key = ('player:character:appearance:%s'):format(group)
			local appearance = getAppearancePreviewDraft(key, getAppearanceState(playerServerId, key), field, value)
			local previous = pending[key]
			pending[key] = { kind = 'overlay', group = group, appearance = appearance, changedField = previous == nil and field or nil }
			return true
		end
	end
	if field:sub(1, 10) == 'appearance' then
		local appearance = getAppearancePreviewDraft(stateKeys.face, getAppearanceState(playerServerId, stateKeys.face), field, value)
		local previous = pending[stateKeys.face]
		pending[stateKeys.face] = { kind = 'face', appearance = appearance, changedField = previous == nil and field or nil }
		return true
	end
	return false
end

local function applyLocalAppearanceValues(values, onQueued)
	if type(values) ~= 'table' then
		return false
	end
	appearancePreviewRequestId = appearancePreviewRequestId + 1
	local requestId = appearancePreviewRequestId
	local pending = {}
	for field, value in pairs(values) do
		if not queueLocalAppearancePreview(field, value, pending) then
			return false
		end
	end
	if onQueued ~= nil then
		onQueued(requestId)
	end
	local playerServerId = GetPlayerServerId(PlayerId())
	for _, update in pairs(pending) do
		applyChangedState(playerServerId, update.kind, update.group, update.changedField, update.appearance)
	end
	return true, requestId
end

local function applyLocalAppearancePreview(field, value)
	if type(field) ~= 'string' then
		return false
	end
	return applyLocalAppearanceValues({ [field] = value })
end

Volia.Player.CharacterAppearance = Volia.Player.CharacterAppearance or {}
-- Native-only tools must declare their preview: comparing saved snapshots cannot
-- detect changes which a tool applied directly to an otherwise unchanged model.
Volia.Player.CharacterAppearance.beginExternalPreview = function(owner)
	assert(type(owner) == 'string' and owner ~= '', 'Visual preview needs an owner')
	externalPreviews[owner], ownerNativeDirty = true, true
end
Volia.Player.CharacterAppearance.endExternalPreview = function(owner)
	externalPreviews[owner] = nil
end
Volia.Player.CharacterAppearance.setOutfitPreview = function(outfit, expectedModel)
	Clothing.setPreview(outfit, expectedModel)
	local playerServerId = GetPlayerServerId(PlayerId())
	local ped = PlayerPedId()
	local modelName = ownerVisualSnapshot ~= nil and ownerVisualSnapshot.core.model or State.getPlayer(playerServerId, stateKeys.model)
	if
		ped == 0
		or modelName == nil
		or (expectedModel ~= nil and expectedModel ~= modelName)
		or GetEntityModel(ped) ~= GetHashKey(modelName)
	then
		return
	end
	for _, slot in ipairs(clothingSlots) do
		local key = 'player:character:clothing:' .. slot
		local code
		if ownerVisualSnapshot ~= nil then
			code = ownerVisualSnapshot.values[key]
		else
			code = State.getPlayer(playerServerId, key)
		end
		Clothing.applySlot(slot, code, modelName, ped)
	end
end
Volia.Player.CharacterAppearance.applyAppearancePreview = applyLocalAppearancePreview
Volia.Player.CharacterAppearance.applyAppearanceValues = applyLocalAppearanceValues
Volia.Player.CharacterAppearance.clearAppearancePreview = function()
	appearancePreviewDrafts = {}
	appearancePreviewFieldRequests = {}
end

local function subscribe(key, handler)
	State.onPlayerChange(key, function(playerServerId, value, replicated)
		if stopped or not replicated then return end
		local playerKey = tostring(playerServerId)
		local previousByKey = observedState[playerKey]
		if previousByKey == nil then
			previousByKey = {}
			observedState[playerKey] = previousByKey
		end
		local previous = previousByKey[key]
		local known = previous ~= nil
		if previous == nilState then previous = nil end
		if known and valuesEqual(previous, value) then return end
		local changedField
		if type(previous) == 'table' and type(value) == 'table' then
			local changedCount = 0
			for field, currentValue in pairs(value) do
				if previous[field] ~= currentValue then
					changedCount = changedCount + 1
					changedField = changedCount == 1 and field or nil
				end
			end
			for field, previousValue in pairs(previous) do
				if value[field] == nil and previousValue ~= nil then
					changedCount = changedCount + 1
					changedField = changedCount == 1 and field or nil
				end
			end
		end
		previousByKey[key] = observedValue(value)
		handler(playerServerId, value, changedField, previous)
	end)
end

subscribe(stateKeys.visualCore, function(playerServerId, value, _, previous)
	if playerServerId == GetPlayerServerId(PlayerId()) and ownerVisualAuthority then
		return
	end
	if playerServerId == GetPlayerServerId(PlayerId()) then
		appearancePreviewDrafts = {}
		appearancePreviewFieldRequests = {}
	end
	-- These revisions accompany dedicated hair/overlay/clothing state changes.
	-- Rebuilding the face here duplicates those handlers and visibly resets it.
	if type(value)=='table' and (value.change=='appearance' or value.change=='clothing')
		and appearanceStatus[tostring(playerServerId)]=='ready' then
		local ped=getPed(playerServerId)
		if ped and GetEntityModel(ped)==getExpectedModel(value.model) then return end
	end
	-- Preview acknowledgements can advance the revision without changing a face.
	if type(value) == 'table' and value.change == 'face' and type(previous) == 'table'
		and previous.characterId == value.characterId and previous.model == value.model
		and valuesEqual(previous.face, value.face) and appearanceStatus[tostring(playerServerId)] == 'ready' then
		local ped = getPed(playerServerId)
		if ped and GetEntityModel(ped) == getExpectedModel(value.model) then return end
	end
	if type(value) == 'table' and value.change == 'face' and appearanceStatus[tostring(playerServerId)] ~= 'loading' then
		local ped = getPed(playerServerId)
		local expectedModel = getExpectedModel(value.model)
		local face = Appearance.faceFromValues(value.face)
		if ped ~= nil and expectedModel ~= nil and GetEntityModel(ped) == expectedModel and face ~= nil then
			applyChangedState(playerServerId, 'face', nil, nil, face)
			return
		end
	end
	applyCharacter(playerServerId, value)
end)
subscribe(stateKeys.face, function(playerServerId, _, changedField)
	applyChangedState(playerServerId, 'face', nil, changedField)
end)
subscribe(stateKeys.hair, function(playerServerId, _, changedField)
	applyChangedState(playerServerId, 'hair', nil, changedField)
end)
subscribe(stateKeys.tattoos, function(playerServerId)
	applyChangedState(playerServerId, 'tattoos')
end)

for _, group in ipairs(overlayGroups) do
	subscribe(('player:character:appearance:%s'):format(group), function(playerServerId)
		applyChangedState(playerServerId, 'overlay', group)
	end)
end

for _, slot in ipairs(clothingSlots) do
	subscribe(('player:character:clothing:%s'):format(slot), function(playerServerId)
		applyChangedState(playerServerId, 'clothing', slot)
	end)
end

CreateThread(function()
	local remotePeds = {}
	while not stopped do
		if NetworkIsSessionStarted() and NetworkIsPlayerActive(PlayerId()) then
			local visible = {}
			local processed, frameStarted = 0, GetGameTimer()
			for _, playerIndex in ipairs(GetActivePlayers()) do
				if stopped then return end
				if playerIndex ~= PlayerId() then
					local id = GetPlayerServerId(playerIndex)
					local ped = GetPlayerPed(playerIndex)
					local core = getAppearanceState(id, stateKeys.visualCore)
					local modelName = type(core)=='table' and core.model or getAppearanceState(id, stateKeys.model)
					local expected = getExpectedModel(modelName)
					if ped and DoesEntityExist(ped) and expected and GetEntityModel(ped)==expected then
						local previous = remotePeds[id]
						visible[id] = {ped=ped, model=expected}
						if not previous or previous.ped~=ped or previous.model~=expected then
							applyCharacter(id)
						end
					end
				end
				processed = processed + 1
				if processed >= 16 or Volia.Clock.elapsed(frameStarted) >= 2 then
					Wait(0); processed, frameStarted = 0, GetGameTimer()
				end
			end
			local localKey = tostring(GetPlayerServerId(PlayerId()))
			-- Includes bags received before their ped: those must not leak after a player leaves scope.
			for key in pairs(observedState) do
				if key ~= localKey and not visible[tonumber(key)] then
					generations[key] = (generations[key] or 0) + 1
					remoteJobs[key] = nil
					appearanceStatus[key], pendingReapply[key], observedState[key], faceApplyRevisions[key] = nil, nil, nil, nil
				end
			end
			remotePeds = visible
		end
		Wait(1000)
	end
end)

AddEventHandler('volia:player:character:appearance-required', function()
	if ownerVisualAuthority and ownerVisualSnapshot == nil then return end
	local id = GetPlayerServerId(PlayerId())
	if appearanceStatus[tostring(id)] ~= 'loading' and getExpectedModel(State.getPlayer(id, stateKeys.model)) ~= nil then
		applyCharacter(id)
	end
end)

AddEventHandler('onClientResourceStop', function(resource)
	if resource ~= GetCurrentResourceName() then return end
	stopped = true
	remoteJobs, remoteOrder = {}, {}
	for key, generation in pairs(generations) do generations[key] = generation + 1 end
	observedState, appearanceStatus, pendingReapply = {}, {}, {}
end)
