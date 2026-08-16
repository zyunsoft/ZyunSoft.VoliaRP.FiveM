RegisterNetEvent("volia:player:spawnReady", function(sessionGeneration)
    local playerSource = tonumber(source)
    if type(sessionGeneration) ~= "number"
        or not VoliaPlayerSession.isCurrent(playerSource, sessionGeneration) then
        return
    end

    local state = VoliaPlayerStateStore.get(playerSource)
    local dimension = state and state.world and state.world.dimension or nil
    if state == nil
        or state.spawn == nil
        or state.spawn.status ~= "spawning"
        or type(dimension) ~= "table"
        or dimension.id == 0
        or dimension.owner ~= playerSource then
        return
    end

    VoliaPlayerStateDispatcher.apply(
        playerSource,
        { spawnStatus = "spawned" },
        "початкову появу гравця завершено")
end)
