VoliaPreviewPed = VoliaPreviewPed or {}

local function validatePosition(position)
    return type(position) == 'table'
        and type(position.x) == 'number'
        and type(position.y) == 'number'
        and type(position.z) == 'number'
        and type(position.heading) == 'number'
end

local function create(settings)
    if type(settings) ~= 'table' or not validatePosition(settings.position) then
        return nil, 'Некоректна позиція ped-суб’єкта'
    end
    local modelHash, modelError = VoliaPreviewSubjectEntity.requestModel(settings.model)
    if modelHash == nil then return nil, modelError end

    local position = settings.position
    VoliaPreviewWorld.loadAt(position, settings.streaming)
    local ped = CreatePed(4, modelHash, position.x, position.y, position.z, position.heading, false, false)
    SetModelAsNoLongerNeeded(modelHash)
    if ped == nil or ped == 0 or not DoesEntityExist(ped) then
        if ped ~= nil and ped ~= 0 and DoesEntityExist(ped) then DeleteEntity(ped) end
        return nil, 'Не вдалося створити ped-суб’єкт'
    end

    local loaded = VoliaPreviewWorld.loadAt(position, settings.streaming, ped)
    if not loaded then
        VoliaPreviewSubjectEntity.cleanup({ entity = ped })
        return nil, 'Не вдалося завантажити сцену для ped-суб’єкта'
    end
    if not VoliaPreviewSubjectEntity.prepareEntity(ped) then
        VoliaPreviewSubjectEntity.cleanup({ entity = ped })
        return nil, 'Не вдалося підготувати ped-суб’єкт'
    end
    SetEntityCoordsNoOffset(ped, position.x, position.y, position.z, false, false, false)
    SetEntityHeading(ped, position.heading)
    return { entity = ped, type = 'ped', owned = true }
end

function VoliaPreviewPed.cameraTarget(ped, bone, heading)
    local target = GetPedBoneCoords(ped, bone, 0.0, 0.0, 0.0)
    return target, heading or GetEntityHeading(ped)
end

VoliaRegisterPreviewSubject('ped', {
    create = create,
    cleanup = VoliaPreviewSubjectEntity.cleanup
})
