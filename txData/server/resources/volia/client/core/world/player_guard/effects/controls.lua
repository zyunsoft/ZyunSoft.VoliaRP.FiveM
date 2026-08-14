-- Effect handler для керування локальним гравцем.

VoliaPlayerEffectRegistry.register(
    "player.controls",
    true,
    function(value)
        if value == false then
            DisableAllControlActions(0)
            SetPlayerControl(PlayerId(), false, 0)
        else
            SetPlayerControl(PlayerId(), true, 0)
        end
    end,
    function(currentValue, nextValue)
        return currentValue == false or nextValue == false
    end)
