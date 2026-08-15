-- Клієнтське сховище projection resource state.

VoliaClientState = {}

local state = nil

local function clone(source)
    if type(source) ~= "table" then return source end
    local result = {}
    for key, value in pairs(source) do
        result[key] = clone(value)
    end
    return result
end

function VoliaClientState.getSnapshot()
    return state == nil and nil or clone(state)
end

function VoliaClientState.replace(nextState)
    if not VoliaContracts.isResourceState(nextState) then
        return false
    end

    if state ~= nil and nextState.revision <= state.revision then
        return false
    end

    state = clone(nextState)
    return true
end

VoliaClientPlayerState = {}

local playerState = nil

function VoliaClientPlayerState.getSnapshot()
    return playerState == nil and nil or clone(playerState)
end

function VoliaClientPlayerState.replace(nextState)
    if not VoliaContracts.isPlayerState(nextState) then
        return false
    end

    -- Guest є початком нового підключення. Його не можна відкидати
    -- через revision, що залишився від попередньої сесії гравця.
    if playerState ~= nil
        and nextState.lifecycle == "guest"
        and playerState.lifecycle ~= "guest" then
        playerState = clone(nextState)
        return true
    end

    if playerState ~= nil and nextState.revision <= playerState.revision then
        return false
    end

    playerState = clone(nextState)
    return true
end
