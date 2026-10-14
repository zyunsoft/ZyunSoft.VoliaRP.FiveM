Volia = Volia or {}
Volia.Player = Volia.Player or {}

local State = Volia.Player.State
local Appearance = Volia.Player.Appearance
local Clothing = Volia.Player.Clothing

local modelGenders = {
	mp_m_freemode_01 = 1,
	mp_f_freemode_01 = 2,
}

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
	spawnPosition = 'player:character:spawnPosition',
	face = 'player:character:appearance:face',
	hair = 'player:character:appearance:hair',
	tattoos = 'player:character:appearance:tattoos',
}

local generations = {}
local pending = {}
local pendingSpawn = nil
local isSpawning = false
local hasSpawned = false
local completedSpawnId
local spawnAttempt = 0
local observedState = {}
local nilState = {}
local applyCharacter

pcall(function()
	exports.spawnmanager:setAutoSpawn(false)
end)

local function getPed(playerServerId)
	local playerIndex = GetPlayerFromServerId(playerServerId)
	if playerIndex == -1 then return nil end
	local ped = GetPlayerPed(playerIndex)
	return ped ~= 0 and ped or nil
end

local function getGender(model)
	return modelGenders[model]
end

local function getExpectedModel(modelName)
	if modelGenders[modelName] == nil then return nil end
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

local function loadLocalModel(modelName, generation)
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
		SetPedDefaultComponentVariation(PlayerPedId())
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

local function applyAll(playerServerId, ped, modelName)
	local gender = getGender(modelName)
	local face = State.getPlayer(playerServerId, stateKeys.face)
	local hair = State.getPlayer(playerServerId, stateKeys.hair)
	if type(face) ~= 'table' or type(hair) ~= 'table' then
		Volia.Logger.error(('Немає state обличчя або зачіски персонажа гравця %s.'):format(tostring(playerServerId)))
		return false
	end

	if not Appearance.applyFace(face, ped) or not Appearance.applyHair(hair, modelName, ped) then
		return false
	end
	for _, group in ipairs(overlayGroups) do
		if not Appearance.applyOverlay(
			group,
			State.getPlayer(playerServerId, ('player:character:appearance:%s'):format(group)),
			gender,
			ped) then
			return false
		end
	end

	if not Appearance.applyTattoos(
		State.getPlayer(playerServerId, stateKeys.tattoos),
		ped) then
		return false
	end

	for _, slot in ipairs(clothingSlots) do
		if not Clothing.applySlot(
			slot,
			State.getPlayer(playerServerId, ('player:character:clothing:%s'):format(slot)),
			modelName,
			ped) then
			return false
		end
	end
	return true
end

local function applyPendingSpawn()
	if pendingSpawn == nil or isSpawning then return end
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
		and GetGameTimer() < deadline do
		Wait(50)
	end
	if pendingSpawn ~= position or isSpawning then return end
	if GetResourceState('spawnmanager') ~= 'started' then
		pendingSpawn = nil
		Volia.Logger.error('Spawnmanager не запустився протягом 10 секунд очікування спавну.')
		reportPreviewSpawnFailure(position)
		return
	end

	pendingSpawn = nil
	isSpawning = true
	spawnAttempt = spawnAttempt + 1
	local attempt = spawnAttempt

	local success, errorMessage = pcall(function()
		exports.spawnmanager:setAutoSpawn(false)
		exports.spawnmanager:spawnPlayer({
			x = x,
			y = y,
			z = z,
			heading = heading,
			skipFade = false,
		}, function()
			if spawnAttempt ~= attempt then return end
			isSpawning = false
			hasSpawned = true
			Volia.Logger.info(('Персонаж заспавнений: x=%.3f, y=%.3f, z=%.3f, напрямок=%.3f.'):format(
				x, y, z, heading))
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
					previewRequestId)
			end
		end)
	end)
	if not success then
		isSpawning = false
		Volia.Logger.error(('Не вдалося заспавнити персонажа через spawnmanager: %s'):format(
			tostring(errorMessage)))
		reportPreviewSpawnFailure(position)
		return
	end
	SetTimeout(15000, function()
		if spawnAttempt ~= attempt or not isSpawning then return end
		isSpawning = false
		spawnAttempt = spawnAttempt + 1
		Volia.Logger.error('Spawnmanager не підтвердив завершення спавну персонажа протягом 15 секунд.')
		reportPreviewSpawnFailure(position)
	end)
end

applyCharacter = function(playerServerId)
	local playerKey = tostring(playerServerId)
	local modelName = State.getPlayer(playerServerId, stateKeys.model)
	local gender = getGender(modelName)
	if gender == nil then return end

	local generation = (generations[playerKey] or 0) + 1
	generations[playerKey] = generation
	pending[playerKey] = true

	CreateThread(function()
		local isLocalPlayer = playerServerId == GetPlayerServerId(PlayerId())
		local deadline = GetGameTimer() + 10000
		while generations[playerKey] == generation
			and (type(State.getPlayer(playerServerId, stateKeys.face)) ~= 'table'
				or type(State.getPlayer(playerServerId, stateKeys.hair)) ~= 'table'
				or (isLocalPlayer and not NetworkIsPlayerActive(PlayerId())))
			and GetGameTimer() < deadline do
			Wait(50)
		end
		if generations[playerKey] ~= generation then return end
		if type(State.getPlayer(playerServerId, stateKeys.face)) ~= 'table'
			or type(State.getPlayer(playerServerId, stateKeys.hair)) ~= 'table'
			or (isLocalPlayer and not NetworkIsPlayerActive(PlayerId())) then
			pending[playerKey] = nil
			Volia.Logger.error('Не вдалося дочекатися готовності гравця та state зовнішності персонажа.')
			reportPreviewSpawnFailure(pendingSpawn)
			return
		end
		local ped
		if isLocalPlayer then
			if not loadLocalModel(modelName, generation) then
				if generations[playerKey] ~= generation then return end
				pending[playerKey] = nil
				reportPreviewSpawnFailure(pendingSpawn)
				return
			end
			ped = PlayerPedId()
		else
			ped = waitForRemoteModel(playerServerId, modelName, generation)
		end

		if generations[playerKey] ~= generation then return end
		pending[playerKey] = nil
		if ped == nil then return end
		Appearance.captureDefaultHair(modelName, ped)
		if not applyAll(playerServerId, ped, modelName) then
			if isLocalPlayer then reportPreviewSpawnFailure(pendingSpawn) end
			return
		end
		if isLocalPlayer then applyPendingSpawn() end
	end)
end

local function applyChangedState(playerServerId, kind, group, changedField)
	local playerKey = tostring(playerServerId)
	if pending[playerKey] then return end
	local modelName = State.getPlayer(playerServerId, stateKeys.model)
	local gender = getGender(modelName)
	local ped = getPed(playerServerId)
	if gender == nil or ped == nil then return end
	if GetEntityModel(ped) ~= getExpectedModel(modelName) then
		applyCharacter(playerServerId)
		return
	end

	if kind == 'face' then
		Appearance.applyFace(
			State.getPlayer(playerServerId, stateKeys.face),
			ped,
			changedField)
	elseif kind == 'hair' then
		Appearance.applyHair(
			State.getPlayer(playerServerId, stateKeys.hair),
			modelName,
			ped,
			changedField)
	elseif kind == 'overlay' then
		Appearance.applyOverlay(
			group,
			State.getPlayer(playerServerId, ('player:character:appearance:%s'):format(group)),
			gender,
			ped)
	elseif kind == 'tattoos' then
		Appearance.applyTattoos(State.getPlayer(playerServerId, stateKeys.tattoos), ped)
	elseif kind == 'clothing' then
		Clothing.applySlot(
			group,
			State.getPlayer(playerServerId, ('player:character:clothing:%s'):format(group)),
			modelName,
			ped)
	end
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
			for field, currentValue in pairs(value) do
				if previous[field] ~= currentValue then
					if changedField ~= nil then changedField = false break end
					changedField = field
				end
			end
			if changedField ~= false then
				for field, previousValue in pairs(previous) do
					if value[field] ~= previousValue then
						if changedField ~= nil then changedField = false break end
						changedField = field
					end
				end
			end
			if changedField == false then changedField = nil end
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

subscribe(stateKeys.model, function(playerServerId) applyCharacter(playerServerId) end)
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

subscribe(stateKeys.spawnPosition, function(playerServerId, position)
	local playerIndex = GetPlayerFromServerId(playerServerId)
	if playerIndex == -1 or playerIndex ~= PlayerId() or type(position) ~= 'table' then return end
	local currentPosition = State.getPlayer(playerServerId, stateKeys.spawnPosition)
	if type(currentPosition) == 'table'
		and currentPosition.spawnId ~= nil
		and currentPosition.spawnId ~= position.spawnId then
		return
	end
	if position.spawnId ~= nil and position.spawnId == completedSpawnId then return end
	pendingSpawn = position

	local modelName = State.getPlayer(playerServerId, stateKeys.model)
	if not pending[tostring(playerServerId)]
		and getExpectedModel(modelName) ~= nil then
		applyCharacter(playerServerId)
	end
end)

CreateThread(function()
	local deadline = GetGameTimer() + 30000
	local initialized = false
	while GetGameTimer() < deadline do
		if hasSpawned or isSpawning then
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
				and not pending[tostring(playerServerId)] then
				applyCharacter(playerServerId)
				initialized = true
				break
			end
		end
		Wait(50)
	end
	if not initialized then
		Volia.Logger.error('Не вдалося отримати state для першого спавну персонажа протягом 30 секунд.')
	end
	for _, playerIndex in ipairs(GetActivePlayers()) do
		local playerServerId = GetPlayerServerId(playerIndex)
		if playerIndex ~= PlayerId() and State.getPlayer(playerServerId, stateKeys.model) ~= nil then
			applyCharacter(playerServerId)
		end
	end
end)
