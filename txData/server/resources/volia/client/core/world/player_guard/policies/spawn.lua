-- Поки player state не підтвердив повний spawn, персонаж не може рухатися.
-- Це правило діє незалежно від authorization або character feature.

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
