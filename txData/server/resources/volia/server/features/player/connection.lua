Volia = Volia or {}
Volia.Player = Volia.Player or {}

local ServiceClient = Volia.ServiceClient
local State = Volia.Player.State
local Dimension = Volia.Player.Dimension
local PlayerConnection = ServiceClient.Server.PlayerConnection or {}
local connections = {}
local pendingConnections = {}
local characterLensRefreshGenerations = {}
local selectionSessions = {}
local CreationPersistence = Volia.Player.CharacterCreationPersistence
local connectionUpdatedEvent = 'volia:player:connection:updated'
PlayerConnection.UpdatedEvent = connectionUpdatedEvent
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
local function allowSelectionRequest(selection, requestName, intervalMilliseconds)
	local now = GetGameTimer()
	selection.requestTimestamps = selection.requestTimestamps or {}
	local lastRequestAt = selection.requestTimestamps[requestName]
	if lastRequestAt ~= nil and now >= lastRequestAt and now - lastRequestAt < intervalMilliseconds then
		return false
	end
	selection.requestTimestamps[requestName] = now
	return true
end

local function transitionSelectionPhase(selection, expectedPhase, nextPhase)
	if selection.phase ~= expectedPhase
		or selectionPhaseTransitions[expectedPhase] == nil
		or selectionPhaseTransitions[expectedPhase][nextPhase] ~= true then
		return false
	end
	selection.phase = nextPhase
	return true
end

local function allowAppearanceUpdate(selection)
	local now = GetGameTimer()
	local rate = selection.appearanceUpdateRate
	if rate == nil or now < rate.updatedAt then
		rate = { tokens = appearanceUpdateBurst, updatedAt = now }
		selection.appearanceUpdateRate = rate
	else
		local elapsedMilliseconds = now - rate.updatedAt
		rate.tokens = math.min(
			appearanceUpdateBurst,
			rate.tokens + elapsedMilliseconds * appearanceUpdateRatePerSecond / 1000)
		rate.updatedAt = now
	end

	if rate.tokens < 1 then return false end
	rate.tokens = rate.tokens - 1
	return true
end

local function logSelectionRejection(playerSource, selection, action, reason)
	local now = GetGameTimer()
	selection.rejectionLogTimestamps = selection.rejectionLogTimestamps or {}
	local lastLoggedAt = selection.rejectionLogTimestamps[action]
	if lastLoggedAt ~= nil and now >= lastLoggedAt
		and now - lastLoggedAt < rejectedSelectionLogIntervalMilliseconds then
		return
	end
	selection.rejectionLogTimestamps[action] = now
	Volia.Logger.warn(('Відхилено запит %s для гравця %s: %s.'):format(
		action, tostring(playerSource), reason))
end

---@class VoliaPlayerIdentifiers
---@field fivem string|nil
---@field license string|nil
---@field license2 string|nil
---@field discord string|nil

---@class VoliaCharacterConnectionResponse
---@field id string
---@field settings table

---@class VoliaPlayerConnectionResponse
---@field userId string
---@field fiveM string
---@field license string
---@field discord string
---@field settings table
---@field characters VoliaCharacterConnectionResponse[]

---@param playerSource number
---@return VoliaPlayerIdentifiers
local function readIdentifiers(playerSource)
	local identifiers = {}

	for _, identifier in ipairs(GetPlayerIdentifiers(playerSource)) do
		local identifierType, identifierValue = identifier:match('^([^:]+):(.+)$')
		if identifierType ~= nil and identifierValue ~= nil and identifiers[identifierType] == nil then
			identifiers[identifierType] = identifierValue
		end
	end

	return identifiers
end

---@param identifiers VoliaPlayerIdentifiers
---@return string|nil
local function getLicense(identifiers)
	return identifiers.license2 or identifiers.license
end

---@param identifiers VoliaPlayerIdentifiers
---@return boolean
local function hasRequiredIdentifiers(identifiers)
	local license = getLicense(identifiers)
	return type(identifiers.fivem) == 'string'
		and identifiers.fivem ~= ''
		and type(license) == 'string'
		and license ~= ''
		and type(identifiers.discord) == 'string'
		and identifiers.discord ~= ''
end

---@param characters any
---@return boolean
local function haveCharacterSettings(characters)
	if type(characters) ~= 'table' then return false end
	for _, character in ipairs(characters) do
		if type(character) ~= 'table' or type(character.settings) ~= 'table' then
			return false
		end
	end
	return true
end

---@param identifiers VoliaPlayerIdentifiers
---@param callback fun(response: VoliaPlayerConnectionResponse|nil, error: ServiceError|nil)|nil
function PlayerConnection.resolve(identifiers, callback)
	if type(identifiers) ~= 'table' or not hasRequiredIdentifiers(identifiers) then
		local error = ServiceClient.Core.Errors.create(
			'missing_player_identifier',
			'Не вдалося отримати обов’язкові ідентифікатори гравця.',
			nil,
			nil)
		Volia.Logger.warn(error.message)
		if callback ~= nil then callback(nil, error) end
		return false
	end

	return ServiceClient.Core.Client.execute({
		scope = 'server',
		operation = 'server.users.connection',
		path = '/api/fivem/server/users/connection',
		method = 'POST',
		body = {
			fivem = identifiers.fivem,
			license = getLicense(identifiers),
			discord = identifiers.discord,
		},
	}, function(response, connectionError)
		if connectionError == nil and (type(response) ~= 'table'
			or type(response.userId) ~= 'string'
			or type(response.settings) ~= 'table'
			or not haveCharacterSettings(response.characters)) then
			response = nil
			connectionError = ServiceClient.Core.Errors.create(
				'invalid_connection_response', 'Сервіс повернув неповний контекст користувача.', nil, nil)
		end
		if connectionError ~= nil then
			Volia.Logger.warn(('Не вдалося отримати контекст підключення [%s]: %s'):format(
				tostring(connectionError.code), ServiceClient.Core.Errors.describe(connectionError)))
		end
		if callback ~= nil then callback(response, connectionError) end
	end)
end

ServiceClient.Server.PlayerConnection = PlayerConnection

---@param playerSource number|string
---@return VoliaPlayerConnectionResponse|nil
function PlayerConnection.get(playerSource)
	local normalizedPlayerSource = tonumber(playerSource)
	if normalizedPlayerSource == nil then return nil end
	return connections[tostring(normalizedPlayerSource)]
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
	if expiresAt == nil then return end

	local characterId = tostring(character.id)
	local function refreshExpiredLens()
		PlayerConnection.refresh(playerSource, function(success)
			if success
				or characterLensRefreshGenerations[playerKey] ~= generation
				or GetPlayerName(playerSource) == nil
				or tostring(State.get(playerSource, 'player:selectedCharacterId')) ~= characterId then
				return
			end

			Volia.Logger.warn(('Не вдалося оновити колір очей після завершення дії лінзи персонажа %s; повторю спробу.'):format(
				characterId))
			SetTimeout(30000, refreshExpiredLens)
		end)
	end

	local function refreshWhenExpired()
		if characterLensRefreshGenerations[playerKey] ~= generation
			or GetPlayerName(playerSource) == nil
			or tostring(State.get(playerSource, 'player:selectedCharacterId')) ~= characterId then
			return
		end

		local remainingMilliseconds = expiresAt - os.time() * 1000
		if remainingMilliseconds > 0 then
			SetTimeout(math.min(math.ceil(remainingMilliseconds), 2147483647), refreshWhenExpired)
			return
		end

		Volia.Logger.info(('Завершився термін дії лінзи персонажа %s гравця %s; оновлюю колір очей.'):format(
			characterId, playerKey))
		refreshExpiredLens()
	end

	local delay = expiresAt - os.time() * 1000
	if delay <= 0 then return end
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
	if not Dimension.isPrivate(playerSource) then return false end
	local ped = GetPlayerPed(playerSource)
	if ped == nil or ped == 0 or not DoesEntityExist(ped) then return false end
	local current = GetEntityCoords(ped)
	if current == nil then return false end
	local saved = {x = tonumber(character.positionX), y = tonumber(character.positionY), z = tonumber(character.positionZ)}
	local position = {x = current.x, y = current.y, z = current.z}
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
		if not State.setSelectedCharacterId(playerSource, characterId) then return false end
		local appearance = getCharacterAppearance()
		if appearance == nil or not appearance.apply(playerSource, character) then return false end
		if not State.setCharacterSpawnPosition(playerSource, {
			x = character.positionX,
			y = character.positionY,
			z = character.positionZ,
			heading = character.positionHeading,
		}, previewRequestId, previewRequestId ~= nil and characterId or nil) then
			return false
		end
		scheduleLensExpirationRefresh(playerSource, character)
		return true
	end

	Volia.Logger.warn(('Персонаж %s не належить контексту підключення гравця %s.'):format(
		tostring(characterId), tostring(playerSource)))
	return false
end

---@param connection VoliaPlayerConnectionResponse
---@return table[]
local function getSelectionCharacters(connection)
	local characters = {}
	for _, character in ipairs(connection.characters) do
		if type(character) == 'table' and type(character.id) == 'string' then
			local status = tonumber(character.status)
			characters[#characters + 1] = {
				id = character.id,
				itemInstanceId = character.id,
				firstName = character.firstName,
				lastName = character.lastName,
				-- NUI має статус 3 для готового до гри персонажа.
				status = status == 2 and 3 or status,
			}
		end
	end
	return characters
end

local function getCharacterCreationModel(character, appearanceOverrides, previewGender)
	local appearance = getCharacterAppearance()
	return appearance ~= nil
		and appearance.createPreview(character, appearanceOverrides, previewGender)
		or nil
end

local function publishCharacterCreation(playerSource, selection, character)
	return State.setUiScreen(playerSource, 'character-creation', {
		characterId = character.id,
		character = getCharacterCreationModel(
			character,
			selection.appearanceDraft ~= nil and selection.appearanceDraft.values or nil,
			selection.previewGender),
		mode = selection.phase == selectionPhase.CREATING and 'create' or 'edit',
	})
end

---@param playerSource number
---@param connection VoliaPlayerConnectionResponse
---@return boolean
local function publishCharacterSelection(playerSource, connection)
	local selection = selectionSessions[tostring(playerSource)]
	if selection == nil then return false end

	return State.setUiScreen(playerSource, 'character-selection', {
		characters = getSelectionCharacters(connection),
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
local function requestCharacterPreview(playerSource, connection, characterId, requestId)
	local playerKey = tostring(playerSource)
	local selection = selectionSessions[playerKey]
	if selection == nil or selection.phase ~= selectionPhase.SELECTING or selection.previewPending then return false end

	selection.previewRequestId = requestId
	selection.previewPending = true
	selection.confirmedSpawnPosition = nil
	selection.confirmationPending = nil
	selection.previewError = false
	selection.appearanceDraft = nil
	selection.previewGender = nil
	selection.lastPreviewRequestAt = GetGameTimer()
	local previousCharacterId = selection.selectedCharacterId
	selection.selectedCharacterId = characterId
	if not publishCharacterSelection(playerSource, connection) then return false end

	if not selectCharacter(playerSource, connection, characterId, requestId) then
		selection.selectedCharacterId = previousCharacterId
		selection.previewPending = false
		selection.previewError = true
		publishCharacterSelection(playerSource, connection)
		return false
	end

	SetTimeout(30000, function()
		local currentSelection = selectionSessions[playerKey]
		local currentConnection = PlayerConnection.get(playerSource)
		if currentSelection ~= selection
			or currentConnection == nil
			or currentSelection.previewRequestId ~= requestId
			or not currentSelection.previewPending then
			return
		end

		currentSelection.previewPending = false
		currentSelection.previewError = true
		Volia.Logger.warn(('Не завершився спавн персонажа %s гравця %s після вибору.'):format(
			tostring(characterId), playerKey))
		publishCharacterSelection(playerSource, currentConnection)
	end)
	return true
end

---@param playerSource number
---@return boolean
local function resetCharacterSelection(playerSource)
	if Dimension.enterPrivate(playerSource) == nil then return false end

	selectionSessions[tostring(playerSource)] = {
		phase = selectionPhase.SELECTING,
		selectedCharacterId = nil,
		previewPending = false,
		previewError = false,
	}
	State.setSelectedCharacterId(playerSource, nil)
	State.setUiScreen(playerSource, nil)
	return State.clearCharacterVisuals(playerSource)
end

---@param playerSource number
---@param connection VoliaPlayerConnectionResponse
---@return boolean
local function startCharacterSelection(playerSource, connection)
	if not resetCharacterSelection(playerSource) then return false end
	local firstCharacter = connection.characters[1]
	if type(firstCharacter) == 'table' and type(firstCharacter.id) == 'string' then
		if not requestCharacterPreview(playerSource, connection, firstCharacter.id, 0) then return false end
	else
		return publishCharacterSelection(playerSource, connection)
	end

	return true
end

function PlayerConnection.openCharacterSelection(playerSource)
	local connection = PlayerConnection.get(playerSource)
	if connection == nil then return false end
	return startCharacterSelection(playerSource, connection)
end

---@param playerSource number
---@param characterId string
---@param expectedScreenId string|nil
---@return boolean
function PlayerConnection.resumeCharacter(playerSource, characterId, expectedScreenId)
	local screen = State.get(playerSource, 'player:ui:screen')
	local isExpectedScreen = expectedScreenId == nil
		and (screen == nil or (type(screen) == 'table' and screen.id == 'game'))
		or (type(expectedScreenId) == 'string' and expectedScreenId ~= ''
			and type(screen) == 'table' and screen.id == expectedScreenId)
	if type(characterId) ~= 'string' or characterId == ''
		or not isExpectedScreen
		or not Dimension.isPrivate(playerSource)
		or State.getSelectedCharacterId(playerSource) ~= characterId then
		return false
	end
	local connection = PlayerConnection.get(playerSource)
	local character = connection ~= nil and findCharacter(connection, characterId) or nil
	local appearance = getCharacterAppearance()
	if character == nil or tonumber(character.status) ~= 2 or appearance == nil
		or not appearance.apply(playerSource, character) then
		return false
	end
	if not Dimension.enterShared(playerSource) then
		return false
	end
	if not State.setUiScreen(playerSource, 'game', {}) then
		Dimension.enterPrivate(playerSource)
		return false
	end
	TriggerEvent('volia:player:character:playing', playerSource, characterId)
	return true
end

---@param playerSource number
---@param oldPlayerSource number|string
---@return boolean
function PlayerConnection.bind(playerSource, oldPlayerSource)
	local oldKey = tostring(oldPlayerSource)
	local pending = pendingConnections[oldKey]
	if pending == nil or pending.response == nil or GetPlayerName(playerSource) == nil then
		Volia.Logger.error(('Немає підготовленого контексту або активного гравця для прив’язки сесії %s.'):format(
			tostring(playerSource)))
		return false
	end

	local identifiers = readIdentifiers(playerSource)
	if getLicense(identifiers) ~= pending.license then
		pendingConnections[oldKey] = nil
		Volia.Logger.warn(('Ідентифікатор ліцензії гравця %s не відповідає підготовленій сесії.'):format(
			tostring(playerSource)))
		return false
	end

	if not State.setUserId(playerSource, pending.response.userId) then
		return false
	end

	connections[tostring(playerSource)] = pending.response
	pendingConnections[oldKey] = nil
	TriggerEvent(connectionUpdatedEvent, playerSource, pending.response)
	return true
end

---@param playerSource number|string
---@param callback fun(success: boolean, error: ServiceError|nil)|nil
---@return boolean
function PlayerConnection.refresh(playerSource, callback)
	local normalizedPlayerSource = tonumber(playerSource)
	if normalizedPlayerSource == nil or GetPlayerName(normalizedPlayerSource) == nil then
		if callback ~= nil then callback(false, nil) end
		return false
	end

	local identifiers = readIdentifiers(normalizedPlayerSource)
	if not hasRequiredIdentifiers(identifiers) then
		Volia.Logger.warn(('Не вдалося отримати обов’язкові ідентифікатори для оновлення контексту гравця %s.'):format(
			tostring(normalizedPlayerSource)))
		if callback ~= nil then
			callback(false, ServiceClient.Core.Errors.create(
				'missing_player_identifier',
				'Не вдалося отримати обов’язкові ідентифікатори гравця.',
				nil,
				nil))
		end
		return false
	end

	PlayerConnection.resolve(identifiers, function(response, connectionError)
		local success = connectionError == nil
			and type(response) == 'table'
			and type(response.userId) == 'string'
			and type(response.settings) == 'table'
			and haveCharacterSettings(response.characters)
			and GetPlayerName(normalizedPlayerSource) ~= nil

		if success and response ~= nil
			and State.setUserId(normalizedPlayerSource, response.userId) then
			connections[tostring(normalizedPlayerSource)] = response
			TriggerEvent(connectionUpdatedEvent, normalizedPlayerSource, response)
			local selectedCharacterId = State.getSelectedCharacterId(normalizedPlayerSource)
			local selectedCharacter = selectedCharacterId ~= nil
				and findCharacter(response, selectedCharacterId)
				or nil
			selectedCharacter = selectedCharacter or response.characters[1]
			local selection = selectionSessions[tostring(normalizedPlayerSource)]
			if type(selectedCharacter) == 'table' then
				if selection ~= nil then
					success = requestCharacterPreview(
						normalizedPlayerSource,
						response,
						selectedCharacter.id,
						(selection.previewRequestId or -1) + 1)
				else
					success = selectCharacter(normalizedPlayerSource, response, selectedCharacter.id)
				end
			else
				success = true
			end
			if success
				and selection ~= nil
				and type(selectedCharacter) ~= 'table' then
				success = publishCharacterSelection(normalizedPlayerSource, response)
			end
		elseif success then
			success = false
		end

		if callback ~= nil then callback(success, connectionError) end
	end)
	return true
end

AddEventHandler('playerConnecting', function(_, _, deferrals)
	local playerSource = source
	local identifiers = readIdentifiers(playerSource)
	local license = getLicense(identifiers)
	local key = tostring(playerSource)

	deferrals.defer()
	Wait(0)

	if not hasRequiredIdentifiers(identifiers) then
		return deferrals.done(
			'Не вдалося отримати обов’язкові ідентифікатори. Перезапустіть FiveM і повторіть спробу.')
	end

	local pending = { license = license }
	pendingConnections[key] = pending
	SetTimeout(300000, function()
		if pendingConnections[key] == pending then
			pendingConnections[key] = nil
		end
	end)

	PlayerConnection.resolve(identifiers, function(response, connectionError)
		if pendingConnections[key] ~= pending then return end

		if connectionError ~= nil then
			pendingConnections[key] = nil
			return deferrals.done(ServiceClient.Core.Client.getErrorMessage(
				connectionError,
				'Сервер тимчасово недоступний. Спробуйте підключитися пізніше.'))
		end

		pending.response = response
		deferrals.done()
	end)
end)

AddEventHandler('playerJoining', function(oldPlayerSource)
	local playerSource = source
	if not PlayerConnection.bind(playerSource, oldPlayerSource) then
		return DropPlayer(playerSource, 'Не вдалося підготувати ігрову сесію. Спробуйте підключитися повторно.')
	end

	local connection = PlayerConnection.get(playerSource)
	if connection == nil then
		Volia.Logger.error(('Втрачено контекст підключення гравця %s після прив’язки сесії.'):format(
			tostring(playerSource)))
		return DropPlayer(playerSource, 'Не вдалося завантажити персонажа. Спробуйте підключитися повторно.')
	end
	if not startCharacterSelection(playerSource, connection) then
		return DropPlayer(playerSource, 'Не вдалося завантажити персонажа. Спробуйте підключитися повторно.')
	end
end)

RegisterNetEvent('volia:player:character:select', function(characterId, requestId)
	local playerSource = source
	local connection = PlayerConnection.get(playerSource)
	local selection = selectionSessions[tostring(playerSource)]
	if type(characterId) ~= 'string'
		or type(requestId) ~= 'number'
		or requestId < 1
		or requestId > 2147483647
		or requestId % 1 ~= 0
		or connection == nil
		or selection == nil
		or selection.phase ~= selectionPhase.SELECTING then return end

	local expectedRequestId = (selection.previewRequestId or 0) + 1
	if requestId ~= expectedRequestId then return end
	if selection.previewPending then return end

	local now = GetGameTimer()
	if selection.lastPreviewRequestAt ~= nil
		and now >= selection.lastPreviewRequestAt
		and now - selection.lastPreviewRequestAt < previewRequestIntervalMilliseconds then
		selection.previewRequestId = requestId
		selection.previewPending = false
		selection.previewError = true
		publishCharacterSelection(playerSource, connection)
		return
	end
	selection.lastPreviewRequestAt = now

	if findCharacter(connection, characterId) == nil then
		logSelectionRejection(playerSource, selection, 'preview', 'персонажа не знайдено')
		selection.previewRequestId = requestId
		selection.previewPending = false
		selection.previewError = true
		publishCharacterSelection(playerSource, connection)
		return
	end

	requestCharacterPreview(playerSource, connection, characterId, requestId)
end)

RegisterNetEvent('volia:player:character:preview-ready', function(characterId, requestId, target)
	local playerSource = source
	local connection = PlayerConnection.get(playerSource)
	local selection = selectionSessions[tostring(playerSource)]
	if type(characterId) ~= 'string'
		or type(requestId) ~= 'number'
		or connection == nil
		or selection == nil
		or selection.phase ~= selectionPhase.SELECTING
		or not selection.previewPending
		or selection.previewRequestId ~= requestId
		or selection.selectedCharacterId ~= characterId then
		return
	end
	local character = findCharacter(connection, characterId)
	local saved = character ~= nil and {x = tonumber(character.positionX), y = tonumber(character.positionY), z = tonumber(character.positionZ)} or nil
	if not Volia.Player.SpawnPosition.validate(saved, target) then
		logSelectionRejection(playerSource, selection, 'preview-ready', 'недопустима ціль стабілізації спавну')
		return
	end
	if selection.confirmationPending == requestId then return end
	selection.confirmationPending = requestId
	local attempts = 0
	local function confirm()
		if selectionSessions[tostring(playerSource)] ~= selection or not selection.previewPending
			or selection.phase ~= selectionPhase.SELECTING or selection.previewRequestId ~= requestId
			or selection.selectedCharacterId ~= characterId then return end
		local valid, position = isPlayerAtCharacterPosition(playerSource, character, target)
		if valid then
			selection.confirmedSpawnPosition = position
			selection.confirmationPending = nil
			selection.previewPending = false
			selection.previewError = false
			Volia.Logger.info(('Персонаж %s готовий до перегляду для гравця %s.'):format(characterId, tostring(playerSource)))
			publishCharacterSelection(playerSource, connection)
			return
		end
		attempts = attempts + 1
		if attempts < 30 then SetTimeout(100, confirm) return end
		selection.confirmationPending = nil
		selection.previewPending = false
		selection.previewError = true
		logSelectionRejection(playerSource, selection, 'preview-ready', 'позиція спавну не синхронізувалася із сервером')
		publishCharacterSelection(playerSource, connection)
	end
	confirm()
end)

RegisterNetEvent('volia:player:character:preview-failed', function(characterId, requestId)
	local playerSource = source
	local connection = PlayerConnection.get(playerSource)
	local selection = selectionSessions[tostring(playerSource)]
	if type(characterId) ~= 'string'
		or type(requestId) ~= 'number'
		or connection == nil
		or selection == nil
		or selection.phase ~= selectionPhase.SELECTING
		or not selection.previewPending
		or selection.previewRequestId ~= requestId
		or selection.selectedCharacterId ~= characterId then
		return
	end

	selection.previewPending = false
	selection.previewError = true
	logSelectionRejection(playerSource, selection, 'preview', 'клієнт повідомив про невдалий спавн')
	publishCharacterSelection(playerSource, connection)
end)

RegisterNetEvent('volia:player:character:play', function(characterId)
	local playerSource = source
	local connection = PlayerConnection.get(playerSource)
	local selection = selectionSessions[tostring(playerSource)]
	local function rejectPlay(reason, refreshSelection)
		if connection == nil or selection == nil then return end
		logSelectionRejection(playerSource, selection, 'play', reason)
		if refreshSelection and selection.phase == selectionPhase.SELECTING then
			publishCharacterSelection(playerSource, connection)
		end
	end

	if type(characterId) ~= 'string'
		or connection == nil
		or selection == nil
		or selection.phase ~= selectionPhase.SELECTING
		or selection.previewPending
		or selection.previewError
		or selection.selectedCharacterId ~= characterId then
		rejectPlay('запит не відповідає активному вибору персонажа', false)
		return
	end
	if not allowSelectionRequest(selection, 'play', selectionTransitionIntervalMilliseconds) then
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
	if selection.confirmedSpawnPosition == nil
		or not isPlayerAtCharacterPosition(playerSource, character, selection.confirmedSpawnPosition) then
		selection.previewError = true
		publishCharacterSelection(playerSource, connection)
		logSelectionRejection(playerSource, selection, 'play', 'спавн не підтверджений серверною позицією')
		return
	end
	if not transitionSelectionPhase(selection, selectionPhase.SELECTING, selectionPhase.ENTERING_GAME) then return end
	if not Dimension.enterShared(playerSource) then
		transitionSelectionPhase(selection, selectionPhase.ENTERING_GAME, selectionPhase.SELECTING)
		rejectPlay('не вдалося перейти до спільного виміру', true)
		return
	end

	if not State.setUiScreen(playerSource, 'game', {}) then
		Dimension.enterPrivate(playerSource)
		transitionSelectionPhase(selection, selectionPhase.ENTERING_GAME, selectionPhase.SELECTING)
		rejectPlay('не вдалося відкрити ігровий екран', true)
		return
	end
	selectionSessions[tostring(playerSource)] = nil
	TriggerEvent('volia:player:character:playing', playerSource, characterId)
	Volia.Logger.info(('Гравець %s увійшов у гру персонажем %s.'):format(
		tostring(playerSource), characterId))
end)

local function setSelectionAction(playerSource, characterId, action, requestedGender, useSavedGender)
	local connection = PlayerConnection.get(playerSource)
	local selection = selectionSessions[tostring(playerSource)]
	if connection == nil or selection == nil then return end

	local function rejectAction(reason, refreshSelection)
		logSelectionRejection(playerSource, selection, 'selection-action', reason)
		if refreshSelection ~= false and selection.phase == selectionPhase.SELECTING then
			publishCharacterSelection(playerSource, connection)
		end
	end

	if selection.phase ~= selectionPhase.SELECTING then
		rejectAction('перехід дозволений лише зі сторінки вибору персонажа', false)
		return
	end
	if action == selectionPhase.CREATING
		and (type(requestedGender) ~= 'number' or (requestedGender ~= 1 and requestedGender ~= 2)) then
		rejectAction('для створення потрібно обрати стать персонажа')
		return
	end
	if not allowSelectionRequest(selection, 'transition', selectionTransitionIntervalMilliseconds) then
		rejectAction('запит надійшов надто швидко')
		return
	end

	if selection.previewPending or selection.previewError then
		rejectAction('персонаж ще не готовий до вибору')
		return
	end
	if characterId == nil and action == selectionPhase.CREATING then
		for _, character in ipairs(connection.characters) do
			if type(character) == 'table' and tonumber(character.status) == 1 and type(character.id) == 'string' then
				characterId = character.id
				selection.selectedCharacterId = characterId
				break
			end
		end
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

	if not transitionSelectionPhase(selection, selectionPhase.SELECTING, action) then return end
	if selectedCharacter ~= nil and (action == selectionPhase.CREATING or action == selectionPhase.EDITING) then
		if selection.creationPersistence == nil or selection.creationPersistence.character.id ~= selectedCharacter.id then
			selection.creationPersistence = CreationPersistence.new(playerSource, connection.userId, selectedCharacter)
		end
		local function openEditor(error)
			if selectionSessions[tostring(playerSource)] ~= selection or selection.phase ~= action then return end
			if error ~= nil then
				transitionSelectionPhase(selection, action, selectionPhase.SELECTING)
				publishCharacterSelection(playerSource, connection)
				return
			end
			selection.previewGender = action == selectionPhase.CREATING and requestedGender or nil
			local draftGender = action == selectionPhase.CREATING and requestedGender or tonumber(selectedCharacter.gender)
			if selection.appearanceDraft == nil or selection.appearanceDraft.gender ~= draftGender then
				selection.appearanceDraft = { gender = draftGender, values = {} }
			end
			local previewCharacter = getCharacterCreationModel(
				selectedCharacter, selection.appearanceDraft.values, selection.previewGender)
			local appearance = getCharacterAppearance()
			if previewCharacter == nil or appearance == nil or not appearance.apply(playerSource, previewCharacter) then
				selection.previewGender = nil
				transitionSelectionPhase(selection, action, selectionPhase.SELECTING)
				publishCharacterSelection(playerSource, connection)
				return
			end
			if not publishCharacterCreation(playerSource, selection, selectedCharacter) then
				transitionSelectionPhase(selection, action, selectionPhase.SELECTING)
				selection.previewGender = nil
				publishCharacterSelection(playerSource, connection)
				return
			end
			Volia.Logger.info(('Відкрито редактор зовнішності персонажа %s гравця %s.'):format(
				tostring(selectedCharacter.id), tostring(playerSource)))
		end
		CreationPersistence.flush(selection.creationPersistence, function(error)
			if selectionSessions[tostring(playerSource)] ~= selection or selection.phase ~= action then return end
			if error ~= nil then openEditor(error) return end
			local requiredStatus = action == selectionPhase.CREATING and 1 or 2
			if tonumber(selectedCharacter.status) ~= requiredStatus then
				transitionSelectionPhase(selection, action, selectionPhase.SELECTING)
				publishCharacterSelection(playerSource, connection)
				return
			end
			if useSavedGender then requestedGender = tonumber(selectedCharacter.gender) end
			if action == selectionPhase.CREATING and tonumber(selectedCharacter.gender) ~= requestedGender then
				CreationPersistence.changeGender(selection.creationPersistence, requestedGender, openEditor)
			else
				openEditor(nil)
			end
		end)
		return
	end
	publishCharacterSelection(playerSource, connection)
end

RegisterNetEvent('volia:player:character-selection:create', function(gender)
	setSelectionAction(source, nil, selectionPhase.CREATING, gender)
end)

RegisterNetEvent('volia:player:character-selection:continue', function(characterId)
	if type(characterId) == 'string' then
		local connection = PlayerConnection.get(source)
		local character = connection ~= nil and findCharacter(connection, characterId) or nil
		setSelectionAction(source, characterId, selectionPhase.CREATING, character ~= nil and tonumber(character.gender) or nil, true)
	end
end)

RegisterNetEvent('volia:player:character-selection:edit', function(characterId)
	if type(characterId) == 'string' then
		setSelectionAction(source, characterId, selectionPhase.EDITING)
	end
end)

RegisterNetEvent('volia:player:character-creation:back', function()
	local playerSource = source
	local connection = PlayerConnection.get(playerSource)
	local selection = selectionSessions[tostring(playerSource)]
	if connection == nil or selection == nil then return end
	if selection.phase ~= selectionPhase.CREATING and selection.phase ~= selectionPhase.EDITING then
		logSelectionRejection(playerSource, selection, 'back', 'гравець не перебуває у створенні чи редагуванні')
		return
	end
	if not allowSelectionRequest(selection, 'back', selectionTransitionIntervalMilliseconds) then return end
	if selection.finishing then return end
	selection.finishing = true
	CreationPersistence.flush(selection.creationPersistence, function(error)
		selection.finishing = false
		if error ~= nil or selectionSessions[tostring(playerSource)] ~= selection then return end
		local previousPhase = selection.phase
		if not transitionSelectionPhase(selection, previousPhase, selectionPhase.SELECTING) then return end
		publishCharacterSelection(playerSource, connection)
	end)
end)

RegisterNetEvent('volia:player:character-creation:appearance', function(values, requestId)
	if type(requestId) ~= 'number' or requestId ~= requestId
		or requestId < 1 or requestId > 9007199254740991 or requestId % 1 ~= 0 then return end
	local playerSource = source
	local connection = PlayerConnection.get(playerSource)
	local selection = selectionSessions[tostring(playerSource)]
	if connection == nil or selection == nil
		or (selection.phase ~= selectionPhase.CREATING and selection.phase ~= selectionPhase.EDITING)
		or selection.selectedCharacterId == nil then
		return
	end
	if selection.finishing then return end
	local character = findCharacter(connection, selection.selectedCharacterId)
	if character == nil then return end
	if not allowAppearanceUpdate(selection) then return end
	local appearance = getCharacterAppearance()
	if appearance ~= nil and appearance.setFields(
		playerSource,
		values,
		selection.previewGender or character.gender,
		requestId) then
		local draftGender = selection.previewGender or tonumber(character.gender)
		if selection.appearanceDraft == nil or selection.appearanceDraft.gender ~= draftGender then
			selection.appearanceDraft = { gender = draftGender, values = {} }
		end
		for field, value in pairs(values) do selection.appearanceDraft.values[field] = value end
		CreationPersistence.save(selection.creationPersistence, draftGender, selection.appearanceDraft.values)
	else
		logSelectionRejection(playerSource, selection, 'appearance', 'поле, значення або стать несумісні')
	end
end)

RegisterNetEvent('volia:player:character-creation:complete', function(firstName, lastName, dateOfBirth, values, starterOutfitCode)
	local playerSource = source
	local selection = selectionSessions[tostring(playerSource)]
	local connection = PlayerConnection.get(playerSource)
	local function result(ok, message)
		TriggerClientEvent('volia:player:character-creation:complete-result', playerSource, {ok = ok, error = message})
	end
	if selection == nil or connection == nil or selection.creationPersistence == nil or selection.finishing
		or (selection.phase ~= selectionPhase.CREATING and selection.phase ~= selectionPhase.EDITING) then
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
	if type(values) ~= 'table' or not getCharacterAppearance().setFields(playerSource, values, gender) then
		result(false, 'Некоректні параметри зовнішності.')
		return
	end
	selection.appearanceDraft = selection.appearanceDraft or {gender = gender, values = {}}
	for field, value in pairs(values) do selection.appearanceDraft.values[field] = value end
	selection.finishing = true
	CreationPersistence.complete(entry, selection.previewGender or entry.character.gender,
		selection.appearanceDraft ~= nil and selection.appearanceDraft.values or nil, firstName, lastName, dateOfBirth, function(error)
			if selectionSessions[tostring(playerSource)] ~= selection then return end
			selection.finishing = false
			if error ~= nil then result(false, 'Не вдалося зберегти персонажа. Спробуйте ще раз.') return end
			local previousPhase = selection.phase
			transitionSelectionPhase(selection, previousPhase, selectionPhase.SELECTING)
			selection.appearanceDraft = nil
			selection.previewGender = nil
			result(true)
			getCharacterAppearance().apply(playerSource, entry.character)
			publishCharacterSelection(playerSource, connection)
		end, starterOutfitCode)
end)

AddEventHandler('playerDropped', function()
	local playerSource = source
	local selection = selectionSessions[tostring(playerSource)]
	if selection ~= nil and selection.creationPersistence ~= nil then CreationPersistence.close(selection.creationPersistence) end
	connections[tostring(playerSource)] = nil
	pendingConnections[tostring(playerSource)] = nil
	selectionSessions[tostring(playerSource)] = nil
end)

AddEventHandler('onResourceStart', function(resourceName)
	if resourceName ~= GetCurrentResourceName() then return end

	for _, playerSource in ipairs(GetPlayers()) do
		local normalizedPlayerSource = tonumber(playerSource)
		if normalizedPlayerSource ~= nil then
			if not resetCharacterSelection(normalizedPlayerSource) then
				Volia.Logger.error(('Не вдалося скинути стан вибору персонажа гравця %s після перезапуску ресурсу.'):format(
					tostring(normalizedPlayerSource)))
			else
				PlayerConnection.refresh(normalizedPlayerSource, function(success)
					local connection = success and PlayerConnection.get(normalizedPlayerSource) or nil
					if connection == nil then
						Volia.Logger.error(('Не вдалося повернути гравця %s до вибору персонажа після перезапуску ресурсу.'):format(
							tostring(normalizedPlayerSource)))
					end
				end)
			end
		end
	end
end)
