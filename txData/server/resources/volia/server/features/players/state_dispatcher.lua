-- Єдина точка атомарної зміни player state.

VoliaPlayerStateDispatcher = {}

local writableKeys = {
    lifecycle = true,
    authorization = true,
    authorizationFailure = true,
    spawnStatus = true,
    accessProfile = true,
    worldArea = true
}

local function canTransition(stateKey, currentValue, nextValue)
    local definition = VoliaPlayerStateDefinitions[stateKey]
    if definition == nil then
        return false
    end

    local allowed = definition[currentValue]
    return allowed ~= nil and allowed[nextValue] == true
end

local function setNestedValue(state, key, value)
    if key == "spawnStatus" then
        state.spawn.status = value
        return "spawn.status"
    end

    if key == "accessProfile" then
        state.world.accessProfile = value
        return "world.accessProfile"
    end

    if key == "worldArea" then
        state.world.area = value
        return "world.area"
    end

    state[key] = value
    return key
end

local function getCurrentValue(state, key)
    if key == "spawnStatus" then
        return state.spawn.status
    end

    if key == "accessProfile" then
        return state.world.accessProfile
    end

    if key == "worldArea" then
        return state.world.area
    end

    return state[key]
end

function VoliaPlayerStateDispatcher.apply(playerSource, changes, reason)
    local currentState = VoliaPlayerStateStore.get(playerSource)
    if currentState == nil then
        return false, "Стан гравця ще не ініціалізований"
    end

    if type(changes) ~= "table" then
        return false, "Зміни стану мають бути таблицею"
    end

    local nextState = VoliaPlayerStateStore.get(playerSource)
    local changed = false

    for key, nextValue in pairs(changes) do
        if writableKeys[key] ~= true then
            return false, ("Невідоме або недоступне поле player state: '%s'"):format(tostring(key))
        end
        if (key == "accessProfile" or key == "worldArea") and type(nextValue) ~= "string" then
            return false, ("Поле player state '%s' має бути рядком"):format(key)
        end

        local currentValue = getCurrentValue(currentState, key)
        if currentValue ~= nextValue then
            local stateKey = key
            if key == "spawnStatus" then
                stateKey = "spawn"
            end

            if VoliaPlayerStateDefinitions[stateKey] ~= nil
                and not canTransition(stateKey, currentValue, nextValue) then
                return false, ("Недозволений перехід player state '%s': '%s' → '%s'")
                    :format(key, tostring(currentValue), tostring(nextValue))
            end

            setNestedValue(nextState, key, nextValue)
            changed = true
        end
    end

    if not changed then
        return false, "Стан гравця вже актуальний"
    end

    nextState.revision = VoliaPlayerSession.nextStateRevision(playerSource)
    nextState.updatedAt = os.time()
    VoliaPlayerStateStore.set(playerSource, nextState)
    VoliaStateSynchronizer.sendPlayerSnapshot(playerSource)

    print(('[Volia] Стан гравця %s змінено%s')
        :format(tostring(playerSource), reason and (": " .. reason) or ""))

    return true, nextState
end

---Змінює тимчасову модель гравця. Значення nil відновлює базову модель персонажа.
---@param playerSource integer
---@param modelOverride string|nil
---@param reason string|nil
---@return boolean, string|table
function VoliaPlayerStateDispatcher.setRuntimeModelOverride(playerSource, modelOverride, reason)
    if modelOverride ~= nil and not VoliaContracts.isNonEmptyString(modelOverride, 256) then
        return false, "Тимчасова модель має бути непорожнім assetId"
    end

    local currentState = VoliaPlayerStateStore.get(playerSource)
    if currentState == nil then
        return false, "Стан гравця ще не ініціалізований"
    end

    if currentState.runtimeAppearance.modelOverride == modelOverride then
        return false, "Тимчасова модель вже має це значення"
    end

    local nextState = VoliaPlayerStateStore.get(playerSource)
    nextState.runtimeAppearance.modelOverride = modelOverride
    nextState.revision = VoliaPlayerSession.nextStateRevision(playerSource)
    nextState.updatedAt = os.time()
    VoliaPlayerStateStore.set(playerSource, nextState)
    VoliaStateSynchronizer.sendPlayerSnapshot(playerSource)

    print(('[Volia] Тимчасова модель гравця %s %s%s')
        :format(
            tostring(playerSource),
            modelOverride == nil and "скинута" or ("встановлена: " .. modelOverride),
            reason and ("; причина: " .. reason) or ""))

    return true, nextState
end
