Volia = Volia or {}
Volia.Player = Volia.Player or {}

local ServiceClient = Volia.ServiceClient
local State = Volia.Player.State
local Dimension = Volia.Player.Dimension
local PlayerConnection = ServiceClient.Server.PlayerConnection
local Ownership = Volia.Player.Ownership
local Selection = {}
Volia.Player.CharacterSelection = Selection
local characterLensRefreshGenerations = {}
local selectionSessions = {}
local CreationPersistence = Volia.Player.CharacterCreationPersistence
local selectionPhase = {
	SELECTING = 'selection',
	CREATING = 'creating',
	EDITING = 'editing',
	ENTERING_GAME = 'entering-game',
}
local selectionPhaseTransitions = {
	[selectionPhase.SELECTING] = {
		[selectionPhase.CREATING] = true,
		[selectionPhase.EDITING] = true,
		[selectionPhase.ENTERING_GAME] = true,
	},
	[selectionPhase.CREATING] = { [selectionPhase.SELECTING] = true },
	[selectionPhase.EDITING] = { [selectionPhase.SELECTING] = true },
	[selectionPhase.ENTERING_GAME] = { [selectionPhase.SELECTING] = true },
}
local previewRequestIntervalMilliseconds = 750
local selectionTransitionIntervalMilliseconds = 500
local rejectedSelectionLogIntervalMilliseconds = 5000
local appearanceUpdateRatePerSecond = 30
local appearanceUpdateBurst = 12

local function getCharacterAppearance()
	local appearance = Volia.Player.CharacterAppearance
	if type(appearance) ~= 'table' then
		Volia.Logger.error('Не завантажено центральний сервіс зовнішності персонажа.')
		return nil
	end
	return appearance
end
local function allowSelectionRequest(playerSource, requestName, intervalMilliseconds)
	return Volia.Cooldowns.try('character-selection:' .. requestName, intervalMilliseconds, playerSource)
end

local function transitionSelectionPhase(selection, expectedPhase, nextPhase)
	if
		selection.phase ~= expectedPhase
		or selectionPhaseTransitions[expectedPhase] == nil
		or selectionPhaseTransitions[expectedPhase][nextPhase] ~= true
	then
		return false
	end
	selection.phase = nextPhase
	return true
end

local function allowAppearanceUpdate(playerSource)
	return Volia.Cooldowns.take('character-selection:appearance', appearanceUpdateBurst, appearanceUpdateRatePerSecond, playerSource)
end

local function logSelectionRejection(playerSource, selection, action, reason)
	local now = GetGameTimer()
	selection.rejectionLogTimestamps = selection.rejectionLogTimestamps or {}
	local lastLoggedAt = selection.rejectionLogTimestamps[action]
	if lastLoggedAt ~= nil and Volia.Clock.elapsed(lastLoggedAt,now) < rejectedSelectionLogIntervalMilliseconds then
		return
	end
	selection.rejectionLogTimestamps[action] = now
	Volia.Logger.warn(('Відхилено запит %s для гравця %s: %s.'):format(action, tostring(playerSource), reason))
end

---@param playerSource number
---@param character table
local function scheduleLensExpirationRefresh(playerSource, character)
	local playerKey = tostring(playerSource)
	local generation = (characterLensRefreshGenerations[playerKey] or 0) + 1
	characterLensRefreshGenerations[playerKey] = generation

	local inventory = type(character.inventory) == 'table' and character.inventory or nil
	local lensSlot = inventory ~= nil and inventory.lens or nil
	local lensItem = type(lensSlot) == 'table' and lensSlot.item or nil
	local expiresAt = type(lensItem) == 'table' and tonumber(lensItem.expiresAtUnixMilliseconds) or nil
	if expiresAt == nil then
		return
	end

	local characterId = tostring(character.id)
	local function refreshExpiredLens()
		PlayerConnection.refresh(playerSource, function(success)
			if success then
				success = Selection.refresh(playerSource)
			end
			if
				success
				or characterLensRefreshGenerations[playerKey] ~= generation
				or GetPlayerName(playerSource) == nil
				or tostring(State.get(playerSource, 'player:selectedCharacterId')) ~= characterId
			then
				return
			end

			Volia.Logger.warn(
				('Не вдалося оновити колір очей після завершення дії лінзи персонажа %s; повторю спробу.'):format(
					characterId
				)
			)
			SetTimeout(30000, refreshExpiredLens)
		end)
	end

	local function refreshWhenExpired()
		if
			characterLensRefreshGenerations[playerKey] ~= generation
			or GetPlayerName(playerSource) == nil
			or tostring(State.get(playerSource, 'player:selectedCharacterId')) ~= characterId
		then
			return
		end

		local remainingMilliseconds = expiresAt - os.time() * 1000
		if remainingMilliseconds > 0 then
			SetTimeout(math.min(math.ceil(remainingMilliseconds), 2147483647), refreshWhenExpired)
			return
		end

		Volia.Logger.debug(
			('Завершився термін дії лінзи персонажа %s гравця %s; оновлюю колір очей.'):format(
				characterId,
				playerKey
			)
		)
		refreshExpiredLens()
	end

	local delay = expiresAt - os.time() * 1000
	if delay <= 0 then
		return
	end
	SetTimeout(math.min(math.ceil(delay), 2147483647), refreshWhenExpired)
end

---@param connection VoliaPlayerConnectionResponse
---@param characterId string
---@return table|nil
local function findCharacter(connection, characterId)
	for _, character in ipairs(connection.characters) do
		if type(character) == 'table' and character.id == characterId then
			return character
		end
	end
	return nil
end

---@param playerSource number
---@param character table
---@param confirmed table|nil
---@return boolean, table|nil
local function isPlayerAtCharacterPosition(playerSource, character, confirmed)
	if not Dimension.isPrivate(playerSource) then
		return false
	end
	local ped = GetPlayerPed(playerSource)
	if ped == nil or ped == 0 or not DoesEntityExist(ped) then
		return false
	end
	local current = GetEntityCoords(ped)
	if current == nil then
		return false
	end
	local saved = { x = tonumber(character.positionX), y = tonumber(character.positionY), z = tonumber(character.positionZ) }
	local position = { x = current.x, y = current.y, z = current.z }
	return Volia.Player.SpawnPosition.validate(saved, position, confirmed), position
end

---@param playerSource number
---@param connection VoliaPlayerConnectionResponse
---@param characterId string
---@param previewRequestId number|nil
---@return boolean
local function selectCharacter(playerSource, connection, characterId, previewRequestId)
	local character = findCharacter(connection, characterId)
	if character ~= nil then
		local previous=State.getSelectedCharacterId(playerSource)
		local function failed()
			if previous~=characterId then
				State.setSelectedCharacterId(playerSource,previous)
			end
			return false
		end
		if not State.setSelectedCharacterId(playerSource, characterId) then
			return failed()
		end
		local appearance = getCharacterAppearance()
		if appearance == nil or not appearance.apply(playerSource, character) then
			return failed()
		end
		if
			not Volia.Player.Spawn.setPosition(playerSource, {
				x = character.positionX,
				y = character.positionY,
				z = character.positionZ,
				heading = character.positionHeading,
			}, previewRequestId, previewRequestId ~= nil and characterId or nil)
		then
			return failed()
		end
		scheduleLensExpirationRefresh(playerSource, character)
		return true
	end

	Volia.Logger.warn(
		('Персонаж %s не належить контексту підключення гравця %s.'):format(
			tostring(characterId),
			tostring(playerSource)
		)
	)
	return false
end

---@param connection VoliaPlayerConnectionResponse
---@return table[]
local function getSelectionCharacters(connection,playerSource)
	local characters = {}
	for _, character in ipairs(connection.characters) do
		if type(character) == 'table' and type(character.id) == 'string' then
			local status = tonumber(character.status)
			characters[#characters + 1] = {
				id = character.id,
				itemInstanceId = character.id,
				firstName = character.firstName,
				lastName = character.lastName,
				inUse = not Ownership.isCharacterAvailable(playerSource,character.id),
				-- NUI має статус 3 для готового до гри персонажа.
				status = status == 2 and 3 or status,
			}
		end
	end
	return characters
end

local function getCharacterCreationModel(character, appearanceOverrides, previewGender)
	local appearance = getCharacterAppearance()
	return appearance ~= nil and appearance.createPreview(character, appearanceOverrides, previewGender) or nil
end

local function publishCharacterCreation(playerSource, selection, character)
	return Volia.UI.Screens.set(playerSource, 'character-creation', {
		characterId = character.id,
		character = getCharacterCreationModel(
			character,
			selection.appearanceDraft ~= nil and selection.appearanceDraft.values or nil,
			selection.previewGender
		),
		mode = selection.phase == selectionPhase.CREATING and 'create' or 'edit',
		hasClothing = character.hasClothing == true,
	})
end

---@param playerSource number
---@param connection VoliaPlayerConnectionResponse
---@return boolean
local function publishCharacterSelection(playerSource, connection)
	local selection = selectionSessions[tostring(playerSource)]
	if selection == nil then
		return false
	end

	if selection.phase == selectionPhase.SELECTING then Ownership.releaseCharacters(playerSource) end
	return Volia.UI.Screens.set(playerSource, 'character-selection', {
		characters = getSelectionCharacters(connection,playerSource),
		selectedCharacterId = selection.selectedCharacterId,
		previewRequestId = selection.previewRequestId,
		previewPending = selection.previewPending == true,
		previewError = selection.previewError == true,
	})
end

---@param playerSource number
---@param connection VoliaPlayerConnectionResponse
---@param characterId string
---@param requestId number
---@return boolean
local function finishPreview(selection, ok, message)
	local done = selection.previewDone
	selection.previewDone = nil
	if done then
		done({ ok = ok, error = message })
	end
end

local function requestCharacterPreview(playerSource, connection, characterId, requestId, done)
	local playerKey = tostring(playerSource)
	local selection = selectionSessions[playerKey]
	if selection == nil or selection.phase ~= selectionPhase.SELECTING or selection.previewPending then
		return false
	end

	selection.previewRequestId = requestId
	selection.previewDone = done
	selection.previewPending = true
	selection.confirmedSpawnPosition = nil
	selection.confirmationPending = nil
	selection.previewError = false
	selection.appearanceDraft = nil
	selection.previewGender = nil
	-- Trusted creation/restore flows can start a preview directly. Every actual
	-- preview starts the same cooldown used by user navigation.
	Volia.Cooldowns.clear('character-selection:preview', playerSource)
	Volia.Cooldowns.try('character-selection:preview', previewRequestIntervalMilliseconds, playerSource)
	local previousCharacterId = selection.selectedCharacterId
	selection.selectedCharacterId = characterId
	if not publishCharacterSelection(playerSource, connection) then
		selection.selectedCharacterId=previousCharacterId
		selection.previewPending=false
		selection.previewError=true
		selection.previewDone=nil
		return false
	end

	if not selectCharacter(playerSource, connection, characterId, requestId) then
		selection.selectedCharacterId = previousCharacterId
		selection.previewPending = false
		selection.previewError = true
		selection.previewDone=nil
		publishCharacterSelection(playerSource, connection)
		return false
	end

	SetTimeout(30000, function()
		local currentSelection = selectionSessions[playerKey]
		local currentConnection = PlayerConnection.get(playerSource)
		if
			currentSelection ~= selection
			or currentConnection == nil
			or currentSelection.previewRequestId ~= requestId
			or not currentSelection.previewPending
		then
			return
		end

		currentSelection.previewPending = false
		currentSelection.previewError = true
		finishPreview(
			currentSelection,
			false,
			'Час підготовки персонажа вичерпано. Повторіть вибір.'
		)
		Volia.Logger.warn(
			('Не завершився спавн персонажа %s гравця %s після вибору.'):format(
				tostring(characterId),
				playerKey
			)
		)
		publishCharacterSelection(playerSource, currentConnection)
	end)
	return true
end

---@param playerSource number
---@return boolean
local function resetCharacterSelection(playerSource)
	if not Volia.UI.Screens.prepare(playerSource, 'character-selection') then
		return false
	end

	selectionSessions[tostring(playerSource)] = {
		phase = selectionPhase.SELECTING,
		selectedCharacterId = nil,
		previewPending = false,
		previewError = false,
	}
	State.setSelectedCharacterId(playerSource, nil)
	Ownership.releaseCharacters(playerSource)
	TriggerEvent('volia:player:character:chat-context', playerSource, nil)
	Volia.UI.Screens.set(playerSource, nil)
	return Volia.Player.CharacterVisualState.clearCharacterVisuals(playerSource)
end

---@param playerSource number
---@param connection VoliaPlayerConnectionResponse
---@return boolean
local function startCharacterSelection(playerSource, connection)
	if not resetCharacterSelection(playerSource) then
		return false
	end
	local firstCharacter
	for _,character in ipairs(connection.characters) do
		if Ownership.isCharacterAvailable(playerSource,character.id) then firstCharacter=character;break end
	end
	if type(firstCharacter) == 'table' and type(firstCharacter.id) == 'string' then
		if not requestCharacterPreview(playerSource, connection, firstCharacter.id, 0) then
			return false
		end
	else
		return publishCharacterSelection(playerSource, connection)
	end

	return true
end

function Selection.open(playerSource)
	local connection = PlayerConnection.get(playerSource)
	if connection == nil then
		return false
	end
	local screen = Volia.UI.Screens.get(playerSource)
	local persistence = Volia.Player.CharacterStatePersistence
	if screen and screen.id == 'game' and State.getSelectedCharacterId(playerSource) ~= nil and persistence.sessionId(playerSource) ~= nil then
		-- Capture the shared-world state before prepare() moves the character to a private preview bucket.
		if not persistence.suspend(playerSource) then return false end
	end
	return startCharacterSelection(playerSource, connection)
end

Volia.UI.Requests.register('character-selection-return', function(playerSource, _, done)
	local screen = Volia.UI.Screens.get(playerSource)
	if not screen or screen.id ~= 'game' or State.getSelectedCharacterId(playerSource) == nil then
		return done({ok=false,error='Повернення до вибору персонажа доступне лише під час гри.'})
	end
	if not Volia.Cooldowns.try('character:selection-return', 2000, playerSource) then
		return done({ok=false,error='Зачекайте перед повторним поверненням до вибору персонажа.'})
	end
	if not Selection.open(playerSource) then
		-- A rejected page transition must not leave the still-playing character outside persistence.
		local current = Volia.UI.Screens.get(playerSource)
		local id = State.getSelectedCharacterId(playerSource)
		if current and current.id == 'game' and id then TriggerEvent('volia:player:character:playing', playerSource, id) end
		return done({ok=false,error='Не вдалося відкрити вибір персонажа. Спробуйте ще раз.'})
	end
	done({ok=true})
end)

---@param playerSource number
---@param characterId string
---@param expectedScreenId string|nil
---@return boolean
function Selection.resume(playerSource, characterId, expectedScreenId)
	if not Volia.Player.TwoFactor.isAllowed(playerSource) then return false end
	local screen = Volia.UI.Screens.get(playerSource)
	local isExpectedScreen = expectedScreenId == nil and (screen == nil or (type(screen) == 'table' and screen.id == 'game'))
		or (type(expectedScreenId) == 'string' and expectedScreenId ~= '' and type(screen) == 'table' and screen.id == expectedScreenId)
	if
		type(characterId) ~= 'string'
		or characterId == ''
		or not isExpectedScreen
		or not Dimension.isPrivate(playerSource)
		or State.getSelectedCharacterId(playerSource) ~= characterId
	then
		return false
	end
	local connection = PlayerConnection.get(playerSource)
	local character = connection ~= nil and findCharacter(connection, characterId) or nil
	local appearance = getCharacterAppearance()
	if character == nil or tonumber(character.status) ~= 2 or not Ownership.claimCharacter(playerSource,characterId)
		or appearance == nil or not appearance.apply(playerSource, character) then
		return false
	end
	if not Volia.UI.Screens.set(playerSource, 'game', {}) then
		return false
	end
	TriggerEvent('volia:player:character:playing', playerSource, characterId)
	return true
end

function Selection.reset(playerSource)
	return resetCharacterSelection(playerSource)
end

function Selection.refresh(normalizedPlayerSource)
	local response = PlayerConnection.get(normalizedPlayerSource)
	if response == nil then
		return false
	end
	local success = true

	local selectedCharacterId = State.getSelectedCharacterId(normalizedPlayerSource)
	local selectedCharacter = selectedCharacterId ~= nil and findCharacter(response, selectedCharacterId) or nil
	selectedCharacter = selectedCharacter or response.characters[1]
	if selectedCharacter and not Ownership.isCharacterAvailable(normalizedPlayerSource,selectedCharacter.id) then
		selectedCharacter=nil
		for _,character in ipairs(response.characters) do
			if Ownership.isCharacterAvailable(normalizedPlayerSource,character.id) then selectedCharacter=character;break end
		end
	end
	local selection = selectionSessions[tostring(normalizedPlayerSource)]
	if type(selectedCharacter) == 'table' then
		if selection ~= nil then
			success = requestCharacterPreview(normalizedPlayerSource, response, selectedCharacter.id, (selection.previewRequestId or -1) + 1)
		else
			success = selectCharacter(normalizedPlayerSource, response, selectedCharacter.id)
		end
	else
		success = true
	end
	if success and selection ~= nil and type(selectedCharacter) ~= 'table' then
		success = publishCharacterSelection(normalizedPlayerSource, response)
	end
	return success
end

Volia.UI.Requests.register('character-selection-preview', function(playerSource, data, done)
	local characterId, requestId = data.characterId, data.requestId
	local connection = PlayerConnection.get(playerSource)
	local selection = selectionSessions[tostring(playerSource)]
	if
		type(characterId) ~= 'string'
		or type(requestId) ~= 'number'
		or requestId < 1
		or requestId > 2147483647
		or requestId % 1 ~= 0
		or connection == nil
		or selection == nil
		or selection.phase ~= selectionPhase.SELECTING
	then
		return done({ ok = false, error = 'Не вдалося вибрати персонажа. Спробуйте ще раз.' })
	end

	local expectedRequestId = (selection.previewRequestId or 0) + 1
	if requestId ~= expectedRequestId then
		return done({ ok = false, error = 'Не вдалося вибрати персонажа. Спробуйте ще раз.' })
	end
	if selection.previewPending then
		return done({ ok = false, error = 'Не вдалося вибрати персонажа. Спробуйте ще раз.' })
	end

	if Volia.Cooldowns.remaining('character-selection:preview', playerSource) > 0 then
		selection.previewRequestId = requestId
		selection.previewPending = false
		selection.previewError = true
		publishCharacterSelection(playerSource, connection)
		return done({ ok = false, error = 'Не вдалося вибрати персонажа. Спробуйте ще раз.' })
	end

	if findCharacter(connection, characterId) == nil then
		logSelectionRejection(playerSource, selection, 'preview', 'персонажа не знайдено')
		selection.previewRequestId = requestId
		selection.previewPending = false
		selection.previewError = true
		publishCharacterSelection(playerSource, connection)
		return done({ ok = false, error = 'Не вдалося вибрати персонажа. Спробуйте ще раз.' })
	end

	if not requestCharacterPreview(playerSource, connection, characterId, requestId, done) then
		done({ ok = false, error = 'Не вдалося підготувати перегляд персонажа.' })
	end
end)

RegisterNetEvent('volia:player:character:preview-ready', function(characterId, requestId, target)
	local playerSource = source
	local connection = PlayerConnection.get(playerSource)
	local selection = selectionSessions[tostring(playerSource)]
	if
		type(characterId) ~= 'string'
		or type(requestId) ~= 'number'
		or connection == nil
		or selection == nil
		or selection.phase ~= selectionPhase.SELECTING
		or not selection.previewPending
		or selection.previewRequestId ~= requestId
		or selection.selectedCharacterId ~= characterId
	then
		return
	end
	local character = findCharacter(connection, characterId)
	local saved = character ~= nil
			and { x = tonumber(character.positionX), y = tonumber(character.positionY), z = tonumber(character.positionZ) }
		or nil
	if not Volia.Player.SpawnPosition.validate(saved, target) then
		logSelectionRejection(playerSource, selection, 'preview-ready', 'недопустима ціль стабілізації спавну')
		return
	end
	if selection.confirmationPending == requestId then
		return
	end
	selection.confirmationPending = requestId
	local attempts = 0
	local function confirm()
		if
			selectionSessions[tostring(playerSource)] ~= selection
			or not selection.previewPending
			or selection.phase ~= selectionPhase.SELECTING
			or selection.previewRequestId ~= requestId
			or selection.selectedCharacterId ~= characterId
		then
			return
		end
		local valid, position = isPlayerAtCharacterPosition(playerSource, character, target)
		if valid then
			selection.confirmedSpawnPosition = position
			selection.confirmationPending = nil
			selection.previewPending = false
			selection.previewError = false
			finishPreview(selection, true)
			Volia.Logger.debug(
				('Персонаж %s готовий до перегляду для гравця %s.'):format(characterId, tostring(playerSource))
			)
			publishCharacterSelection(playerSource, connection)
			return
		end
		attempts = attempts + 1
		if attempts < 30 then
			SetTimeout(100, confirm)
			return
		end
		selection.confirmationPending = nil
		selection.previewPending = false
		selection.previewError = true
		finishPreview(
			selection,
			false,
			'Не вдалося підтвердити позицію персонажа. Повторіть вибір.'
		)
		logSelectionRejection(
			playerSource,
			selection,
			'preview-ready',
			'позиція спавну не синхронізувалася із сервером'
		)
		publishCharacterSelection(playerSource, connection)
	end
	confirm()
end)

RegisterNetEvent('volia:player:character:preview-failed', function(characterId, requestId)
	local playerSource = source
	local connection = PlayerConnection.get(playerSource)
	local selection = selectionSessions[tostring(playerSource)]
	if
		type(characterId) ~= 'string'
		or type(requestId) ~= 'number'
		or connection == nil
		or selection == nil
		or selection.phase ~= selectionPhase.SELECTING
		or not selection.previewPending
		or selection.previewRequestId ~= requestId
		or selection.selectedCharacterId ~= characterId
	then
		return
	end

	selection.previewPending = false
	selection.previewError = true
	finishPreview(selection, false, 'Не вдалося завантажити персонажа. Повторіть вибір.')
	logSelectionRejection(playerSource, selection, 'preview', 'клієнт повідомив про невдалий спавн')
	publishCharacterSelection(playerSource, connection)
end)

Volia.UI.Requests.register('character-selection-play', function(playerSource, data, done)
	local characterId = data.characterId
	local connection = PlayerConnection.get(playerSource)
	local selection = selectionSessions[tostring(playerSource)]
	if not Volia.Player.TwoFactor.isAllowed(playerSource) then
		return done({ok=false, error='Потрібне підтвердження двофакторної автентифікації.'})
	end
	local function rejectPlay(reason, refreshSelection)
		done({ ok = false, error = reason })
		if connection == nil or selection == nil then
			return
		end
		logSelectionRejection(playerSource, selection, 'play', reason)
		if refreshSelection and selection.phase == selectionPhase.SELECTING then
			publishCharacterSelection(playerSource, connection)
		end
	end

	if
		type(characterId) ~= 'string'
		or connection == nil
		or selection == nil
		or selection.phase ~= selectionPhase.SELECTING
		or selection.previewPending
		or selection.previewError
		or selection.selectedCharacterId ~= characterId
	then
		rejectPlay('запит не відповідає активному вибору персонажа', false)
		return
	end
	if not allowSelectionRequest(playerSource, 'play', selectionTransitionIntervalMilliseconds) then
		rejectPlay('запит надійшов надто швидко', true)
		return
	end

	local character = findCharacter(connection, characterId)
	if character == nil then
		rejectPlay('персонажа не знайдено', true)
		return
	end
	if tonumber(character.status) ~= 2 then
		rejectPlay('персонаж ще не готовий до гри', true)
		return
	end
	if
		selection.confirmedSpawnPosition == nil or not isPlayerAtCharacterPosition(playerSource, character, selection.confirmedSpawnPosition)
	then
		selection.previewError = true
		publishCharacterSelection(playerSource, connection)
		rejectPlay('Спавн не підтверджений сервером. Повторіть вибір персонажа.', false)
		return
	end
	if not Ownership.claimCharacter(playerSource,characterId) then
		rejectPlay(Ownership.characterInUseMessage,true)
		return
	end
	if not transitionSelectionPhase(selection, selectionPhase.SELECTING, selectionPhase.ENTERING_GAME) then
		rejectPlay('Стан вибору персонажа змінився.', false)
		return
	end

	if not Volia.UI.Screens.set(playerSource, 'game', {}) then
		transitionSelectionPhase(selection, selectionPhase.ENTERING_GAME, selectionPhase.SELECTING)
		Ownership.releaseCharacter(playerSource,characterId)
		rejectPlay('не вдалося відкрити ігровий екран', true)
		return
	end
	selectionSessions[tostring(playerSource)] = nil
	TriggerEvent('volia:player:character:playing', playerSource, characterId)
	done({ ok = true })
	Volia.Logger.debug(('Гравець %s увійшов у гру персонажем %s.'):format(tostring(playerSource), characterId))
end)

local function setSelectionAction(playerSource, characterId, action, requestedGender, useSavedGender, done)
	done = done or function() end
	local connection = PlayerConnection.get(playerSource)
	local selection = selectionSessions[tostring(playerSource)]
	if connection == nil or selection == nil then
		return done({ ok = false, error = 'Сесія вибору персонажа недоступна.' })
	end

	local function rejectAction(reason, refreshSelection)
		done({ ok = false, error = reason })
		logSelectionRejection(playerSource, selection, 'selection-action', reason)
		if refreshSelection ~= false and selection.phase == selectionPhase.SELECTING then
			publishCharacterSelection(playerSource, connection)
		end
	end

	if selection.phase ~= selectionPhase.SELECTING then
		rejectAction('перехід дозволений лише зі сторінки вибору персонажа', false)
		return
	end
	if action == selectionPhase.CREATING and (type(requestedGender) ~= 'number' or (requestedGender ~= 1 and requestedGender ~= 2)) then
		rejectAction('для створення потрібно обрати стать персонажа')
		return
	end
	if not allowSelectionRequest(playerSource, 'transition', selectionTransitionIntervalMilliseconds) then
		rejectAction('запит надійшов надто швидко')
		return
	end

	if selection.previewPending or selection.previewError then
		rejectAction('персонаж ще не готовий до вибору')
		return
	end
	if characterId == nil and action == selectionPhase.CREATING then
		characterId=selection.selectedCharacterId
	end
	if characterId ~= nil and selection.selectedCharacterId ~= characterId then
		rejectAction('запитаний персонаж не є вибраним')
		return
	end

	local selectedCharacter
	if characterId ~= nil then
		selectedCharacter = findCharacter(connection, characterId)
		if selectedCharacter == nil then
			rejectAction('персонажа не знайдено')
			return
		end
		local status = tonumber(selectedCharacter.status)
		if action == selectionPhase.CREATING and status ~= 1 then
			rejectAction('персонаж не очікує створення')
			return
		end
		if action == selectionPhase.EDITING and status ~= 2 then
			rejectAction('персонаж не доступний для редагування')
			return
		end
	end
	if action == selectionPhase.CREATING and selectedCharacter == nil then
		rejectAction('не знайдено незавершеного персонажа')
		return
	end

	if not Ownership.claimCharacter(playerSource,characterId) then return rejectAction(Ownership.characterInUseMessage) end
	if not transitionSelectionPhase(selection, selectionPhase.SELECTING, action) then
		return done({ ok = false, error = 'Стан персонажа змінився.' })
	end
	if selectedCharacter ~= nil and (action == selectionPhase.CREATING or action == selectionPhase.EDITING) then
		if selection.creationPersistence == nil or selection.creationPersistence.character.id ~= selectedCharacter.id then
			selection.creationPersistence = CreationPersistence.new(playerSource, connection.userId, selectedCharacter)
		end
		local function openEditor(error)
			if selectionSessions[tostring(playerSource)] ~= selection or selection.phase ~= action then
				return done({ ok = false, error = 'Сесія редактора змінилася.' })
			end
			if error ~= nil then
				transitionSelectionPhase(selection, action, selectionPhase.SELECTING)
				publishCharacterSelection(playerSource, connection)
				return done({ ok = false, error = 'Не вдалося відкрити редактор персонажа.' })
			end
			selection.previewGender = action == selectionPhase.CREATING and requestedGender or nil
			local draftGender = action == selectionPhase.CREATING and requestedGender or tonumber(selectedCharacter.gender)
			if selection.appearanceDraft == nil or selection.appearanceDraft.gender ~= draftGender then
				selection.appearanceDraft = { gender = draftGender, values = {} }
			end
			local previewCharacter = getCharacterCreationModel(selectedCharacter, selection.appearanceDraft.values, selection.previewGender)
			local appearance = getCharacterAppearance()
			if previewCharacter == nil or appearance == nil or not appearance.apply(playerSource, previewCharacter) then
				selection.previewGender = nil
				transitionSelectionPhase(selection, action, selectionPhase.SELECTING)
				publishCharacterSelection(playerSource, connection)
				return done({ ok = false, error = 'Не вдалося відкрити редактор персонажа.' })
			end
			if not publishCharacterCreation(playerSource, selection, selectedCharacter) then
				transitionSelectionPhase(selection, action, selectionPhase.SELECTING)
				selection.previewGender = nil
				publishCharacterSelection(playerSource, connection)
				return done({ ok = false, error = 'Не вдалося відкрити редактор персонажа.' })
			end
			done({ ok = true })
			Volia.Logger.debug(
				('Відкрито редактор зовнішності персонажа %s гравця %s.'):format(
					tostring(selectedCharacter.id),
					tostring(playerSource)
				)
			)
		end
		CreationPersistence.flush(selection.creationPersistence, function(error)
			if selectionSessions[tostring(playerSource)] ~= selection or selection.phase ~= action then
				return done({ ok = false, error = 'Сесія редактора змінилася.' })
			end
			if error ~= nil then
				openEditor(error)
				return
			end
			local requiredStatus = action == selectionPhase.CREATING and 1 or 2
			if tonumber(selectedCharacter.status) ~= requiredStatus then
				transitionSelectionPhase(selection, action, selectionPhase.SELECTING)
				publishCharacterSelection(playerSource, connection)
				return done({ ok = false, error = 'Не вдалося відкрити редактор персонажа.' })
			end
			if useSavedGender then
				requestedGender = tonumber(selectedCharacter.gender)
			end
			if action == selectionPhase.CREATING and tonumber(selectedCharacter.gender) ~= requestedGender then
				CreationPersistence.changeGender(selection.creationPersistence, requestedGender, openEditor)
			else
				openEditor(nil)
			end
		end)
		return
	end
	local published = publishCharacterSelection(playerSource, connection)
	done({ ok = published == true, error = published ~= true and 'Не вдалося оновити вибір персонажа.' or nil })
end

Volia.UI.Requests.register('character-selection-create', function(playerSource, data, done)
	setSelectionAction(playerSource, data.characterId, selectionPhase.CREATING, data.gender, false, done)
end)

AddEventHandler(PlayerConnection.CharacterUpdatedEvent,function(playerSource)
	local selection=selectionSessions[tostring(playerSource)]
	local connection=PlayerConnection.get(playerSource)
	if selection and selection.phase==selectionPhase.SELECTING and connection then publishCharacterSelection(playerSource,connection) end
end)
AddEventHandler(Ownership.ChangedEvent,function(characterId,ownerPlayer)
	for playerKey,selection in pairs(selectionSessions) do
		local player=tonumber(playerKey)
		local connection=PlayerConnection.get(player)
		if player~=ownerPlayer and selection.phase==selectionPhase.SELECTING and connection and findCharacter(connection,characterId) then
			publishCharacterSelection(player,connection)
		end
	end
end)
Volia.UI.Requests.register('character-selection-continue', function(playerSource, data, done)
	local connection = PlayerConnection.get(playerSource)
	local character = connection and findCharacter(connection, data.characterId) or nil
	setSelectionAction(playerSource, data.characterId, selectionPhase.CREATING, character and tonumber(character.gender) or nil, true, done)
end)
Volia.UI.Requests.register('character-selection-edit', function(playerSource, data, done)
	if type(data.characterId) ~= 'string' then
		return done({ ok = false, error = 'Некоректний персонаж.' })
	end
	setSelectionAction(playerSource, data.characterId, selectionPhase.EDITING, nil, false, done)
end)

RegisterNetEvent('volia:player:character-creation:appearance', function(values, requestId)
	if type(requestId) ~= 'number' or requestId ~= requestId or requestId < 1 or requestId > 9007199254740991 or requestId % 1 ~= 0 then
		return
	end
	local playerSource = source
	local connection = PlayerConnection.get(playerSource)
	local selection = selectionSessions[tostring(playerSource)]
	if
		connection == nil
		or selection == nil
		or (selection.phase ~= selectionPhase.CREATING and selection.phase ~= selectionPhase.EDITING)
		or selection.selectedCharacterId == nil
	then
		return
	end
	if selection.finishing then
		return
	end
	local character = findCharacter(connection, selection.selectedCharacterId)
	if character == nil then
		return
	end
	if not allowAppearanceUpdate(playerSource) then
		return
	end
	local appearance = getCharacterAppearance()
	if
		appearance ~= nil
		and appearance.setFields(
			playerSource,
			values,
			selection.previewGender or character.gender,
			requestId,
			selection.phase == selectionPhase.CREATING
		)
	then
		local draftGender = selection.previewGender or tonumber(character.gender)
		if selection.appearanceDraft == nil or selection.appearanceDraft.gender ~= draftGender then
			selection.appearanceDraft = { gender = draftGender, values = {} }
		end
		for field, value in pairs(values) do
			selection.appearanceDraft.values[field] = value
		end
		CreationPersistence.save(selection.creationPersistence, draftGender, selection.appearanceDraft.values)
	else
		logSelectionRejection(playerSource, selection, 'appearance', 'поле, значення або стать несумісні')
	end
end)

Volia.UI.Requests.register('character-creation-complete', function(playerSource, data, done, operation)
	local firstName, lastName, dateOfBirth, values, starterOutfitCode =
		data.firstName, data.lastName, data.dateOfBirth, data.values, data.starterOutfitCode
	local selection = selectionSessions[tostring(playerSource)]
	local connection = PlayerConnection.get(playerSource)
	local function result(ok, message)
		done({ ok = ok, error = message })
	end
	if
		selection == nil
		or connection == nil
		or selection.creationPersistence == nil
		or selection.finishing
		or (selection.phase ~= selectionPhase.CREATING and selection.phase ~= selectionPhase.EDITING)
	then
		result(false, 'Редактор персонажа недоступний.')
		return
	end
	if type(firstName) ~= 'string' or type(lastName) ~= 'string' or #firstName > 256 or #lastName > 256 then
		result(false, 'Некоректне ім’я або прізвище.')
		return
	end
	if type(dateOfBirth) ~= 'string' or not dateOfBirth:match('^%d%d%d%d%-%d%d%-%d%d$') then
		result(false, 'Некоректна дата народження.')
		return
	end
	local entry = selection.creationPersistence
	local gender = selection.previewGender or entry.character.gender
	if
		type(values) ~= 'table'
		or not getCharacterAppearance().setFields(playerSource, values, gender, nil, selection.phase == selectionPhase.CREATING)
	then
		result(false, 'Некоректні параметри зовнішності.')
		return
	end
	selection.appearanceDraft = selection.appearanceDraft or { gender = gender, values = {} }
	for field, value in pairs(values) do
		selection.appearanceDraft.values[field] = value
	end
	selection.finishing = true
	CreationPersistence.complete(
		entry,
		selection.previewGender or entry.character.gender,
		selection.appearanceDraft ~= nil and selection.appearanceDraft.values or nil,
		firstName,
		lastName,
		dateOfBirth,
		function(error)
			if selectionSessions[tostring(playerSource)] ~= selection then
				return result(error == nil, error and 'Не вдалося зберегти персонажа.' or nil)
			end
			selection.finishing = false
			if error ~= nil then
				result(
					false,
					ServiceClient.Core.Client.getErrorMessage(
						error,
						'Не вдалося зберегти персонажа. Спробуйте ще раз.'
					)
				)
				return
			end
			local previousPhase = selection.phase
			transitionSelectionPhase(selection, previousPhase, selectionPhase.SELECTING)
			selection.appearanceDraft = nil
			selection.previewGender = nil
			-- Completing the editor can replace the ped and its position. The old
			-- confirmation belongs to the preview before editing, not this spawn.
			local previewRequestId = (selection.previewRequestId or 0) + 1
			if not requestCharacterPreview(playerSource, connection, entry.character.id, previewRequestId) then
				selection.previewError = true
				publishCharacterSelection(playerSource, connection)
			end
			result(true)
		end,
		starterOutfitCode,
		operation.id
	)
end)

AddEventHandler('playerDropped', function()
	local key = tostring(source)
	local selection = selectionSessions[key]
	if selection ~= nil and selection.creationPersistence ~= nil then
		CreationPersistence.close(selection.creationPersistence)
	end
	selectionSessions[key] = nil
	characterLensRefreshGenerations[key] = nil
end)
