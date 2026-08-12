-- Політика початкового guest/not_spawned стану.

VoliaPlayerGuardPolicy.register(
    "guest_not_spawned",
    function(state)
        return state.lifecycle == "guest"
            and state.world ~= nil
            and state.world.accessProfile == "guest"
            and state.spawn ~= nil
            and state.spawn.status == "not_spawned"
    end,
    "restricted",
    {
        ["player.controls"] = false,
        ["entity.freeze"] = true,
        ["entity.visible"] = false,
        ["entity.collision"] = false,
        ["entity.invincible"] = true,
        ["interface.focus"] = "exclusive"
    })
