-- Єдине server-side сховище canonical resource state.

VoliaServerState = {}

local state = VoliaCreateInitialState()

local function clone(source)
    local result = {}

    for key, value in pairs(source) do
        result[key] = value
    end

    return result
end

function VoliaServerState.getSnapshot()
    return clone(state)
end

function VoliaServerState.replace(nextState)
    assert(type(nextState) == "table", "Стан ресурсу має бути таблицею")
    state = clone(nextState)
end

function VoliaServerState.getValue(key)
    return state[key]
end

function VoliaServerState.setValue(key, value)
    state[key] = value
end
