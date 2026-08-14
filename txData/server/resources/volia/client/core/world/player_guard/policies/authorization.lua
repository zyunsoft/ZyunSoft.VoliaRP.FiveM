-- Авторизаційні та системні екрани управляються тим самим state-effect механізмом.

VoliaPlayerGuardPolicy.register(
    "authorization_pending",
    function(state)
        return state.lifecycle == "authenticating"
            and (state.authorization == "pending" or state.authorization == "two_factor_required")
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

VoliaPlayerGuardPolicy.register(
    "character_selection",
    function(state)
        return state.lifecycle == "authorized"
            and state.authorization == "authorized"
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
