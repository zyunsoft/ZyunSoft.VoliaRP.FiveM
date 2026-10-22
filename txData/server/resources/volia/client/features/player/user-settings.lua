local Settings = Volia.Player.Settings
local snapshot = {}

function Settings.get(name)
	return snapshot[name]
end

local function apply(settings)
	if type(settings) ~= 'table' then
		return false
	end
	if Settings.valuesEqual(snapshot, settings) then
		return true
	end
	snapshot = settings
	TriggerEvent(Settings.ChangedEvent, snapshot)
	return true
end

function Settings.update(name,value,callback)
	Volia.UI.requestServer('user-setting-update',{settingName=name,value=value,valueIsNull=value==nil},function(result)
		if result.ok and not apply(result.settings) then return callback({ok=false,error='Некоректна відповідь налаштувань.'}) end
		callback(result)
	end)
end
RegisterNetEvent(Settings.SnapshotEvent,apply)

AddEventHandler('volia:ui:ready', function()
	TriggerServerEvent(Settings.RequestEvent)
end)
CreateThread(function()
	Wait(0)
	TriggerServerEvent(Settings.RequestEvent)
end)
