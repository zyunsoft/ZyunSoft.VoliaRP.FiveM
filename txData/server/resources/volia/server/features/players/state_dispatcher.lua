-- Єдина точка атомарної зміни player state.

VoliaPlayerStateDispatcher = {}

local writableKeys = {
    lifecycle = true,
    authorization = true,
    authorizationFailure = true,
    spawnStatus = true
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

    state[key] = value
    return key
end

local function getCurrentValue(state, key)
    if key == "spawnStatus" then
        return state.spawn.status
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

---Атомарно замінює всю projection персонажа, включно з очищенням nullable-полів.
---Це не дозволяє UI побачити проміжні комбінації status/draft/version/gender.
---@param playerSource integer
---@param character table
---@param reason string|nil
---@return boolean, VoliaPlayerState|string
function VoliaPlayerStateDispatcher.setCharacter(playerSource, character, reason)
    local currentState = VoliaPlayerStateStore.get(playerSource)
    if currentState == nil then
        return false, "Стан гравця ще не ініціалізований"
    end
    local hasDraft = type(character) == "table" and character.draftId ~= nil
    local validDraft = type(character) == "table"
        and ((character.draftId == nil and character.draftVersion == nil)
            or (type(character.draftId) == "number" and character.draftId > 0
                and character.draftId % 1 == 0
                and type(character.draftVersion) == "number" and character.draftVersion > 0
                and character.draftVersion % 1 == 0))
    if type(character) ~= "table"
        or VoliaPlayerStateDefinitions.character[character.status] == nil
        or not validDraft
        or (character.gender ~= nil and character.gender ~= 1 and character.gender ~= 2)
        or ((character.status == "editing" or character.status == "naming") and not hasDraft)
        or ((character.status == "none" or character.status == "gender_selection" or character.status == "selected") and hasDraft)
        or ((character.status == "none" or character.status == "gender_selection") and character.gender ~= nil)
        or ((character.status == "ready" or character.status == "selected") and character.gender == nil) then
        return false, "Projection стану персонажа некоректна"
    end

    local current = currentState.character
    if current.status ~= character.status
        and not canTransition("character", current.status, character.status) then
        return false, ("Недозволений перехід player state 'characterStatus': '%s' → '%s'")
            :format(tostring(current.status), tostring(character.status))
    end
    if current.status == character.status
        and current.draftId == character.draftId
        and current.draftVersion == character.draftVersion
        and current.gender == character.gender then
        return false, "Стан гравця вже актуальний"
    end

    currentState.character = {
        status = character.status,
        draftId = character.draftId,
        draftVersion = character.draftVersion,
        gender = character.gender
    }
    currentState.revision = VoliaPlayerSession.nextStateRevision(playerSource)
    currentState.updatedAt = os.time()
    VoliaPlayerStateStore.set(playerSource, currentState)
    VoliaStateSynchronizer.sendPlayerSnapshot(playerSource)

    print(('[Volia] Стан персонажа гравця %s змінено%s')
        :format(tostring(playerSource), reason and (": " .. reason) or ""))
    return true, currentState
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
