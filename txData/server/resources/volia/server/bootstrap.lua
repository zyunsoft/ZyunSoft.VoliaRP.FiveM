-- Точка входу серверної частини ресурсу Volia RP.
-- Bootstrap лише перевіряє конфігурацію та запускає базові компоненти.

if GetConvar("Service__BaseAddress", "") == "" then
    error("Volia Service не налаштовано: відсутній Service__BaseAddress")
end

if GetConvar("Service__AccessToken", "") == "" then
    error("Volia Service не налаштовано: відсутній Service__AccessToken")
end

local serviceStartupDelayMilliseconds = math.max(
    0,
    GetConvarInt("Service__StartupDelayMilliseconds", 1000))

AddEventHandler("onResourceStart", function(resourceName)
    if resourceName ~= GetCurrentResourceName() then
        return
    end

    Citizen.SetTimeout(serviceStartupDelayMilliseconds, function()
        if GetResourceState(resourceName) ~= "started" then
            return
        end

        VoliaServiceMonitor.start()
        VoliaServicePoller.start()
    end)
end)
