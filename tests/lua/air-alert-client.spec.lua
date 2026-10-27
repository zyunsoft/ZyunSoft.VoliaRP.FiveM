-- Run from the repository root with:
-- npx --yes --package fengari-node-cli fengari tests/lua/air-alert-client.spec.lua
local Runtime = dofile('tests/lua/runtime.lua')
local runtime = Runtime.new()
local env = runtime.env
local nuiCallbacks = {}
local stateBagHandlers = {}
local removedStateBagHandlers = {}
local sentNuiMessages = {}
local nextStateBagHandlerId = 0
env.json = { null = {} }

env.GlobalState = { ['air-alerts:Львів'] = 'yellow', ['air-alerts:Київ'] = 'none' }
env.Volia.World = {
	AirAlert = {
		LocationStateKeyPrefix = 'air-alerts:',
		LocationListRequestEvent = 'volia:air-alert:locations:request',
		LocationListUpdatedEvent = 'volia:air-alert:locations:updated',
		AlertTypes = { RED = 'red', YELLOW = 'yellow', NONE = 'none' },
	},
}

env.RegisterNUICallback = function(name, callback)
	nuiCallbacks[name] = callback
end
env.AddStateBagChangeHandler = function(key, bagName, callback)
	nextStateBagHandlerId = nextStateBagHandlerId + 1
	stateBagHandlers[nextStateBagHandlerId] = { key = key, bagName = bagName, callback = callback }
	return nextStateBagHandlerId
end
env.RemoveStateBagChangeHandler = function(handlerId)
	removedStateBagHandlers[handlerId] = true
end
env.SendNUIMessage = function(message)
	sentNuiMessages[#sentNuiMessages + 1] = message
end
env.TriggerEvent = function(eventName, ...)
	runtime.emit(eventName, 0, ...)
end

local requests={}
local playerSettingsCallback
env.Volia.UI = env.Volia.UI or {}
env.Volia.UI.send = function(message)
	sentNuiMessages[#sentNuiMessages + 1] = message
end
env.Volia.UI.callback = function(name, callback)
	nuiCallbacks[name] = callback
	if name == 'player-setting-update' then
		playerSettingsCallback = callback
	end
end
env.Volia.UI.requestServer=function(name, data, callback)
 assert(name=='user-setting-update')
 requests[#requests+1]={data=data,callback=callback}
end
runtime.load('shared/player/settings.lua')
runtime.load('client/features/player/user-settings.lua')
runtime.load('client/features/synchronization/air-alert.lua')
runtime.advance(1)
runtime.emit('volia:user-settings:snapshot', 0, {})
local updateResponse
playerSettingsCallback({ settingName = 'chatAutoCloseAfterSend', value = true }, function(response)
	updateResponse = response
end)
local settingRequest = requests[#requests]
assert(settingRequest.data.settingName == 'chatAutoCloseAfterSend' and settingRequest.data.value == true)
settingRequest.callback({ ok = true, settings = { chatAutoCloseAfterSend = true } })
assert(updateResponse.ok == true)
assert(sentNuiMessages[#sentNuiMessages].type == 'ui:user-settings')

local airAlert = env.Volia.World.AirAlert
local locationStateKey = 'air-alerts:Львів'
local updatedEvent = airAlert.LocationListUpdatedEvent
local selectionResponse

assert(runtime.sent[2].event == airAlert.LocationListRequestEvent)
assert(sentNuiMessages[#sentNuiMessages].type == 'ui:user-settings')
assert(airAlert.getSelectedLocationName() == nil)
assert(airAlert.getSelectedAlertType() == nil)

runtime.emit(updatedEvent, 1, {
	locations = { 'Київ', 'Львів' },
	settings = { airAlertLocationName = env.json.null },
})
nuiCallbacks['air-alert-settings-request']({}, function(response)
	assert(response.ok == true)
end)
assert(sentNuiMessages[#sentNuiMessages].payload.loaded == true)
assert(sentNuiMessages[#sentNuiMessages].payload.selectedLocationName == nil)

nuiCallbacks['air-alert-location-select']({ locationName = 'Львів' }, function(response)
	selectionResponse = response
end)
local firstRequest = requests[#requests]
assert(firstRequest.data.settingName == 'airAlertLocationName')
assert(firstRequest.data.value == 'Львів')
firstRequest.callback({
	settingName = 'airAlertLocationName',
	ok = true,
	settings = { airAlertLocationName = 'Львів' },
})
assert(selectionResponse.ok == true and selectionResponse.selectedLocationName == 'Львів')
assert(airAlert.getSelectedLocationName() == 'Львів')
assert(airAlert.getSelectedAlertType() == 'yellow')
local oldHandlerId = nextStateBagHandlerId
local oldHandler = stateBagHandlers[oldHandlerId].callback

oldHandler('global', locationStateKey, 'red')
assert(airAlert.getSelectedAlertType() == 'red')
-- State bag callbacks may run before GlobalState exposes the new value.
runtime.emit('volia:user-settings:snapshot', 0, { airAlertLocationName = 'Львів', chatAutoCloseAfterSend = false })
assert(airAlert.getSelectedAlertType() == 'red', 'Інше налаштування не скидає щойно отриману тривогу')
assert(nextStateBagHandlerId == oldHandlerId, 'Незмінна локація зберігає активну підписку')

runtime.emit(updatedEvent, 1, { locations = { 'Київ' } })
assert(airAlert.getSelectedLocationName() == nil and airAlert.getSelectedAlertType() == nil)
assert(env.Volia.Player.Settings.get('airAlertLocationName') == 'Львів', 'Зникнення локації не стирає збережений вибір')
env.GlobalState[locationStateKey] = 'red'
runtime.emit(updatedEvent, 1, { locations = { 'Київ', 'Львів' } })
assert(airAlert.getSelectedLocationName() == 'Львів' and airAlert.getSelectedAlertType() == 'red',
	'Повернення локації автоматично відновлює вибір і поточну тривогу')
oldHandler('global', locationStateKey, 'none')
assert(airAlert.getSelectedAlertType() == 'red', 'Застаріла підписка тієї самої локації не змінює поточний стан')
local requestsBeforeReselect = #requests
nuiCallbacks['air-alert-location-select']({ locationName = 'Львів' }, function(response) selectionResponse = response end)
assert(selectionResponse.ok and selectionResponse.selectedLocationName == 'Львів' and #requests == requestsBeforeReselect)
for _, status in ipairs({ 'yellow', 'none', 'red' }) do
	stateBagHandlers[nextStateBagHandlerId].callback('global', locationStateKey, status)
	assert(airAlert.getSelectedAlertType() == status, 'Відновлена підписка приймає зміни стану тривоги')
end
oldHandlerId = nextStateBagHandlerId
oldHandler = stateBagHandlers[oldHandlerId].callback

nuiCallbacks['air-alert-location-select']({ locationName = 'Київ' }, function(response)
	selectionResponse = response
end)
local secondRequest = requests[#requests]
secondRequest.callback({
	settingName = 'airAlertLocationName',
	ok = true,
	settings = { airAlertLocationName = 'Київ' },
})
assert(selectionResponse.ok == true and selectionResponse.selectedLocationName == 'Київ')
assert(removedStateBagHandlers[oldHandlerId] == true)
assert(airAlert.getSelectedAlertType() == 'none')

oldHandler('global', locationStateKey, 'yellow')
assert(airAlert.getSelectedAlertType() == 'none')

nuiCallbacks['air-alert-location-select']({ locationName = '' }, function(response)
	selectionResponse = response
end)
local thirdRequest = requests[#requests]
assert(thirdRequest.data.value == nil and thirdRequest.data.valueIsNull == true)
thirdRequest.callback({
	settingName = 'airAlertLocationName',
	ok = true,
	settings = { airAlertLocationName = env.json.null },
})
assert(selectionResponse.ok == true and selectionResponse.selectedLocationName == nil)
assert(airAlert.getSelectedLocationName() == nil)
assert(airAlert.getSelectedAlertType() == nil)
assert(removedStateBagHandlers[nextStateBagHandlerId] == true)
runtime.emit(updatedEvent, 1, { locations = { 'Львів' } })
runtime.emit(updatedEvent, 1, { locations = { 'Київ', 'Львів' } })
assert(airAlert.getSelectedLocationName() == nil and airAlert.getSelectedAlertType() == nil,
	'Оновлення списку не повертає вибір, який гравець вимкнув')

print('Успішно: перевірка клієнтського вибору, state bag підписки та null-режиму')
