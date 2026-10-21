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
env.Volia.Player.Settings = {
	UpdateEvent = 'volia:user-settings:update',
	UpdatedEvent = 'volia:user-settings:updated',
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

runtime.load('client/features/synchronization/air-alert.lua')
runtime.advance(1)

local airAlert = env.Volia.World.AirAlert
local locationStateKey = 'air-alerts:Львів'
local updatedEvent = airAlert.LocationListUpdatedEvent
local selectionResponse

assert(runtime.sent[1].event == airAlert.LocationListRequestEvent)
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
local firstRequest = runtime.sent[#runtime.sent]
assert(firstRequest.event == env.Volia.Player.Settings.UpdateEvent)
assert(firstRequest.args[1].settingName == 'airAlertLocationName')
assert(firstRequest.args[1].value == 'Львів')
runtime.emit(env.Volia.Player.Settings.UpdatedEvent, 1, {
	requestId = firstRequest.args[1].requestId,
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

nuiCallbacks['air-alert-location-select']({ locationName = 'Київ' }, function(response)
	selectionResponse = response
end)
local secondRequest = runtime.sent[#runtime.sent]
runtime.emit(env.Volia.Player.Settings.UpdatedEvent, 1, {
	requestId = secondRequest.args[1].requestId,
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
local thirdRequest = runtime.sent[#runtime.sent]
assert(thirdRequest.args[1].value == nil and thirdRequest.args[1].valueIsNull == true)
runtime.emit(env.Volia.Player.Settings.UpdatedEvent, 1, {
	requestId = thirdRequest.args[1].requestId,
	settingName = 'airAlertLocationName',
	ok = true,
	settings = { airAlertLocationName = env.json.null },
})
assert(selectionResponse.ok == true and selectionResponse.selectedLocationName == nil)
assert(airAlert.getSelectedLocationName() == nil)
assert(airAlert.getSelectedAlertType() == nil)
assert(removedStateBagHandlers[nextStateBagHandlerId] == true)

print('Успішно: перевірка клієнтського вибору, state bag підписки та null-режиму')
