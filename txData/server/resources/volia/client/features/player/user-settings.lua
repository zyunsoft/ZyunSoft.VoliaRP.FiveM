local Settings = Volia.Player.Settings
local snapshot = {}

function Settings.get(name)
	return snapshot[name]
end

local function apply(settings)
	if type(settings) ~= 'table' then
		return false
	end
	if not Settings.valuesEqual(snapshot, settings) then
		snapshot = settings
		TriggerEvent(Settings.ChangedEvent, snapshot)
	end
	local payload = snapshot
	if next(payload) == nil and type(json.object) == 'function' then
		payload = json.object()
	end
	Volia.UI.send({ type = 'ui:user-settings', payload = payload })
	return true
end

function Settings.update(name,value,callback)
	Volia.UI.requestServer('user-setting-update',{settingName=name,value=value,valueIsNull=value==nil},function(result)
		if result.ok and not apply(result.settings) then return callback({ok=false,error='Некоректна відповідь налаштувань.'}) end
		if result.ok then TriggerEvent('volia:user-settings:saved', name, Settings.get(name)) end
		callback(result)
	end)
end
RegisterNetEvent(Settings.SnapshotEvent,apply)
Volia.UI.callback('player-setting-update', function(data, done)
	if type(data) ~= 'table' then
		done({ ok = false, error = 'Некоректні дані налаштування.' })
		return
	end
	Settings.update(data.settingName, data.value, done)
end)

AddEventHandler('volia:ui:ready', function()
	TriggerServerEvent(Settings.RequestEvent)
end)
CreateThread(function()
	Wait(0)
	TriggerServerEvent(Settings.RequestEvent)
end)

Volia.UI.serverCallback('two-factor-status')
Volia.UI.serverCallback('two-factor-enroll')
Volia.UI.serverCallback('two-factor-confirm')
Volia.UI.serverCallback('two-factor-verify')
Volia.UI.serverCallback('two-factor-disable')
Volia.UI.serverCallback('two-factor-cancel')
