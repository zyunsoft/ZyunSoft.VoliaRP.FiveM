local function openMenu()
    VoliaPreviewInterface.open(not VoliaPreviewRunner.isRunning(), VoliaPreviewRunner.scenarioList())
end

CreateThread(function()
    while true do
		SetWeatherTypeNowPersist('EXTRASUNNY')
        NetworkOverrideClockTime(12, 0, 0)
        Wait(0)
    end
end)

RegisterCommand('volia_preview_menu', openMenu, false)
RegisterKeyMapping('volia_preview_menu', 'Відкрити генератор прев’ю Volia', 'keyboard', 'F7')

RegisterNUICallback('start', function(data, callback)
    if type(data.scenarioIds) ~= 'table' or #data.scenarioIds == 0 then
        callback({ ok = false, error = 'Не обрано сценарії' })
        return
    end
    if not VoliaPreviewRunner.reserve() then
        callback({ ok = false, error = 'Сценарій уже виконується' })
        return
    end
    VoliaPreviewInterface.close()
    TriggerServerEvent('volia:preview-generator:start', data.scenarioIds)
    callback({ ok = true })
end)

RegisterNUICallback('close', function(_, callback)
    VoliaPreviewInterface.close()
    callback({ ok = true })
end)

AddEventHandler('onClientResourceStart', function(resourceName)
    if resourceName ~= GetCurrentResourceName() then return end
    CreateThread(function()
        Wait(250)
        openMenu()
    end)
end)

AddEventHandler('onClientResourceStop', function(resourceName)
    if resourceName == GetCurrentResourceName() then VoliaPreviewRunner.stop() end
end)
