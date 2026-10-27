local airAlert = Volia.World.AirAlert
local userSettings = Volia.Player.Settings
local availableLocationNames
local availableLocationNameSet = {}
local storedLocationName = userSettings.get('airAlertLocationName')
local selectedLocationName = type(storedLocationName) == 'string' and storedLocationName or nil
local currentAlertType
local stateBagHandlerId
local subscriptionRevision = 0

local function isAlertType(value)
	return value == airAlert.AlertTypes.RED or value == airAlert.AlertTypes.YELLOW or value == airAlert.AlertTypes.NONE
end

local function sendUiSettings()
	Volia.UI.send({
		type = 'ui:air-alert:settings',
		payload = {
			locations = availableLocationNames or {},
			loaded = availableLocationNames ~= nil,
			selectedLocationName = selectedLocationName,
		},
	})
end

local function stopListeningToLocation()
	if stateBagHandlerId == nil then
		return
	end
	RemoveStateBagChangeHandler(stateBagHandlerId)
	stateBagHandlerId = nil
end

local function notifySelectedAlertChanged()
	TriggerEvent('volia:air-alert:selected-status:changed')
end

local function listenToSelectedLocation()
	subscriptionRevision = subscriptionRevision + 1
	local revision = subscriptionRevision
	stopListeningToLocation()
	currentAlertType = nil
	if selectedLocationName == nil or availableLocationNameSet[selectedLocationName] ~= true then
		notifySelectedAlertChanged()
		return
	end

	local locationName = selectedLocationName
	local stateKey = airAlert.LocationStateKeyPrefix .. locationName
	stateBagHandlerId = AddStateBagChangeHandler(stateKey, 'global', function(_, changedKey, value)
		if subscriptionRevision ~= revision or selectedLocationName ~= locationName or changedKey ~= stateKey then
			return
		end

		currentAlertType = isAlertType(value) and value or nil
		notifySelectedAlertChanged()
	end)

	local currentValue = GlobalState[stateKey]
	currentAlertType = isAlertType(currentValue) and currentValue or nil
	notifySelectedAlertChanged()
end

local function persistSelection(locationName)
	local nextLocationName = type(locationName) == 'string'
		and (availableLocationNames == nil or availableLocationNameSet[locationName] == true)
		and locationName or nil
	-- Other user settings must not reset a live subscription to an older replicated value.
	if nextLocationName ~= selectedLocationName or stateBagHandlerId == nil then
		selectedLocationName = nextLocationName
		listenToSelectedLocation()
	end
	sendUiSettings()
end

local function receiveLocationNames(payload)
	local locationNames = type(payload) == 'table' and payload.locations or nil
	if type(locationNames) ~= 'table' then
		return
	end

	local normalizedNames = {}
	local normalizedNameSet = {}
	for _, name in ipairs(locationNames) do
		if type(name) ~= 'string' then
			return
		end
		local normalizedName = name:match('^%s*(.-)%s*$')
		if normalizedName == '' or normalizedNameSet[normalizedName] == true then
			return
		end
		normalizedNames[#normalizedNames + 1] = normalizedName
		normalizedNameSet[normalizedName] = true
	end

	table.sort(normalizedNames, function(first, second)
		local normalizedFirst = first:lower()
		local normalizedSecond = second:lower()
		if normalizedFirst == normalizedSecond then
			return first < second
		end
		return normalizedFirst < normalizedSecond
	end)

	availableLocationNames = normalizedNames
	availableLocationNameSet = normalizedNameSet

	persistSelection(userSettings.get('airAlertLocationName'))
end

function airAlert.getSelectedLocationName()
	return selectedLocationName
end

function airAlert.getSelectedAlertType()
	return currentAlertType
end

RegisterNetEvent(airAlert.LocationListUpdatedEvent, receiveLocationNames)

Volia.UI.callback('air-alert-settings-request', function(_, callback)
	sendUiSettings()
	callback({ ok = true })
end)

Volia.UI.callback('air-alert-location-select', function(data, callback)
	local locationName = type(data) == 'table' and data.locationName or nil
	if locationName == '' or (json ~= nil and locationName == json.null) then
		locationName = nil
	end
	if locationName ~= nil and (type(locationName) ~= 'string' or availableLocationNameSet[locationName] ~= true) then
		callback({ ok = false, error = 'Оберіть населений пункт зі списку.' })
		return
	end

	if userSettings.valuesEqual(locationName, userSettings.get('airAlertLocationName')) then
		persistSelection(locationName)
		callback({ ok = true, selectedLocationName = selectedLocationName })
		return
	end

	userSettings.update('airAlertLocationName', locationName, function(result)
		if result.ok ~= true then
			callback(result)
			return
		end
		callback({ ok = true, selectedLocationName = selectedLocationName })
	end)
end)

AddEventHandler(userSettings.ChangedEvent, function(settings)
	local selected = settings.airAlertLocationName
	if type(selected) ~= 'string' then
		selected = nil
	end
	persistSelection(selected)
end)

AddEventHandler('volia:ui:ready', sendUiSettings)

CreateThread(function()
	Wait(0)
	TriggerServerEvent(airAlert.LocationListRequestEvent)
end)
