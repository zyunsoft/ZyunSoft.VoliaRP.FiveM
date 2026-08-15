
VoliaPlayerGuardPolicy.register(
    "spawn_not_ready",
    function(state)
        return state.spawn ~= nil and state.spawn.status ~= "spawned"
    end,
    "restricted",
    {
        ["player.controls"] = false,
        ["entity.freeze"] = true
    })
