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
local pendingSpawn = nil
local isSpawning = false
local hasSpawned = false
local completedSpawnId
local spawnAttempt = 0
local activeSpawn
local observedState = {}
local nilState = {}
local appearancePreviewDrafts = {}
local appearancePreviewFieldRequests = {}
local appearancePreviewRequestId = 0
local ownerVisualRevision
local ownerVisualSnapshot
local pendingFullVisualRefresh
local applyCharacter
local applyOwnerSnapshotChanges

pcall(function()
	-- Експорт приймає прапорець, але LuaLS не підтягує сигнатуру spawnmanager.
	---@diagnostic disable-next-line: redundant-parameter
	exports.spawnmanager:setAutoSpawn(false)
end)

local function getPed(playerServerId)
	local playerIndex = GetPlayerFromServerId(playerServerId)
	if playerIndex == -1 then return nil end
	local ped = GetPlayerPed(playerIndex)
	return ped ~= 0 and ped or nil
end

local function getGender(model)
	return CharacterModels.genderByModel[model]
end

local function mergeAppearance(base, overrides)
	if type(overrides) ~= 'table' then return base end
	local result = {}
	for field, value in pairs(type(base) == 'table' and base or {}) do result[field] = value end
	for field, value in pairs(overrides) do result[field] = value end
	return result
end

local function getAppearanceState(playerServerId, key)
	if playerServerId == GetPlayerServerId(PlayerId()) then
		local base = ownerVisualSnapshot ~= nil and ownerVisualSnapshot.values[key]
			or State.getPlayer(playerServerId, key)
		return mergeAppearance(base, appearancePreviewDrafts[key])
	end
	return State.getPlayer(playerServerId, key)
end

local function getExpectedModel(modelName)
	if CharacterModels.genderByModel[modelName] == nil then return nil end
	return GetHashKey(modelName)
end

local function isSameSpawn(first, second)
	if type(first) ~= 'table' or type(second) ~= 'table' then return false end
	if first.spawnId ~= nil or second.spawnId ~= nil then
		return first.spawnId ~= nil and first.spawnId == second.spawnId
	end

	return first.x == second.x
		and first.y == second.y
		and first.z == second.z
		and first.heading == second.heading
		and first.previewRequestId == second.previewRequestId
		and first.previewCharacterId == second.previewCharacterId
end

local function reportPreviewSpawnFailure(position)
	TriggerEvent('volia:player:character:failed')
	if type(position) ~= 'table'
		or type(position.previewCharacterId) ~= 'string'
		or tonumber(position.previewRequestId) == nil then
		return
	end

	TriggerServerEvent(
		'volia:player:character:preview-failed',
		position.previewCharacterId,
		tonumber(position.previewRequestId))
end

local function loadLocalModel(modelName, generation, visualCore)
	local model = getExpectedModel(modelName)
	if model == nil or not IsModelInCdimage(model) or not IsModelValid(model) then
		Volia.Logger.error(('Непідтримувана модель персонажа %s.'):format(tostring(modelName)))
		return false
	end
	RequestModel(model)

	local deadline = GetGameTimer() + 10000
	while not HasModelLoaded(model)
		and generations[tostring(GetPlayerServerId(PlayerId()))] == generation
		and GetGameTimer() < deadline do
		Wait(0)
	end
	if generations[tostring(GetPlayerServerId(PlayerId()))] ~= generation
		or not HasModelLoaded(model) then
		SetModelAsNoLongerNeeded(model)
		if generations[tostring(GetPlayerServerId(PlayerId()))] == generation then
			Volia.Logger.error(('Не вдалося завантажити модель персонажа %s протягом 10 секунд.'):format(modelName))
		end
		return false
	end

	local modelChanged = GetEntityModel(PlayerPedId()) ~= model
	if modelChanged then
		SetPlayerModel(PlayerId(), model)

	end
	Appearance.captureDefaultHair(modelName, PlayerPedId(), modelChanged)
	SetModelAsNoLongerNeeded(model)
	Volia.Logger.info(('Застосовано модель персонажа %s.'):format(modelName))
	return true
end

local function waitForRemoteModel(playerServerId, modelName, generation)
	local expectedModel = getExpectedModel(modelName)
	if expectedModel == nil then return nil end

	local deadline = GetGameTimer() + 10000
	local ped = getPed(playerServerId)
	while (ped == nil or GetEntityModel(ped) ~= expectedModel)
		and generations[tostring(playerServerId)] == generation
		and GetGameTimer() < deadline do
		Wait(50)
		ped = getPed(playerServerId)
	end

	if generations[tostring(playerServerId)] ~= generation
		or ped == nil
		or GetEntityModel(ped) ~= expectedModel then
		return nil
	end
	return ped
end

local function applyAll(playerServerId, ped, modelName, visualCore, snapshot, isCurrent)
	local function read(key)
		if snapshot ~= nil then return snapshot[key] end
		return getAppearanceState(playerServerId, key)
	end
	local gender = getGender(modelName)
	local face = type(visualCore) == 'table'
		and Appearance.faceFromValues(visualCore.face)
		or getAppearanceState(playerServerId, stateKeys.face)
	local hair = read(stateKeys.hair)
	if type(face) ~= 'table' or type(hair) ~= 'table' then
		Volia.Logger.error(('Немає state обличчя або зачіски персонажа гравця %s.'):format(tostring(playerServerId)))
		return false
	end

	local succeeded = true
	local function apply(label, callback)
		local ok, result = xpcall(callback, debug.traceback)
		if isCurrent ~= nil and not isCurrent() then return end
		if ok and result == true then return end
		succeeded = false
		Volia.Logger.error(('Не застосовано параметр зовнішності %s гравця %s: %s.'):format(
			label, tostring(playerServerId), ok and 'обробник відхилив значення' or tostring(result)))
	end
	apply('обличчя', function() return Appearance.applyFace(face, ped, nil, isCurrent) end)
	if isCurrent ~= nil and not isCurrent() then return false end
	apply('волосся', function() return Appearance.applyHair(hair, modelName, ped) end)
	for _, group in ipairs(overlayGroups) do
		apply(group, function()
			return Appearance.applyOverlay(
				group,
				read(('player:character:appearance:%s'):format(group)),
				gender,
				ped)
		end)
	end

	apply('татуювання', function()
		return Appearance.applyTattoos(read(stateKeys.tattoos), ped)
	end)

	for _, slot in ipairs(clothingSlots) do
		apply(('одяг:%s'):format(slot), function()
			return Clothing.applySlot(
				slot,
				read(('player:character:clothing:%s'):format(slot)),
				modelName,
				ped)
		end)
	end
	return succeeded
end

local function clearVisibleDamage(ped)
	-- Повні застосування та відновлення зовнішності очищують бойові сліди; часткові зміни проходять окремо.
	local ok, failure = xpcall(function()
		ClearPedBloodDamage(ped)
		ResetPedVisibleDamage(ped)
		for damageZone = 0, 5 do
			ClearPedDamageDecalByZone(ped, damageZone, 'ALL')
		end
	end, debug.traceback)
	if not ok then
		Volia.Logger.warn(('Не вдалося очистити видимі ушкодження персонажа: %s.'):format(tostring(failure)))
	end
end

local function settleSpawnOnGround(attempt)
	local ped = PlayerPedId()
	if ped == nil or ped == 0 or not DoesEntityExist(ped) then return false end
	local function isCurrent()
		return activeSpawn == attempt and not attempt.cancelled
			and DoesEntityExist(ped) and PlayerPedId() == ped
	end
	local function hasSafeCollision()
		return DoesEntityExist(ped)
			and HasCollisionLoadedAroundEntity(ped)
			and not IsEntityWaitingForWorldCollision(ped)
	end
	local function waitForCollision(timeoutMs)
		local deadline = GetGameTimer() + timeoutMs
		repeat
			if not isCurrent() then return false end
			local location = GetEntityCoords(ped)
			RequestCollisionAtCoord(location.x, location.y, location.z)
			Wait(50)
		until not isCurrent() or hasSafeCollision() or GetGameTimer() >= deadline
		return isCurrent() and hasSafeCollision()
	end

	FreezeEntityPosition(ped, true)
	local placed = Volia.Player.SpawnSurface.place(ped, isCurrent)
	if not isCurrent() then
		if hasSafeCollision() then FreezeEntityPosition(ped, false) end
		return false
	end

	if not placed then
		placed = Volia.Player.SpawnSurface.place(ped, isCurrent)
		if not isCurrent() then
			if hasSafeCollision() then FreezeEntityPosition(ped, false) end
			return false
		end
		if not placed then return false end
	end
	if not waitForCollision(5000) then return false end

	-- Фізика запускається тільки після підтвердження поверхні та колізій навколо персонажа.
	FreezeEntityPosition(ped, false)
	local settleDeadline = GetGameTimer() + 5000
	local groundedFrames = 0
	while isCurrent() and GetGameTimer() < settleDeadline do
		Wait(50)
		if not isCurrent() then
			if DoesEntityExist(ped) then FreezeEntityPosition(ped, true) end
			return false
		end
		if hasSafeCollision() and IsEntityInWater(ped) then
			local location = GetEntityCoords(ped)
			local hasWater, waterZ = GetWaterHeight(location.x, location.y, location.z)
			if hasWater and location.z < waterZ then
				SetEntityCoordsNoOffset(ped, location.x, location.y, waterZ, true, true, true)
				SetEntityVelocity(ped, 0.0, 0.0, 0.0)
			end
			return true
		end
		local velocity = GetEntityVelocity(ped)
		if hasSafeCollision() and not IsEntityInAir(ped) and not IsPedFalling(ped)
			and math.abs(velocity.z) <= 0.02 then
			groundedFrames = groundedFrames + 1
			if groundedFrames >= 10 then return true end
		else
			groundedFrames = 0
		end
	end
	if isCurrent() and DoesEntityExist(ped) then FreezeEntityPosition(ped, true) end
	return false
end

local function applyPendingSpawn()
	local playerKey = tostring(GetPlayerServerId(PlayerId()))
	if pendingSpawn == nil or isSpawning or appearanceStatus[playerKey] ~= 'ready' then return end
	local position = pendingSpawn
	local previewRequestId = tonumber(position.previewRequestId)
	local previewCharacterId = position.previewCharacterId
	local x, y, z = tonumber(position.x), tonumber(position.y), tonumber(position.z)
	local heading = tonumber(position.heading)
	if x == nil or y == nil or z == nil or heading == nil then
		pendingSpawn = nil
		Volia.Logger.error('Сервіс повернув некоректну позицію спавну персонажа.')
		reportPreviewSpawnFailure(position)
		return
	end

	local deadline = GetGameTimer() + 10000
	while GetResourceState('spawnmanager') ~= 'started'
		and pendingSpawn == position and not isSpawning
		and appearanceStatus[playerKey] == 'ready'
		and GetGameTimer() < deadline do
		Wait(50)
	end
	if pendingSpawn ~= position or isSpawning or appearanceStatus[playerKey] ~= 'ready' then return end
	if GetResourceState('spawnmanager') ~= 'started' then
		pendingSpawn = nil
		Volia.Logger.error('Spawnmanager не запустився протягом 10 секунд очікування спавну.')
		reportPreviewSpawnFailure(position)
		return
	end

	pendingSpawn = nil
	isSpawning = true
	spawnAttempt = spawnAttempt + 1
	local attempt = {
		id = spawnAttempt,
		position = position,
		cancelled = false,
	}
	activeSpawn = attempt

	local success, errorMessage = pcall(function()
		-- Експорт приймає прапорець, але LuaLS не підтягує сигнатуру spawnmanager.
		---@diagnostic disable-next-line: redundant-parameter
		exports.spawnmanager:setAutoSpawn(false)
		exports.spawnmanager:spawnPlayer({
			x = x,
			y = y,
			z = z,
			heading = heading,
			skipFade = false,
		}, function()
			if activeSpawn ~= attempt then return end
			local settleCallSucceeded, didSettle = pcall(settleSpawnOnGround, attempt)
			if not settleCallSucceeded then
				local ped = PlayerPedId()
				if ped ~= nil and ped ~= 0 and DoesEntityExist(ped) then FreezeEntityPosition(ped, true) end
				Volia.Logger.warn(('Не вдалося завершити приземлення персонажа: %s'):format(tostring(didSettle)))
				didSettle = false
			end
			if activeSpawn ~= attempt then return end
			isSpawning = false
			activeSpawn = nil
			if attempt.cancelled then
				local nextSpawn = pendingSpawn
				if nextSpawn ~= nil then
					CreateThread(function()
						Wait(0)
						applyPendingSpawn()
					end)
				end
				return
			end
			if not didSettle then
				Volia.Logger.error('Персонаж не приземлився на завантажену поверхню протягом очікування спавну.')
				reportPreviewSpawnFailure(position)
				return
			end
			hasSpawned = true
			local ped = PlayerPedId()
			if ped ~= nil and ped ~= 0 and DoesEntityExist(ped) then
				clearVisibleDamage(ped)
			end
			local spawnedPosition = DoesEntityExist(ped) and GetEntityCoords(ped) or { x = x, y = y, z = z }
			Volia.Logger.info(('Персонаж заспавнений: x=%.3f, y=%.3f, z=%.3f, напрямок=%.3f, позицію стабілізовано=%s.'):format(
				spawnedPosition.x, spawnedPosition.y, spawnedPosition.z, heading, tostring(didSettle)))
			TriggerEvent('volia:player:character:spawned')
			local nextSpawn = pendingSpawn
			if nextSpawn ~= nil and not isSameSpawn(nextSpawn, position) then
				CreateThread(function()
					Wait(0)
					applyPendingSpawn()
				end)
			else
				pendingSpawn = nil
				completedSpawnId = position.spawnId
			end

			if (nextSpawn == nil or isSameSpawn(nextSpawn, position))
				and type(previewRequestId) == 'number'
				and type(previewCharacterId) == 'string' then
				Volia.Logger.info(('Спавн для попереднього перегляду персонажа %s завершено.'):format(
					previewCharacterId))
				TriggerServerEvent(
					'volia:player:character:preview-ready',
					previewCharacterId,
					previewRequestId,
					{x = spawnedPosition.x, y = spawnedPosition.y, z = spawnedPosition.z})
			end
		end)
	end)
	if not success then
		isSpawning = false
		activeSpawn = nil
		Volia.Logger.error(('Не вдалося заспавнити персонажа через spawnmanager: %s'):format(
			tostring(errorMessage)))
		reportPreviewSpawnFailure(position)
		return
	end
	SetTimeout(25000, function()
		if activeSpawn ~= attempt or not isSpawning then return end
		attempt.cancelled = true
		Volia.Logger.error('Spawnmanager не підтвердив завершення спавну персонажа протягом 25 секунд.')
		reportPreviewSpawnFailure(position)
	end)
end


local function failAppearance(playerServerId, reason)
	local playerKey = tostring(playerServerId)
	appearanceStatus[playerKey] = 'failed'
	pendingReapply[playerKey] = nil
	Volia.Logger.error(('Застосування зовнішності гравця %s завершилося помилкою: %s'):format(playerKey, reason))
	if playerServerId == GetPlayerServerId(PlayerId()) then
		local position = pendingSpawn
		pendingSpawn = nil
		reportPreviewSpawnFailure(position)
	end
end

applyCharacter = function(playerServerId, visualCore, snapshot, preserveSpawnState)
	if snapshot == nil and playerServerId == GetPlayerServerId(PlayerId()) and ownerVisualSnapshot ~= nil then
		visualCore = ownerVisualSnapshot.core
		snapshot = ownerVisualSnapshot.values
	end
	local playerKey = tostring(playerServerId)
	local function read(key)
		if snapshot ~= nil then return snapshot[key] end
		return State.getPlayer(playerServerId, key)
	end
	visualCore = type(visualCore) == 'table' and visualCore or State.getPlayer(playerServerId, stateKeys.visualCore)
	local modelName = type(visualCore) == 'table' and visualCore.model or State.getPlayer(playerServerId, stateKeys.model)
	local gender = getGender(modelName)
	if gender == nil then return end

	local generation = (generations[playerKey] or 0) + 1
	generations[playerKey] = generation
	appearanceStatus[playerKey] = 'loading'
	local isLocalPlayer = playerServerId == GetPlayerServerId(PlayerId())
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
	if isLocalPlayer and preserveSpawnState ~= true then
		TriggerEvent('volia:player:character:loading')
	end

	CreateThread(function()
		local ok, failure = xpcall(function()
			local deadline = GetGameTimer() + 10000
			while generations[playerKey] == generation
				and (type(read(stateKeys.face)) ~= 'table'
					or type(read(stateKeys.hair)) ~= 'table'
					or (isLocalPlayer and not NetworkIsPlayerActive(PlayerId())))
				and GetGameTimer() < deadline do
				Wait(50)
			end
			if generations[playerKey] ~= generation then return end
			if type(read(stateKeys.face)) ~= 'table'
				or type(read(stateKeys.hair)) ~= 'table'
				or (isLocalPlayer and not NetworkIsPlayerActive(PlayerId())) then
				failAppearance(playerServerId, 'Не отримано готового гравця та повних даних зовнішності за 10 секунд.')
				return
			end
			local ped
			if isLocalPlayer then
				if not loadLocalModel(modelName, generation, visualCore) then
					if generations[playerKey] ~= generation then return end
					failAppearance(playerServerId, 'Не вдалося завантажити модель персонажа.')
					return
				end
				ped = PlayerPedId()
			else
				ped = waitForRemoteModel(playerServerId, modelName, generation)
			end

			if generations[playerKey] ~= generation then return end
			if ped == nil then
				failAppearance(playerServerId, 'Не знайдено ped очікуваної моделі.')
				return
			end
			Appearance.captureDefaultHair(modelName, ped)
			repeat
				pendingReapply[playerKey] = nil
				local applied = applyAll(playerServerId, ped, modelName, visualCore, snapshot, function()
					return generations[playerKey] == generation
				end)
				if generations[playerKey] ~= generation then return end
				if not applied then
					failAppearance(playerServerId, 'Один або декілька параметрів зовнішності не застосовано.')
					return
				end
				if not pendingReapply[playerKey] then break end
			until false
			if isLocalPlayer and hasSpawned and PlayerPedId() == ped and DoesEntityExist(ped) then
				clearVisibleDamage(ped)
			end
			appearanceStatus[playerKey] = 'ready'
			if isLocalPlayer and preserveSpawnState ~= true then applyPendingSpawn() end
		end, debug.traceback)
		if isLocalPlayer and preserveSpawnState == true and generations[playerKey] == generation
			and preservedRuntimeState ~= nil then
			local ped = PlayerPedId()
			if ped ~= 0 and DoesEntityExist(ped) then
				SetEntityVisible(ped, preservedRuntimeState.visible, false)
				FreezeEntityPosition(ped, preservedRuntimeState.frozen)
			end
			SetPlayerInvincible(PlayerId(), preservedRuntimeState.invincible)
		end
		if not ok and generations[playerKey] == generation then
			failAppearance(playerServerId, tostring(failure))
		end
	end)
end

RegisterNetEvent('volia:player:character:visuals', function(core, snapshot)
	if core == nil and snapshot == nil then
		pendingFullVisualRefresh = nil
		ownerVisualRevision = nil
		ownerVisualSnapshot = nil
		appearancePreviewDrafts = {}
		appearancePreviewFieldRequests = {}
		local key = tostring(GetPlayerServerId(PlayerId()))
		generations[key] = (generations[key] or 0) + 1
		appearanceStatus[key] = nil
		pendingReapply[key] = nil
		pendingSpawn = nil
		completedSpawnId = nil
		hasSpawned = false
		if activeSpawn ~= nil then
			activeSpawn.cancelled = true
		else
			isSpawning = false
		end
		return
	end
	if type(core) ~= 'table' or type(snapshot) ~= 'table'
		or type(core.revision) ~= 'number' or getExpectedModel(core.model) == nil then
		Volia.Logger.error('Отримано некоректну ревізію зовнішності персонажа.')
		return
	end
	if ownerVisualRevision ~= nil and core.revision <= ownerVisualRevision then return end
	local previousSnapshot = ownerVisualSnapshot
	ownerVisualRevision = core.revision
	ownerVisualSnapshot = { core = core, values = snapshot }
	Volia.Logger.info(('Отримано повну зовнішність: ревізія=%s, модель=%s.'):format(
		tostring(core.revision), core.model))
	local playerServerId = GetPlayerServerId(PlayerId())
	local preserveSpawnState = hasSpawned
		and previousSnapshot ~= nil
		and (core.change == 'full' or appearanceStatus[tostring(playerServerId)] == 'loading')
	local isGameScreenActive = Volia.UI.isScreenActive('game')
	if hasSpawned and not isGameScreenActive
		and (pendingFullVisualRefresh ~= nil or preserveSpawnState) then
		pendingFullVisualRefresh = ownerVisualSnapshot
		return
	end
	if previousSnapshot ~= nil
		and previousSnapshot.core.model == core.model
		and appearanceStatus[tostring(GetPlayerServerId(PlayerId()))] == 'ready'
		and core.change ~= 'full'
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
	if snapshot == nil or type(screen) ~= 'table' or screen.id ~= 'game' or not hasSpawned then return end
	pendingFullVisualRefresh = nil
	applyCharacter(GetPlayerServerId(PlayerId()), snapshot.core, snapshot.values, true)
end)

local function applyChangedState(playerServerId, kind, group, changedField, appearanceOverride)
	local playerKey = tostring(playerServerId)
	local ownerSnapshot = playerServerId == GetPlayerServerId(PlayerId()) and ownerVisualSnapshot or nil
	if ownerSnapshot ~= nil and appearanceOverride == nil then return end
	if appearanceStatus[playerKey] == 'loading' then
		pendingReapply[playerKey] = true
		return
	end
	local visualCore = ownerSnapshot ~= nil and ownerSnapshot.core or State.getPlayer(playerServerId, stateKeys.visualCore)
	local modelName = type(visualCore) == 'table' and visualCore.model
		or State.getPlayer(playerServerId, stateKeys.model)
	local gender = getGender(modelName)
	local ped = getPed(playerServerId)
	if gender == nil or ped == nil then return end
	if GetEntityModel(ped) ~= getExpectedModel(modelName) then
		return
	end

	local generation = generations[playerKey]
	if kind == 'face' then
		if appearanceOverride == nil and State.getPlayer(playerServerId, stateKeys.visualCore) ~= nil then return end
		faceApplyRevisions[playerKey] = (faceApplyRevisions[playerKey] or 0) + 1
		local faceApplyRevision = faceApplyRevisions[playerKey]
		Appearance.applyFace(
			appearanceOverride or State.getPlayer(playerServerId, stateKeys.face),
			ped,
			changedField,
			function()
				return generations[playerKey] == generation
					and faceApplyRevisions[playerKey] == faceApplyRevision
			end)
	elseif kind == 'hair' then
		Appearance.applyHair(
			appearanceOverride or State.getPlayer(playerServerId, stateKeys.hair),
			modelName,
			ped,
			changedField)
	elseif kind == 'overlay' then
		Appearance.applyOverlay(
			group,
			appearanceOverride or State.getPlayer(playerServerId, ('player:character:appearance:%s'):format(group)),
			gender,
			ped)
	elseif kind == 'tattoos' then
		Appearance.applyTattoos(State.getPlayer(playerServerId, stateKeys.tattoos), ped)
	elseif kind == 'clothing' then
		local clothingCode = appearanceOverride
			or State.getPlayer(playerServerId, ('player:character:clothing:%s'):format(group))
		Clothing.applySlot(
			group,
			clothingCode,
			modelName,
			ped)
	end
end

applyOwnerSnapshotChanges = function(previous, current)
	local playerServerId = GetPlayerServerId(PlayerId())
	local ped = getPed(playerServerId)
	local modelName = current.core.model
	if ped == nil or GetEntityModel(ped) ~= getExpectedModel(modelName) then
		appearancePreviewDrafts = {}
		appearancePreviewFieldRequests = {}
		applyCharacter(playerServerId, current.core, current.values)
		return
	end

	local oldValues, newValues = {}, {}
	for key, value in pairs(previous.values) do oldValues[key] = value end
	for key, value in pairs(current.values) do newValues[key] = value end
	oldValues[stateKeys.face] = Appearance.faceFromValues(previous.core.face)
	newValues[stateKeys.face] = Appearance.faceFromValues(current.core.face)
	for key, draft in pairs(appearancePreviewDrafts) do
		oldValues[key] = mergeAppearance(oldValues[key], draft)
		local confirmed = newValues[key]
		local remaining = {}
		for field, value in pairs(draft) do
			local requestId = appearancePreviewFieldRequests[field]
			local acknowledged = type(current.core.appearanceRequestId) == 'number'
				and requestId ~= nil and current.core.appearanceRequestId >= requestId
			if not acknowledged or type(confirmed) ~= 'table' or confirmed[field] ~= value then
				remaining[field] = value
			else
				appearancePreviewFieldRequests[field] = nil
			end
		end
		appearancePreviewDrafts[key] = next(remaining) ~= nil and remaining or nil
		newValues[key] = mergeAppearance(confirmed, appearancePreviewDrafts[key])
	end
	local function valuesEqual(first, second)
		if first == second then return true end
		if type(first) ~= 'table' or type(second) ~= 'table' then return false end
		for key, value in pairs(first) do
			if not valuesEqual(value, second[key]) then return false end
		end
		for key, value in pairs(second) do
			if not valuesEqual(value, first[key]) then return false end
		end
		return true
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
	if type(field) ~= 'string'
		or (type(value) ~= 'number' and type(value) ~= 'string')
		or (type(value) == 'number' and (value ~= value or value == math.huge or value == -math.huge)) then
		return false
	end
	local playerServerId = GetPlayerServerId(PlayerId())
	if field:match('^appearanceHair') then
		local appearance = getAppearancePreviewDraft(
			stateKeys.hair,
			getAppearanceState(playerServerId, stateKeys.hair),
			field,
			value)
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
			local appearance = getAppearancePreviewDraft(
				key,
				getAppearanceState(playerServerId, key),
				field,
				value)
			local previous = pending[key]
			pending[key] = { kind = 'overlay', group = group, appearance = appearance, changedField = previous == nil and field or nil }
			return true
		end
	end
	if field:sub(1, 10) == 'appearance' then
		local appearance = getAppearancePreviewDraft(
			stateKeys.face,
			getAppearanceState(playerServerId, stateKeys.face),
			field,
			value)
		local previous = pending[stateKeys.face]
		pending[stateKeys.face] = { kind = 'face', appearance = appearance, changedField = previous == nil and field or nil }
		return true
	end
	return false
end

local function applyLocalAppearanceValues(values, onQueued)
	if type(values) ~= 'table' then return false end
	appearancePreviewRequestId = appearancePreviewRequestId + 1
	local requestId = appearancePreviewRequestId
	local pending = {}
	for field, value in pairs(values) do
		if not queueLocalAppearancePreview(field, value, pending) then return false end
	end
	if onQueued ~= nil then onQueued(requestId) end
	local playerServerId = GetPlayerServerId(PlayerId())
	for _, update in pairs(pending) do
		applyChangedState(playerServerId, update.kind, update.group, update.changedField, update.appearance)
	end
	return true, requestId
end

local function applyLocalAppearancePreview(field, value)
	if type(field) ~= 'string' then return false end
	return applyLocalAppearanceValues({ [field] = value })
end

Volia.Player.Character = Volia.Player.Character or {}
Volia.Player.Character.isSpawning = function() return isSpawning end
Volia.Player.Character.setOutfitPreview = function(outfit, expectedModel)
	Clothing.setPreview(outfit, expectedModel)
	local playerServerId = GetPlayerServerId(PlayerId())
	local ped = PlayerPedId()
	local modelName = ownerVisualSnapshot ~= nil and ownerVisualSnapshot.core.model
		or State.getPlayer(playerServerId, stateKeys.model)
	if ped == 0 or modelName == nil or (expectedModel ~= nil and expectedModel ~= modelName)
		or GetEntityModel(ped) ~= GetHashKey(modelName) then return end
	for _, slot in ipairs(clothingSlots) do
		local key = 'player:character:clothing:' .. slot
		local code
		if ownerVisualSnapshot ~= nil then code = ownerVisualSnapshot.values[key]
		else code = State.getPlayer(playerServerId, key) end
		Clothing.applySlot(slot, code, modelName, ped)
	end
end
Volia.Player.Character.applyAppearancePreview = applyLocalAppearancePreview
Volia.Player.Character.applyAppearanceValues = applyLocalAppearanceValues
Volia.Player.Character.clearAppearancePreview = function()
	appearancePreviewDrafts = {}
	appearancePreviewFieldRequests = {}
end

local function subscribe(key, handler)
	State.onPlayerChange(key, function(playerServerId, value, replicated)
		if not replicated then return end
		local playerKey = tostring(playerServerId)
		local previousByKey = observedState[playerKey]
		if previousByKey == nil then
			previousByKey = {}
			observedState[playerKey] = previousByKey
		end
		local previous = previousByKey[key]
		if previous == nilState then previous = nil end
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
		if type(value) == 'table' then
			local copy = {}
			for field, item in pairs(value) do copy[field] = item end
			previousByKey[key] = copy
		else
			previousByKey[key] = value == nil and nilState or value
		end
		handler(playerServerId, value, changedField)
	end)
end

subscribe(stateKeys.visualCore, function(playerServerId, value)
	if playerServerId == GetPlayerServerId(PlayerId()) and ownerVisualRevision ~= nil then return end
	if playerServerId == GetPlayerServerId(PlayerId()) then
		appearancePreviewDrafts = {}
		appearancePreviewFieldRequests = {}
	end
	if type(value) == 'table' and value.change == 'face' then
		local ped = getPed(playerServerId)
		local expectedModel = getExpectedModel(value.model)
		local face = Appearance.faceFromValues(value.face)
		if ped ~= nil and expectedModel ~= nil and GetEntityModel(ped) == expectedModel and face ~= nil then
			Appearance.applyFace(face, ped)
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
subscribe(stateKeys.tattoos, function(playerServerId) applyChangedState(playerServerId, 'tattoos') end)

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

local function receiveSpawn(position)
	if type(position) ~= 'table' then return end
	local playerServerId = GetPlayerServerId(PlayerId())
	if position.spawnId ~= nil and position.spawnId == completedSpawnId then return end
	pendingSpawn = position

	local playerKey = tostring(playerServerId)
	if appearanceStatus[playerKey] == 'failed' then
		pendingSpawn = nil
		reportPreviewSpawnFailure(position)
		return
	end
	if appearanceStatus[playerKey] == 'ready' then
		applyPendingSpawn()
		return
	end
	local modelName = State.getPlayer(playerServerId, stateKeys.model)
	if appearanceStatus[tostring(playerServerId)] ~= 'loading'
		and getExpectedModel(modelName) ~= nil then
		applyCharacter(playerServerId)
	end
end

RegisterNetEvent('volia:player:character:spawn', receiveSpawn)

CreateThread(function()
	local deadline = GetGameTimer() + 30000
	local initialized = false
	while GetGameTimer() < deadline do
		if hasSpawned or isSpawning or ownerVisualSnapshot ~= nil or appearanceStatus[tostring(GetPlayerServerId(PlayerId()))] == 'failed' then
			initialized = true
			break
		end
		if NetworkIsSessionStarted() and NetworkIsPlayerActive(PlayerId()) then
			local playerServerId = GetPlayerServerId(PlayerId())
			local position = State.getPlayer(playerServerId, stateKeys.spawnPosition)
			if type(position) == 'table'
				and (position.spawnId == nil or position.spawnId ~= completedSpawnId) then
				pendingSpawn = position
			end
			if pendingSpawn ~= nil
				and getExpectedModel(State.getPlayer(playerServerId, stateKeys.model)) ~= nil
				and type(State.getPlayer(playerServerId, stateKeys.face)) == 'table'
				and type(State.getPlayer(playerServerId, stateKeys.hair)) == 'table'
				and appearanceStatus[tostring(playerServerId)] ~= 'loading' then
				applyCharacter(playerServerId)
				initialized = true
				break
			end
		end
		Wait(50)
	end
	if not initialized then
		failAppearance(GetPlayerServerId(PlayerId()), 'Не отримано даних першого спавну протягом 30 секунд.')
	end
	for _, playerIndex in ipairs(GetActivePlayers()) do
		local playerServerId = GetPlayerServerId(playerIndex)
		if playerIndex ~= PlayerId() and State.getPlayer(playerServerId, stateKeys.model) ~= nil then
			applyCharacter(playerServerId)
		end
	end
end)
