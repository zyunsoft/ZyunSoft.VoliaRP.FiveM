local ServiceClient = Volia.ServiceClient
local Events = ServiceClient.Server.Events
local airAlert = Volia.World.AirAlert
local PlayerConnection = ServiceClient.Server.PlayerConnection
local userSettings = Volia.Player.Settings
local currentAlertTypesByLocationName = nil
local locationStateKeyPrefix = airAlert.LocationStateKeyPrefix
local hasReceivedUpdateEvent = false
local initialRequestInProgress = false
local lastInitialRequestFailure = nil
local initialRetryDelayMilliseconds = 5000
local lastPublishedLocationNamesSignature
local userSettingUpdatesInProgress = {}

-- Remove the oversized state bag left by earlier versions of this resource.
GlobalState['volia:worldAirAlert'] = nil

---@param locationName string
---@return string|nil
function airAlert.getAlertType(locationName)
	if currentAlertTypesByLocationName == nil or type(locationName) ~= 'string' then
		return nil
	end

	local normalizedName = locationName:match('^%s*(.-)%s*$')
	if normalizedName == '' then
		return nil
	end

	return currentAlertTypesByLocationName[normalizedName]
end

---@return table[]|nil
function airAlert.getLocations()
	if currentAlertTypesByLocationName == nil then
		return nil
	end

	local locationNames = {}
	for locationName in pairs(currentAlertTypesByLocationName) do
		locationNames[#locationNames + 1] = locationName
	end
	table.sort(locationNames, function(first, second)
		local normalizedFirst = first:lower()
		local normalizedSecond = second:lower()
		if normalizedFirst == normalizedSecond then
			return first < second
		end
		return normalizedFirst < normalizedSecond
	end)

	local locations = {}
	for index, locationName in ipairs(locationNames) do
		locations[index] = {
			name = locationName,
			alertType = currentAlertTypesByLocationName[locationName],
		}
	end
	return locations
end

local function normalizeLocations(locations)
	if type(locations) ~= 'table' then
		return nil, 'Список локацій має бути масивом.'
	end

	local locationCount = 0
	local maximumIndex = 0
	for index in pairs(locations) do
		if type(index) ~= 'number' or index < 1 or index % 1 ~= 0 then
			return nil, 'Список локацій має бути масивом.'
		end

		locationCount = locationCount + 1
		maximumIndex = math.max(maximumIndex, index)
	end

	if locationCount == 0 or maximumIndex ~= locationCount then
		return nil, 'Список локацій порожній або містить пропуски.'
	end

	local alertTypesByLocationName = {}
	local names = {}
	for index = 1, locationCount do
		local location = locations[index]
		if type(location) ~= 'table' then
			return nil, ('Некоректний запис локації №%d.'):format(index)
		end

		local name = type(location.name) == 'string'
			and location.name:match('^%s*(.-)%s*$')
			or nil
		local alertType = location.alertType
		if name == nil or name == '' or names[name] == true
			or #locationStateKeyPrefix + #name > 256
			or type(alertType) ~= 'string'
			or (alertType ~= airAlert.AlertTypes.RED
				and alertType ~= airAlert.AlertTypes.YELLOW
				and alertType ~= airAlert.AlertTypes.NONE) then
			return nil, ('Некоректний запис локації №%d.'):format(index)
		end

		names[name] = true
		alertTypesByLocationName[name] = alertType
	end

	return alertTypesByLocationName
end

local function publishLocationState(alertTypesByLocationName)
	for locationName, alertType in pairs(alertTypesByLocationName) do
		local stateKey = locationStateKeyPrefix .. locationName
		if GlobalState[stateKey] ~= alertType then
			GlobalState[stateKey] = alertType
		end
	end

	if currentAlertTypesByLocationName ~= nil then
		for locationName in pairs(currentAlertTypesByLocationName) do
			if alertTypesByLocationName[locationName] == nil then
				GlobalState[locationStateKeyPrefix .. locationName] = nil
			end
		end
	end

	currentAlertTypesByLocationName = alertTypesByLocationName
end

local function getLocationNames()
	if currentAlertTypesByLocationName == nil then return nil end

	local names = {}
	for locationName in pairs(currentAlertTypesByLocationName) do
		names[#names + 1] = locationName
	end
	table.sort(names, function(first, second)
		local normalizedFirst = first:lower()
		local normalizedSecond = second:lower()
		if normalizedFirst == normalizedSecond then
			return first < second
		end
		return normalizedFirst < normalizedSecond
	end)
	return names
end

local function sendLocationNames(playerSource, locationNames)
	local connection = playerSource ~= -1 and PlayerConnection.get(playerSource) or nil
	TriggerClientEvent(airAlert.LocationListUpdatedEvent, playerSource, {
		locations = locationNames,
		settings = connection ~= nil and connection.settings or nil,
	})
end

local function publishLocationNamesIfChanged()
	local locationNames = getLocationNames()
	if locationNames == nil then return end

	local signature = table.concat(locationNames, '\n')
	if signature == lastPublishedLocationNamesSignature then return end

	lastPublishedLocationNamesSignature = signature
	for _, playerSource in ipairs(GetPlayers()) do
		sendLocationNames(tonumber(playerSource), locationNames)
	end
end

AddEventHandler(PlayerConnection.UpdatedEvent, function(playerSource)
	local locationNames = getLocationNames()
	if locationNames == nil then return end
	sendLocationNames(tonumber(playerSource), locationNames)
end)

RegisterNetEvent(airAlert.LocationListRequestEvent, function()
	local playerSource = source
	local locationNames = getLocationNames()
	if locationNames == nil then return end
	sendLocationNames(playerSource, locationNames)
end)

local function sendSettingUpdateResult(playerSource, requestId, settingName, ok, settings, errorMessage)
	TriggerClientEvent(userSettings.UpdatedEvent, playerSource, {
		requestId = requestId,
		settingName = settingName,
		ok = ok,
		settings = settings,
		error = errorMessage,
	})
end

local function normalizeLocationSetting(value)
	if value == nil or (json ~= nil and value == json.null) then return nil end
	return type(value) == 'string' and value or nil
end

local userSettingValidators = {
	airAlertLocationName = function(value)
		if json ~= nil and value == json.null then
			return nil, true
		end
		if type(value) ~= 'string' then return nil, false end
		local locationName = value:match('^%s*(.-)%s*$')
		if locationName == '' then return nil, true end
		if #locationName > 256 or currentAlertTypesByLocationName == nil
			or currentAlertTypesByLocationName[locationName] == nil then
			return nil, false
		end
		return locationName, true
	end,
}

RegisterNetEvent(userSettings.UpdateEvent, function(request)
	local playerSource = source
	if type(request) ~= 'table' then return end
	local requestId = request.requestId
	local settingName = request.settingName
	if type(requestId) ~= 'number' or requestId % 1 ~= 0 or requestId < 1
		or requestId > 2147483647 then return end

	local requestedValue = request.value
	if request.valueIsNull == true then
		requestedValue = json.null
	elseif request.valueIsNull ~= nil and type(request.valueIsNull) ~= 'boolean' then
		sendSettingUpdateResult(
			playerSource,
			requestId,
			type(settingName) == 'string' and settingName or nil,
			false,
			nil,
			'Некоректне значення параметра налаштування.')
		return
	end

	local connection = PlayerConnection.get(playerSource)
	if connection == nil or type(connection.userId) ~= 'string' or type(connection.settings) ~= 'table' then
		sendSettingUpdateResult(
			playerSource,
			requestId,
				type(settingName) == 'string' and settingName or nil,
			false,
			nil,
			'Не вдалося визначити налаштування користувача.')
		return
	end

	local validateValue = userSettingValidators[settingName]
	if validateValue == nil then
		sendSettingUpdateResult(playerSource, requestId, nil, false, nil, 'Невідомий параметр налаштування.')
		return
	end

	local value, valid = validateValue(requestedValue)
	if not valid then
		sendSettingUpdateResult(
			playerSource,
			requestId,
			settingName,
			false,
			nil,
			'Оберіть населений пункт зі списку.')
		return
	end

	local currentValue = normalizeLocationSetting(connection.settings[settingName])
	if currentValue == value then
		sendSettingUpdateResult(playerSource, requestId, settingName, true, connection.settings)
		return
	end

	if userSettingUpdatesInProgress[playerSource] then
		sendSettingUpdateResult(
			playerSource,
			requestId,
			settingName,
			false,
			nil,
			'Зачекайте завершення попереднього збереження.')
		return
	end

	userSettingUpdatesInProgress[playerSource] = true
	ServiceClient.Core.Client.execute({
		scope = 'user',
		source = playerSource,
		userId = connection.userId,
		operation = 'server.users.settings.update',
		path = '/api/fivem/users/' .. connection.userId .. '/settings/' .. settingName,
		method = 'PUT',
		body = {
			value = value == nil and json.null or value,
		},
	}, function(settings, error)
		userSettingUpdatesInProgress[playerSource] = nil
		if GetPlayerName(playerSource) == nil or PlayerConnection.get(playerSource) ~= connection then return end
		if error ~= nil or type(settings) ~= 'table'
			or normalizeLocationSetting(settings[settingName]) ~= value then
			local description = error ~= nil and ServiceClient.Core.Errors.describe(error)
				or 'сервіс повернув некоректні налаштування'
			Volia.Logger.warn(('Не вдалося зберегти параметр налаштувань %s для гравця %s: %s'):format(
				tostring(settingName), tostring(playerSource), description))
			sendSettingUpdateResult(
				playerSource,
				requestId,
				settingName,
				false,
				nil,
				'Не вдалося зберегти налаштування. Спробуйте ще раз.')
			return
		end

		connection.settings[settingName] = settings[settingName]
		sendSettingUpdateResult(playerSource, requestId, settingName, true, connection.settings)
	end)
end)

AddEventHandler('playerDropped', function()
	userSettingUpdatesInProgress[source] = nil
end)

---@param locations any
---@return boolean published
---@return string|nil errorMessage
function airAlert.publish(locations)
	local alertTypesByLocationName, errorMessage = normalizeLocations(locations)
	if alertTypesByLocationName == nil then
		return false, errorMessage
	end

	publishLocationState(alertTypesByLocationName)
	publishLocationNamesIfChanged()
	return true
end

local function handleStatusUpdated(event, done)
	local payload = type(event) == 'table' and event.payload or nil
	local locations = type(payload) == 'table' and payload.alerts or nil
	local published, errorMessage = airAlert.publish(locations)

	if not published then
		done(ServiceClient.Core.Errors.create(
			'invalid_air_alert_status',
			errorMessage or 'Сервіс повернув некоректний стан повітряних тривог.',
			nil,
			nil))
		return
	end

	hasReceivedUpdateEvent = true
	done(nil)
end

Events.register(airAlert.StatusUpdatedEventType, handleStatusUpdated)

local requestInitialStatus

local function scheduleInitialRetry()
	SetTimeout(initialRetryDelayMilliseconds, requestInitialStatus)
end

requestInitialStatus = function()
	if hasReceivedUpdateEvent or initialRequestInProgress then
		return
	end

	initialRequestInProgress = true
	ServiceClient.Core.Client.execute({
		scope = 'server',
		operation = 'server.air-alerts.current',
		path = '/api/fivem/server/air-alerts/current',
		method = 'GET',
	}, function(response, error)
		initialRequestInProgress = false
		if hasReceivedUpdateEvent then
			return
		end

		local published = false
		local validationError = nil
		if error == nil then
			published, validationError = airAlert.publish(response)
		end

		if error ~= nil or not published then
			local failureKey = error ~= nil
				and ('%s:%s'):format(tostring(error.code), tostring(error.message))
				or ('invalid_response:%s'):format(tostring(validationError))

			if failureKey ~= lastInitialRequestFailure then
				lastInitialRequestFailure = failureKey
				local message = error ~= nil
					and tostring(error.message)
					or tostring(validationError or 'сервіс повернув некоректний список локацій')
				Volia.Logger.error(('Не вдалося синхронізувати повітряні тривоги: %s'):format(message))
			end

			scheduleInitialRetry()
			return
		end

		lastInitialRequestFailure = nil
	end)
end

CreateThread(function()
	Wait(1000)
	requestInitialStatus()
end)
