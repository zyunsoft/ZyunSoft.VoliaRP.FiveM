-- Реєстр політик доступу до світу на основі стану гравця.

VoliaPlayerGuardPolicy = {}
local policies = {}

function VoliaPlayerGuardPolicy.register(name, matcher, mode, effects)
    assert(type(name) == "string" and name ~= "", "Назва політики не може бути порожньою")
    assert(type(matcher) == "function", "Matcher політики має бути функцією")
    assert(type(mode) == "string" and mode ~= "", "Режим політики не може бути порожнім")

    policies[#policies + 1] = {
        name = name,
        matcher = matcher,
        mode = mode,
        effects = effects or {}
    }
end

function VoliaPlayerGuardPolicy.resolve(state)
    if state == nil then
        return nil
    end

    local activePolicies = {}
    local modes = {}
    local effects = {}

    for _, policy in ipairs(policies) do
        if policy.matcher(state) then
            activePolicies[#activePolicies + 1] = policy.name
            modes[policy.mode] = true

            for effectName, effectValue in pairs(policy.effects) do
                effects[effectName] = VoliaPlayerEffectRegistry.merge(
                    effectName,
                    effects[effectName],
                    effectValue)
            end
        end
    end

    if #activePolicies == 0 then
        return nil
    end

    return {
        names = activePolicies,
        modes = modes,
        restricted = modes.restricted == true,
        effects = effects
    }
end
