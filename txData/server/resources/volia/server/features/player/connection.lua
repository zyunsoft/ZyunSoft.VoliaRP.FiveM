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
local previewRequestIntervalMilliseconds = 750
local characterSpawnPositionTolerance = 25

---@class VoliaPlayerIdentifiers
---@field fivem string|nil
---@field license string|nil
---@field license2 string|nil
---@field discord string|nil

---@class VoliaPlayerConnectionResponse
---@field userId string
---@field fiveM string
---@field license string
---@field discord string
---@field characters table[]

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
			or type(response.characters) ~= 'table') then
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
---@return boolean
local function isPlayerAtCharacterPosition(playerSource, character)
	if not Dimension.isPrivate(playerSource) then return false end

	local ped = GetPlayerPed(playerSource)
	if ped == nil or ped == 0 or not DoesEntityExist(ped) then return false end

	local x = tonumber(character.positionX)
	local y = tonumber(character.positionY)
	local z = tonumber(character.positionZ)
	if x == nil or y == nil or z == nil then return false end

	local position = GetEntityCoords(ped)
	if position == nil then return false end
	local offsetX = position.x - x
	local offsetY = position.y - y
	local offsetZ = position.z - z
	return offsetX * offsetX + offsetY * offsetY + offsetZ * offsetZ
		<= characterSpawnPositionTolerance * characterSpawnPositionTolerance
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
		if not State.setCharacterVisuals(playerSource, character) then return false end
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

---@param playerSource number
---@param connection VoliaPlayerConnectionResponse
---@return boolean
local function publishCharacterSelection(playerSource, connection)
	local selection = selectionSessions[tostring(playerSource)]
	if selection == nil then return false end

	return State.setUiScreen(playerSource, 'character-selection', {
		characters = getSelectionCharacters(connection),
		selectedCharacterId = selection.selectedCharacterId,
		action = selection.action,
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
	if selection == nil then return false end

	selection.previewRequestId = requestId
	selection.previewPending = true
	selection.previewError = false
	selection.lastPreviewRequestAt = GetGameTimer()
	local previousCharacterId = selection.selectedCharacterId
	selection.selectedCharacterId = characterId
	selection.action = nil
	if not publishCharacterSelection(playerSource, connection) then return false end

	if not selectCharacter(playerSource, connection, characterId, requestId) then
		selection.selectedCharacterId = previousCharacterId
		selection.previewPending = false
		selection.previewError = true
		publishCharacterSelection(playerSource, connection)
		return false
	end

	SetTimeout(20000, function()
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
			and type(response.characters) == 'table'
			and GetPlayerName(normalizedPlayerSource) ~= nil

		if success and response ~= nil
			and State.setUserId(normalizedPlayerSource, response.userId) then
			connections[tostring(normalizedPlayerSource)] = response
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
		or selection == nil then return end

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
		Volia.Logger.warn(('Не вдалося знайти персонажа %s для попереднього перегляду гравцем %s.'):format(
			tostring(characterId), tostring(playerSource)))
		selection.previewRequestId = requestId
		selection.previewPending = false
		selection.previewError = true
		publishCharacterSelection(playerSource, connection)
		return
	end

	requestCharacterPreview(playerSource, connection, characterId, requestId)
end)

RegisterNetEvent('volia:player:character:preview-ready', function(characterId, requestId)
	local playerSource = source
	local connection = PlayerConnection.get(playerSource)
	local selection = selectionSessions[tostring(playerSource)]
	if type(characterId) ~= 'string'
		or type(requestId) ~= 'number'
		or connection == nil
		or selection == nil
		or not selection.previewPending
		or selection.previewRequestId ~= requestId
		or selection.selectedCharacterId ~= characterId then
		return
	end

	selection.previewPending = false
	selection.previewError = false
	Volia.Logger.info(('Персонаж %s готовий до перегляду для гравця %s.'):format(
		characterId, tostring(playerSource)))
	publishCharacterSelection(playerSource, connection)
end)

RegisterNetEvent('volia:player:character:preview-failed', function(characterId, requestId)
	local playerSource = source
	local connection = PlayerConnection.get(playerSource)
	local selection = selectionSessions[tostring(playerSource)]
	if type(characterId) ~= 'string'
		or type(requestId) ~= 'number'
		or connection == nil
		or selection == nil
		or not selection.previewPending
		or selection.previewRequestId ~= requestId
		or selection.selectedCharacterId ~= characterId then
		return
	end

	selection.previewPending = false
	selection.previewError = true
	Volia.Logger.warn(('Не вдалося заспавнити персонажа %s для гравця %s.'):format(
		characterId, tostring(playerSource)))
	publishCharacterSelection(playerSource, connection)
end)

RegisterNetEvent('volia:player:character:play', function(characterId)
	local playerSource = source
	local connection = PlayerConnection.get(playerSource)
	local selection = selectionSessions[tostring(playerSource)]
	if type(characterId) ~= 'string'
		or connection == nil
		or selection == nil
		or selection.previewPending
		or selection.previewError
		or selection.selectedCharacterId ~= characterId then return end

	local character = findCharacter(connection, characterId)
	if character ~= nil then
		if tonumber(character.status) ~= 2 then return end
		if not isPlayerAtCharacterPosition(playerSource, character) then
			selection.previewError = true
			publishCharacterSelection(playerSource, connection)
			Volia.Logger.warn(('Не дозволено активувати персонажа %s гравцю %s: спавн не підтверджений серверною позицією.'):format(
				characterId, tostring(playerSource)))
			return
		end
		if not Dimension.enterShared(playerSource) then return end

		selectionSessions[tostring(playerSource)] = nil
		State.setUiScreen(playerSource, nil)
		Volia.Logger.info(('Гравець %s увійшов у гру персонажем %s.'):format(
			tostring(playerSource), characterId))
	end
end)

local function setSelectionAction(playerSource, characterId, action)
	local connection = PlayerConnection.get(playerSource)
	local selection = selectionSessions[tostring(playerSource)]
	if connection == nil or selection == nil or selection.previewPending or selection.previewError then return end
	if characterId ~= nil and selection.selectedCharacterId ~= characterId then return end

	if characterId ~= nil then
		local selectedCharacter = findCharacter(connection, characterId)
		if selectedCharacter == nil then return end
		local status = tonumber(selectedCharacter.status)
		if action == 'creating' and status ~= 1 then return end
		if action == 'editing' and status ~= 2 then return end
	end

	selection.action = action
	publishCharacterSelection(playerSource, connection)
end

RegisterNetEvent('volia:player:character-selection:create', function()
	setSelectionAction(source, nil, 'creating')
end)

RegisterNetEvent('volia:player:character-selection:continue', function(characterId)
	if type(characterId) == 'string' then
		setSelectionAction(source, characterId, 'creating')
	end
end)

RegisterNetEvent('volia:player:character-selection:edit', function(characterId)
	if type(characterId) == 'string' then
		setSelectionAction(source, characterId, 'editing')
	end
end)

AddEventHandler('playerDropped', function()
	local playerSource = source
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
