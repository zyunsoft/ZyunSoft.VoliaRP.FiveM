-- Застосовує desired effects і повертає попередньо контрольовані ефекти до default.

VoliaPlayerEffectReconciler = {}

function VoliaPlayerEffectReconciler.reconcile(desiredEffects, previousEffects)
    local nextEffects = {}

    for _, effectName in ipairs(VoliaPlayerEffectRegistry.getNames()) do
        local handler = VoliaPlayerEffectRegistry.get(effectName)
        local desiredValue = desiredEffects[effectName]

        if desiredValue == nil and previousEffects[effectName] ~= nil then
            desiredValue = handler.defaultValue
        end

        if desiredValue ~= nil then
            handler.apply(desiredValue)
            nextEffects[effectName] = desiredEffects[effectName]
        end
    end

    return nextEffects
end
