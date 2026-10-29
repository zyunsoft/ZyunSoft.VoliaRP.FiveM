local ServiceClient = Volia.ServiceClient
local airAlert = Volia.World.AirAlert
local PlayerConnection = ServiceClient.Server.PlayerConnection
local userSettings = Volia.Player.Settings
local currentAlertTypesByLocationName = nil
local locationStateKeyPrefix = airAlert.LocationStateKeyPrefix
local cachedLocationNames
local lastPublishedLocationNamesSignature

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

		local name = type(location.name) == 'string' and location.name:match('^%s*(.-)%s*$') or nil
		local alertType = location.alertType
		if
			name == nil
			or name == ''
			or names[name] == true
			or #locationStateKeyPrefix + #name > 256
			or type(alertType) ~= 'string'
			or (alertType ~= airAlert.AlertTypes.RED and alertType ~= airAlert.AlertTypes.YELLOW and alertType ~= airAlert.AlertTypes.NONE)
		then
			return nil, ('Некоректний запис локації №%d.'):format(index)
		end

		names[name] = true
		alertTypesByLocationName[name] = alertType
	end

	return alertTypesByLocationName
end

local function publishLocationState(alertTypesByLocationName)
	-- Alert changes do not change the sorted location catalogue.
	if cachedLocationNames then
		local count=0
		for name in pairs(alertTypesByLocationName) do
			count=count+1
			if not currentAlertTypesByLocationName[name] then cachedLocationNames=nil;break end
		end
		if cachedLocationNames and count~=#cachedLocationNames then cachedLocationNames=nil end
	end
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
	if cachedLocationNames then return cachedLocationNames end
	if currentAlertTypesByLocationName == nil then
		return nil
	end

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
	cachedLocationNames=names
	return names
end

local function sendLocationNames(playerSource, locationNames)
	TriggerClientEvent(airAlert.LocationListUpdatedEvent, playerSource, {
		locations = locationNames,
	})
end

local function publishLocationNamesIfChanged()
	local locationNames = getLocationNames()
	if locationNames == nil then
		return
	end

	local signature = table.concat(locationNames, '\n')
	if signature == lastPublishedLocationNamesSignature then
		return
	end

	lastPublishedLocationNamesSignature = signature
	for _, playerSource in ipairs(GetPlayers()) do
		sendLocationNames(tonumber(playerSource), locationNames)
	end
end

AddEventHandler(PlayerConnection.UpdatedEvent, function(playerSource)
	local locationNames = getLocationNames()
	if locationNames == nil then
		return
	end
	sendLocationNames(tonumber(playerSource), locationNames)
end)

RegisterNetEvent(airAlert.LocationListRequestEvent, function()
	local playerSource = source
	if not PlayerConnection.get(playerSource) or not Volia.Cooldowns.try('air-alert:locations',1000,playerSource) then return end
	local locationNames = getLocationNames()
	if locationNames == nil then
		return
	end
	sendLocationNames(playerSource, locationNames)
end)

userSettings.register('airAlertLocationName', function(value)
	if json ~= nil and value == json.null then
		return nil, true
	end
	if type(value) ~= 'string' then
		return nil, false
	end
	local locationName = value:match('^%s*(.-)%s*$')
	if locationName == '' then
		return nil, true
	end
	if #locationName > 256 or currentAlertTypesByLocationName == nil or currentAlertTypesByLocationName[locationName] == nil then
		return nil, false
	end
	return locationName, true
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

ServiceClient.Core.Synchronization.register({
	eventType = airAlert.StatusUpdatedEventType,
	payloadField = 'alerts',
	operation = 'server.air-alerts.current',
	path = '/api/fivem/server/air-alerts/current',
	errorCode = 'invalid_air_alert_status',
	description = 'повітряні тривоги',
	apply = airAlert.publish,
})
