
VoliaPlayerGuardPolicy.register(
    "guest",
    function(state)
        return state.lifecycle == "guest"
            and state.world ~= nil
            and state.world.accessProfile == "guest"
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
