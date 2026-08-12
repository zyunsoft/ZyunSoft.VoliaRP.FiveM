-- Реєстр універсальних клієнтських ефектів стану.

VoliaPlayerEffectRegistry = {}

local handlers = {}

function VoliaPlayerEffectRegistry.register(name, defaultValue, apply, merge)
    assert(type(name) == "string" and name ~= "", "Назва effect не може бути порожньою")
    assert(type(apply) == "function", "Apply effect має бути функцією")
    assert(handlers[name] == nil, ("Effect вже зареєстрований: %s"):format(name))

    handlers[name] = {
        defaultValue = defaultValue,
        apply = apply,
        merge = merge or function(_, nextValue)
            return nextValue
        end
    }
end

function VoliaPlayerEffectRegistry.get(name)
    return handlers[name]
end

function VoliaPlayerEffectRegistry.merge(name, currentValue, nextValue)
    local handler = handlers[name]
    assert(handler ~= nil, ("Effect не зареєстрований: %s"):format(name))

    if currentValue == nil then
        return nextValue
    end

    return handler.merge(currentValue, nextValue)
end

function VoliaPlayerEffectRegistry.getNames()
    local names = {}
    for name in pairs(handlers) do
        names[#names + 1] = name
    end

    return names
end
