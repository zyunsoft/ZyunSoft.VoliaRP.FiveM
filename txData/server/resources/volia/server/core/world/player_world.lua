-- Явні операції переміщення гравця між ізольованим preview-світом
-- та звичайним ігровим світом. Player state описує результат операції,
-- але не запускає routing bucket самостійно.

VoliaPlayerWorld = {}

local publicDimension = {
    id = 0,
    type = "public",
    owner = nil
}

local function copyDimension(dimension)
    return {
        id = dimension.id,
        type = dimension.type,
        owner = dimension.owner
    }
end

local function currentDimension(playerSource)
    local state = VoliaPlayerStateStore.get(playerSource)
    return state and state.world and state.world.dimension or nil
end

local function move(playerSource, dimension, area, accessProfile, reason)
    if type(playerSource) ~= "number" or type(dimension) ~= "table" then
        return false, "Некоректні параметри переміщення гравця"
    end

    local previous = currentDimension(playerSource)
    SetPlayerRoutingBucket(playerSource, dimension.id)

    local changed, result = VoliaPlayerStateDispatcher.setWorld(playerSource, {
        area = area,
        accessProfile = accessProfile,
        dimension = copyDimension(dimension),
        bucket = dimension.id
    }, reason)

    if not changed and result ~= "Світ гравця вже актуальний" then
        if previous ~= nil then
            SetPlayerRoutingBucket(playerSource, previous.id)
        end
        return false, result
    end

    if previous ~= nil and previous.id ~= dimension.id then
        VoliaDimensionManager.release(previous.id)
    end

    return true, result
end

function VoliaPlayerWorld.enterCharacterPreview(playerSource)
    local current = currentDimension(playerSource)
    if current ~= nil and current.type == "character_preview" then
        SetPlayerRoutingBucket(playerSource, current.id)
        return true, "Світ preview вже активний"
    end

    local state = VoliaPlayerStateStore.get(playerSource)
    if state ~= nil and state.spawn ~= nil and state.spawn.status == "spawned" then
        local reset, resetResult = VoliaPlayerStateDispatcher.apply(
            playerSource,
            { spawnStatus = "not_spawned" },
            "персонаж повертається до редактора")
        if not reset and resetResult ~= "Стан гравця вже актуальний" then
            return false, resetResult
        end
    end

    local dimension = VoliaDimensionManager.allocate("character_preview", playerSource)
    local changed, result = move(
        playerSource,
        dimension,
        "character_creation",
        "character_editor",
        "перехід до редактора персонажа")
    if not changed and result ~= "Світ гравця вже актуальний" then
        VoliaDimensionManager.release(dimension.id)
    end
    return changed, result
end

function VoliaPlayerWorld.enterCharacterSelection(playerSource)
    local current = currentDimension(playerSource)
    if current ~= nil and current.type == "personal" then
        SetPlayerRoutingBucket(playerSource, current.id)
        return VoliaPlayerStateDispatcher.setWorld(playerSource, {
            area = "character_selection",
            accessProfile = "character_selection",
            dimension = copyDimension(current),
            bucket = current.id
        }, "перехід до вибору персонажа")
    end

    local dimension = VoliaDimensionManager.allocate("personal", playerSource)
    local changed, result = move(
        playerSource,
        dimension,
        "character_selection",
        "character_selection",
        "перехід до вибору персонажа")
    if not changed and result ~= "Світ гравця вже актуальний" then
        VoliaDimensionManager.release(dimension.id)
    end
    return changed, result
end

function VoliaPlayerWorld.enterGameplay(playerSource)
    local changed, result = move(
        playerSource,
        publicDimension,
        "gameplay",
        "player",
        "перехід до ігрового світу")
    if not changed and result ~= "Світ гравця вже актуальний" then
        return false, result
    end

    local state = VoliaPlayerStateStore.get(playerSource)
    local currentSpawnStatus = state and state.spawn and state.spawn.status or nil
    if currentSpawnStatus == "spawned" then
        return true, "Персонаж уже знаходиться в ігровому світі"
    end

    local spawned, spawnResult = VoliaPlayerStateDispatcher.apply(
        playerSource,
        { spawnStatus = "spawning" },
        "підготовка появи персонажа")
    if not spawned and spawnResult ~= "Стан гравця вже актуальний" then
        return false, spawnResult
    end

    local ready, readyResult = VoliaPlayerStateDispatcher.apply(
        playerSource,
        { spawnStatus = "spawned" },
        "персонаж допущений до гри")
    if not ready and readyResult ~= "Стан гравця вже актуальний" then
        return false, readyResult
    end

    return true, readyResult
end
