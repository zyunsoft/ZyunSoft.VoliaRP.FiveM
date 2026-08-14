-- Server-side сховище станів гравців.

VoliaPlayerStateStore = {}

local states = {}

local function clone(source)
    local result = {}

    for key, value in pairs(source) do
        result[key] = type(value) == "table" and clone(value) or value
    end

    return result
end

function VoliaPlayerStateStore.get(playerSource)
    local playerState = states[playerSource]
    if playerState == nil then
        return nil
    end

    return clone(playerState)
end

function VoliaPlayerStateStore.set(playerSource, playerState)
    assert(VoliaContracts.isPlayerState(playerState), "Стан гравця не відповідає runtime-контракту")
    states[playerSource] = clone(playerState)
end

function VoliaPlayerStateStore.remove(playerSource)
    states[playerSource] = nil
end

function VoliaPlayerStateStore.exists(playerSource)
    return states[playerSource] ~= nil
end
