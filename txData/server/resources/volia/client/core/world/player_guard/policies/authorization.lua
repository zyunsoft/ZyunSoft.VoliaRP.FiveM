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
    "character_editor",
    function(state)
        return state.lifecycle == "authorized"
            and state.authorization == "authorized"
            and state.character ~= nil
            and (state.character.status == "editing" or state.character.status == "naming")
    end,
    "restricted",
    {
        ["player.controls"] = false,
        ["entity.freeze"] = true,
        ["entity.visible"] = true,
        ["entity.collision"] = true,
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
            and (state.character == nil
                or (state.character.status ~= "editing" and state.character.status ~= "naming"))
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
