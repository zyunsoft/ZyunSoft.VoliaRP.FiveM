local function openMenu()
    VoliaPreviewInterface.open(not VoliaPreviewRunner.isRunning(), VoliaPreviewRunner.scenarioList())
end

RegisterCommand('volia_preview_menu', openMenu, false)
RegisterKeyMapping('volia_preview_menu', 'Відкрити генератор прев’ю Volia', 'keyboard', 'F7')

RegisterNUICallback('start', function(data, callback)
    if type(data) ~= 'table' or type(data.scenarioIds) ~= 'table' or #data.scenarioIds == 0 then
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
    -- open() запам'ятає намір і покаже меню відразу після NUI ready.
    openMenu()
end)

AddEventHandler('onClientResourceStop', function(resourceName)
    if resourceName ~= GetCurrentResourceName() then return end
    VoliaPreviewInterface.onResourceStop()
    VoliaPreviewRunner.onResourceStop()
end)
