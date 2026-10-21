local airAlert = Volia.World.AirAlert
local userSettings = Volia.Player.Settings
local availableLocationNames
local availableLocationNameSet = {}
local selectedLocationName
local currentAlertType
local stateBagHandlerId
local nextSelectionRequestId = 0
local pendingSelectionCallbacks = {}

local function isAlertType(value)
	return value == airAlert.AlertTypes.RED
		or value == airAlert.AlertTypes.YELLOW
		or value == airAlert.AlertTypes.NONE
end

local function sendUiSettings()
	SendNUIMessage({
		type = 'ui:air-alert:settings',
		payload = {
			locations = availableLocationNames or {},
			loaded = availableLocationNames ~= nil,
			selectedLocationName = selectedLocationName,
		},
	})
end

local function stopListeningToLocation()
	if stateBagHandlerId == nil then return end
	RemoveStateBagChangeHandler(stateBagHandlerId)
	stateBagHandlerId = nil
end

local function notifySelectedAlertChanged()
	TriggerEvent('volia:air-alert:selected-status:changed')
end

local function listenToSelectedLocation()
	stopListeningToLocation()
	currentAlertType = nil
	if selectedLocationName == nil or availableLocationNameSet[selectedLocationName] ~= true then
		notifySelectedAlertChanged()
		return
	end

	local locationName = selectedLocationName
	local stateKey = airAlert.LocationStateKeyPrefix .. locationName
	stateBagHandlerId = AddStateBagChangeHandler(stateKey, 'global', function(_, changedKey, value)
		if selectedLocationName ~= locationName or changedKey ~= stateKey then return end

		currentAlertType = isAlertType(value) and value or nil
		notifySelectedAlertChanged()
	end)

	local currentValue = GlobalState[stateKey]
	currentAlertType = isAlertType(currentValue) and currentValue or nil
	notifySelectedAlertChanged()
end

local function persistSelection(locationName)
	selectedLocationName = locationName
	listenToSelectedLocation()
	sendUiSettings()
end


local function receiveLocationNames(payload)
	local locationNames = type(payload) == 'table' and payload.locations or nil
	if type(locationNames) ~= 'table' then return end

	local normalizedNames = {}
	local normalizedNameSet = {}
	for _, name in ipairs(locationNames) do
		if type(name) ~= 'string' then return end
		local normalizedName = name:match('^%s*(.-)%s*$')
		if normalizedName == '' or normalizedNameSet[normalizedName] == true then return end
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
	local settings = type(payload.settings) == 'table' and payload.settings or nil
	if settings ~= nil then
		local selected = settings.airAlertLocationName
		if selected == nil or (json ~= nil and selected == json.null) then
			selectedLocationName = nil
		elseif type(selected) == 'string' then
			selectedLocationName = selected
		else
			selectedLocationName = nil
		end
	end
	if selectedLocationName ~= nil and normalizedNameSet[selectedLocationName] ~= true then
		selectedLocationName = nil
	end

	listenToSelectedLocation()
	sendUiSettings()
end

function airAlert.getSelectedLocationName()
	return selectedLocationName
end

function airAlert.getSelectedAlertType()
	return currentAlertType
end

RegisterNetEvent(airAlert.LocationListUpdatedEvent, receiveLocationNames)

RegisterNUICallback('air-alert-settings-request', function(_, callback)
	sendUiSettings()
	callback({ ok = true })
end)

RegisterNUICallback('air-alert-location-select', function(data, callback)
	local locationName = type(data) == 'table' and data.locationName or nil
	if locationName == '' or (json ~= nil and locationName == json.null) then
		locationName = nil
	end
	if locationName ~= nil and (type(locationName) ~= 'string'
		or availableLocationNameSet[locationName] ~= true) then
		callback({ ok = false, error = 'Оберіть населений пункт зі списку.' })
		return
	end

	if locationName == selectedLocationName then
		callback({ ok = true, selectedLocationName = selectedLocationName })
		return
	end

	nextSelectionRequestId = nextSelectionRequestId + 1
	local requestId = nextSelectionRequestId
	pendingSelectionCallbacks[requestId] = callback
	TriggerServerEvent(userSettings.UpdateEvent, {
		requestId = requestId,
		settingName = 'airAlertLocationName',
		value = locationName,
		valueIsNull = locationName == nil,
	})
	SetTimeout(15000, function()
		local pendingCallback = pendingSelectionCallbacks[requestId]
		if pendingCallback == nil then return end
		pendingSelectionCallbacks[requestId] = nil
		pendingCallback({ ok = false, error = 'Не вдалося зберегти налаштування. Спробуйте ще раз.' })
	end)
end)

RegisterNetEvent(userSettings.UpdatedEvent, function(result)
	if type(result) ~= 'table' or type(result.requestId) ~= 'number' then return end
	local callback = pendingSelectionCallbacks[result.requestId]
	if callback == nil then return end
	pendingSelectionCallbacks[result.requestId] = nil

	if result.ok ~= true or result.settingName ~= 'airAlertLocationName'
		or type(result.settings) ~= 'table' then
		callback({
			ok = false,
			error = type(result.error) == 'string' and result.error or 'Не вдалося зберегти налаштування.',
		})
		return
	end

	local selected = result.settings.airAlertLocationName
	if selected == nil or (json ~= nil and selected == json.null) then
		selected = nil
	elseif type(selected) ~= 'string' or availableLocationNameSet[selected] ~= true then
		callback({ ok = false, error = 'Сервер повернув некоректне налаштування.' })
		return
	end

	persistSelection(selected)
	callback({ ok = true, selectedLocationName = selectedLocationName })
end)

AddEventHandler('volia:ui:ready', sendUiSettings)

CreateThread(function()
	Wait(0)
	TriggerServerEvent(airAlert.LocationListRequestEvent)
end)
