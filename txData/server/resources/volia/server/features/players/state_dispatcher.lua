-- Єдина точка атомарної зміни player state.

VoliaPlayerStateDispatcher = {}

local writableKeys = {
    lifecycle = true,
    authorization = true,
    authorizationFailure = true,
    spawnStatus = true,
    accessProfile = true,
    worldArea = true,
    characterStatus = true,
    characterDraftId = true,
    characterDraftVersion = true,
    characterGender = true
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

    if key == "characterStatus" then
        state.character.status = value
        return "character.status"
    end

    if key == "characterDraftId" then
        state.character.draftId = value
        return "character.draftId"
    end

    if key == "characterDraftVersion" then
        state.character.draftVersion = value
        return "character.draftVersion"
    end

    if key == "characterGender" then
        state.character.gender = value
        return "character.gender"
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

    if key == "characterStatus" then
        return state.character.status
    end

    if key == "characterDraftId" then
        return state.character.draftId
    end

    if key == "characterDraftVersion" then
        return state.character.draftVersion
    end

    if key == "characterGender" then
        return state.character.gender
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
        if (key == "accessProfile" or key == "worldArea" or key == "characterStatus")
            and type(nextValue) ~= "string" then
            return false, ("Поле player state '%s' має бути рядком"):format(key)
        end
        if key == "characterDraftId" and nextValue ~= nil and type(nextValue) ~= "number" then
            return false, "Поле player state 'characterDraftId' має бути числом або nil"
        end
        if key == "characterDraftVersion" and nextValue ~= nil and type(nextValue) ~= "number" then
            return false, "Поле player state 'characterDraftVersion' має бути числом або nil"
        end
        if key == "characterGender" and nextValue ~= nil
            and nextValue ~= 1 and nextValue ~= 2 then
            return false, "Поле player state 'characterGender' має бути 1, 2 або nil"
        end

        local currentValue = getCurrentValue(currentState, key)
        if currentValue ~= nextValue then
            local stateKey = key
            if key == "spawnStatus" then
                stateKey = "spawn"
            elseif key == "characterStatus" then
                stateKey = "character"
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

---Оновлює лише опис поточного світу гравця.
---
---Routing bucket змінюється окремим world workflow, а цей метод оновлює
---canonical player state після успішного переміщення. Так телепортація не
---залежить від довільного client state і не ховається всередині переходу UI.
---@param playerSource integer
---@param world table
---@param reason string|nil
---@return boolean, VoliaPlayerState|string
function VoliaPlayerStateDispatcher.setWorld(playerSource, world, reason)
    local currentState = VoliaPlayerStateStore.get(playerSource)
    if currentState == nil then
        return false, "Стан гравця ще не ініціалізований"
    end

    if type(world) ~= "table"
        or type(world.area) ~= "string"
        or type(world.accessProfile) ~= "string"
        or type(world.dimension) ~= "table"
        or type(world.dimension.id) ~= "number"
        or type(world.dimension.type) ~= "string"
        or type(world.bucket) ~= "number" then
        return false, "Опис світу гравця некоректний"
    end

    local currentWorld = currentState.world
    local sameDimension = currentWorld.dimension.id == world.dimension.id
        and currentWorld.dimension.type == world.dimension.type
        and currentWorld.dimension.owner == world.dimension.owner
    if currentWorld.area == world.area
        and currentWorld.accessProfile == world.accessProfile
        and sameDimension
        and currentWorld.bucket == world.bucket then
        return false, "Світ гравця вже актуальний"
    end

    local nextState = currentState
    nextState.world = {
        area = world.area,
        accessProfile = world.accessProfile,
        dimension = {
            id = world.dimension.id,
            type = world.dimension.type,
            owner = world.dimension.owner
        },
        bucket = world.bucket
    }
    nextState.revision = VoliaPlayerSession.nextStateRevision(playerSource)
    nextState.updatedAt = os.time()
    VoliaPlayerStateStore.set(playerSource, nextState)
    VoliaStateSynchronizer.sendPlayerSnapshot(playerSource)

    print(('[Volia] Світ гравця %s змінено%s')
        :format(tostring(playerSource), reason and (": " .. reason) or ""))

    return true, nextState
end

local function clearCharacterField(playerSource, fieldName, reason)
    local currentState = VoliaPlayerStateStore.get(playerSource)
    if currentState == nil or currentState.character == nil or currentState.character[fieldName] == nil then
        return false, "Поле стану персонажа вже очищене"
    end

    currentState.character[fieldName] = nil
    currentState.revision = VoliaPlayerSession.nextStateRevision(playerSource)
    currentState.updatedAt = os.time()
    VoliaPlayerStateStore.set(playerSource, currentState)
    VoliaStateSynchronizer.sendPlayerSnapshot(playerSource)
    print(('[Volia] Поле стану персонажа %s очищено%s')
        :format(fieldName, reason and (": " .. reason) or ""))
    return true, currentState
end

function VoliaPlayerStateDispatcher.clearCharacterDraftId(playerSource, reason)
    return clearCharacterField(playerSource, "draftId", reason)
end

function VoliaPlayerStateDispatcher.clearCharacterDraftVersion(playerSource, reason)
    return clearCharacterField(playerSource, "draftVersion", reason)
end

function VoliaPlayerStateDispatcher.clearCharacterGender(playerSource, reason)
    return clearCharacterField(playerSource, "gender", reason)
end

---Змінює тимчасову модель гравця. Значення nil відновлює базову модель персонажа.
---@param playerSource integer
---@param modelOverride string|nil
---@param reason string|nil
---@return boolean, VoliaPlayerState|string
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

	local nextState = currentState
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
