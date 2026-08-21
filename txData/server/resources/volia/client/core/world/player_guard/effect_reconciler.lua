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
            local applied, errorMessage = pcall(handler.apply, desiredValue)
            if applied then
                nextEffects[effectName] = desiredEffects[effectName]
            else
                nextEffects[effectName] = previousEffects[effectName]
                print(("[Volia] Не вдалося застосувати player effect '%s': %s")
                    :format(effectName, tostring(errorMessage)))
            end
        end
    end

    return nextEffects
end
