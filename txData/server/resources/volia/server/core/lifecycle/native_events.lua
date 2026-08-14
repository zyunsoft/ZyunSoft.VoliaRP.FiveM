-- Єдина точка підключення native server events ресурсу.
-- Feature-модулі не повинні реєструвати playerJoining/playerDropped напряму.

AddEventHandler("playerConnecting", function(_, _, deferrals)
    VoliaResourceReadiness.waitForReady(deferrals)
end)

AddEventHandler("playerJoining", function()
    local playerSource = tonumber(source)

    VoliaPlayerSession.start(playerSource)

    Citizen.SetTimeout(0, function()
        VoliaStateSynchronizer.sendSnapshot(playerSource)
    end)
end)

AddEventHandler("onResourceStart", function(resourceName)
    if resourceName ~= GetCurrentResourceName() then
        return
    end

    Citizen.SetTimeout(0, function()
        for _, rawPlayerSource in ipairs(GetPlayers()) do
            local playerSource = tonumber(rawPlayerSource)

            if not VoliaPlayerStateStore.exists(playerSource) then
                VoliaPlayerSession.start(playerSource)
                VoliaStateSynchronizer.sendSnapshot(playerSource)
            end
        end
    end)
end)

AddEventHandler("onResourceStop", function(resourceName)
    if resourceName ~= GetCurrentResourceName() then return end

    VoliaServicePoller.stop()
    VoliaServiceMonitor.stop()
    VoliaStateDispatcher.transition("resourceLifecycle", "stopping", "ресурс зупиняється")
end)

AddEventHandler("playerDropped", function(reason)
    local playerSource = tonumber(source)

    VoliaPlayerSession.remove(playerSource)

    -- Тут буде виклик PlayerStateDispatcher для переходу гравця
    -- у стан disconnected після додавання player state.
    print(("[Volia] Гравець %s відключився: %s")
        :format(tostring(playerSource), reason or "причина не вказана"))
end)
