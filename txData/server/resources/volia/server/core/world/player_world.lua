-- Routing bucket змінюється до оновлення canonical player state.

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
    if current ~= nil and current.id ~= 0 and current.owner == playerSource then
        SetPlayerRoutingBucket(playerSource, current.id)
        return VoliaPlayerStateDispatcher.setWorld(playerSource, {
            area = "character_creation",
            accessProfile = "character_editor",
            dimension = copyDimension(current),
            bucket = current.id
        }, "перехід до редактора персонажа")
    end

    local dimension = VoliaDimensionManager.allocatePersonal(playerSource)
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
    if current ~= nil and current.id ~= 0 and current.owner == playerSource then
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
    local state = VoliaPlayerStateStore.get(playerSource)
    if state == nil or state.spawn == nil or state.spawn.status ~= "spawned" then
        return false, "Появу гравця ще не завершено"
    end

    local changed, result = move(
        playerSource,
        publicDimension,
        "gameplay",
        "player",
        "перехід до ігрового світу")
    if not changed and result ~= "Світ гравця вже актуальний" then
        return false, result
    end

    return true, result
end
