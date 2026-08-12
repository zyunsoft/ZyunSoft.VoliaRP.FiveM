-- Точка входу серверної частини ресурсу Volia RP.
-- Bootstrap лише перевіряє конфігурацію та запускає базові компоненти.

if GetConvar("Service__BaseAddress", "") == "" then
    error("Volia Service не налаштовано: відсутній Service__BaseAddress")
end

if GetConvar("Service__AccessToken", "") == "" then
    error("Volia Service не налаштовано: відсутній Service__AccessToken")
end

VoliaServiceMonitor.start()
VoliaServicePoller.start()
