-- Єдина точка зміни server-side resource state.

VoliaStateDispatcher = {}

local function canTransition(stateKey, currentValue, nextValue)
    local stateDefinition = VoliaStateDefinitions[stateKey]
    if stateDefinition == nil then
        return false
    end

    local allowedTransitions = stateDefinition[currentValue]
    return allowedTransitions ~= nil and allowedTransitions[nextValue] == true
end

function VoliaStateDispatcher.transition(stateKey, nextValue, reason)
    local currentValue = VoliaServerState.getValue(stateKey)

    if currentValue == nextValue then
        return false, "Стан вже має це значення"
    end

    if not canTransition(stateKey, currentValue, nextValue) then
        return false, ("Недозволений перехід стану '%s': '%s' → '%s'")
            :format(stateKey, currentValue, nextValue)
    end

    VoliaServerState.setValue(stateKey, nextValue)
    VoliaServerState.setValue("revision", VoliaServerState.getValue("revision") + 1)
    VoliaServerState.setValue("updatedAt", os.time())

    local snapshot = VoliaServerState.getSnapshot()
    TriggerClientEvent("volia:state:snapshot", -1, snapshot)

    print(("[Volia] Стан '%s' змінено: '%s' → '%s'%s")
        :format(stateKey, currentValue, nextValue, reason and ("; причина: " .. reason) or ""))

    return true, snapshot
end

function VoliaStateDispatcher.setError(errorKey, error)
    local errors = VoliaServerState.getValue("errors") or {}
    local nextErrors = {}

    for key, value in pairs(errors) do
        nextErrors[key] = value
    end

    nextErrors[errorKey] = error
    VoliaServerState.setValue("errors", nextErrors)
    VoliaServerState.setValue("revision", VoliaServerState.getValue("revision") + 1)
    VoliaServerState.setValue("updatedAt", os.time())

    local snapshot = VoliaServerState.getSnapshot()
    TriggerClientEvent("volia:state:snapshot", -1, snapshot)

    return snapshot
end

function VoliaStateDispatcher.clearError(errorKey)
	local errors = VoliaServerState.getValue("errors") or {}
	if errors[errorKey] == nil then
		return VoliaServerState.getSnapshot()
	end

    return VoliaStateDispatcher.setError(errorKey, nil)
end
