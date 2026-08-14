-- Єдина точка підключення native client events ресурсу.

AddEventHandler("onClientResourceStart", function(resourceName)
    if resourceName ~= GetCurrentResourceName() then
        return
    end

    TriggerServerEvent("volia:state:requestSnapshot")
end)

AddEventHandler("onClientResourceStop", function(resourceName)
    if resourceName ~= GetCurrentResourceName() then return end
    VoliaPlayerGuard.reset()
    SetNuiFocus(false, false)
    SetNuiFocusKeepInput(false)
end)

AddEventHandler("playerSpawned", function()
    local playerState = VoliaClientPlayerState.getSnapshot()
    if playerState ~= nil then
        VoliaPlayerGuard.onStateChanged(playerState)
    end
end)
