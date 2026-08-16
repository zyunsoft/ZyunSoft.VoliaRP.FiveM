VoliaPreviewPed = VoliaPreviewPed or {}

local function waitForPlayerModel(modelHash)
    local deadline = GetGameTimer() + 10000
    while GetGameTimer() < deadline do
        local ped = PlayerPedId()
        if DoesEntityExist(ped) and GetEntityModel(ped) == modelHash then return ped end
        Wait(0)
    end
    return nil
end

function VoliaPreviewPed.create(model, position, streaming)
    if not VoliaPreviewActor.requestModel(model) then return nil end
    local modelHash = joaat(model)

    SetPlayerModel(PlayerId(), modelHash)
    local ped = waitForPlayerModel(modelHash)
    SetModelAsNoLongerNeeded(modelHash)
    if ped == nil then return nil, 'Модель персонажа не завантажилася' end

    VoliaPreviewWorld.loadAt(position, streaming)
    NetworkResurrectLocalPlayer(position.x, position.y, position.z, position.heading, true, false)
    Wait(0)
    ped = waitForPlayerModel(modelHash)
    if ped == nil then return nil, 'Пед персонажа недоступний після spawn' end

    FreezeEntityPosition(ped, true)
    SetEntityCoordsNoOffset(ped, position.x, position.y, position.z, false, false, false)
    SetEntityHeading(ped, position.heading)
    SetEntityVelocity(ped, 0.0, 0.0, 0.0)
    local loaded = VoliaPreviewWorld.loadAt(position, streaming, ped)
    if not loaded then
        Wait(1000)
        loaded = VoliaPreviewWorld.loadAt(position, streaming, ped)
    end
    if not loaded then
        FreezeEntityPosition(ped, false)
        return nil, 'Не вдалося завантажити сцену'
    end

    SetEntityCoordsNoOffset(ped, position.x, position.y, position.z, false, false, false)
    SetEntityHeading(ped, position.heading)
    SetEntityVelocity(ped, 0.0, 0.0, 0.0)
    Wait(0)
    return { entity = ped }
end

function VoliaPreviewPed.cameraTarget(ped, bone, heading)
    local target = GetPedBoneCoords(ped, bone, 0.0, 0.0, 0.0)
    return target, heading or GetEntityHeading(ped)
end
