-- Effect handlers для локального ped.

VoliaPlayerEffectRegistry.register(
    "entity.freeze",
    false,
    function(value)
        local playerPed = PlayerPedId()
        if DoesEntityExist(playerPed) then
            FreezeEntityPosition(playerPed, value == true)
        end
    end,
    function(currentValue, nextValue)
        return currentValue == true or nextValue == true
    end)

VoliaPlayerEffectRegistry.register(
    "entity.visible",
    true,
    function(value)
        local playerPed = PlayerPedId()
        if DoesEntityExist(playerPed) then
            SetEntityVisible(playerPed, value == true, false)
        end
    end,
    function(currentValue, nextValue)
        return currentValue == false or nextValue == false
    end)

VoliaPlayerEffectRegistry.register(
    "entity.collision",
    true,
    function(value)
        local playerPed = PlayerPedId()
        if DoesEntityExist(playerPed) then
            SetEntityCollision(playerPed, value == true, value == true)
        end
    end,
    function(currentValue, nextValue)
        return currentValue == false or nextValue == false
    end)

VoliaPlayerEffectRegistry.register(
    "entity.invincible",
    false,
    function(value)
        local playerPed = PlayerPedId()
        if DoesEntityExist(playerPed) then
            SetEntityInvincible(playerPed, value == true)
        end
    end,
    function(currentValue, nextValue)
        return currentValue == true or nextValue == true
    end)
