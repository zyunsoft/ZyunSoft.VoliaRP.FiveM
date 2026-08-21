local function create(settings)
    if type(settings) ~= 'table' or type(settings.position) ~= 'table' then
        return nil, 'Некоректна позиція vehicle-суб’єкта'
    end
    local position = settings.position
    if type(position.x) ~= 'number' or type(position.y) ~= 'number' or type(position.z) ~= 'number' or type(position.heading) ~= 'number' then
        return nil, 'Некоректна позиція vehicle-суб’єкта'
    end
    local modelHash, modelError = VoliaPreviewSubjectEntity.requestModel(settings.model)
    if modelHash == nil then return nil, modelError end

    VoliaPreviewWorld.loadAt(position, settings.streaming)
    local vehicle = CreateVehicle(modelHash, position.x, position.y, position.z, position.heading, false, false)
    SetModelAsNoLongerNeeded(modelHash)
    if vehicle == nil or vehicle == 0 or not DoesEntityExist(vehicle) then
        if vehicle ~= nil and vehicle ~= 0 and DoesEntityExist(vehicle) then DeleteEntity(vehicle) end
        return nil, 'Не вдалося створити vehicle-суб’єкт'
    end
    if not VoliaPreviewWorld.loadAt(position, settings.streaming, vehicle) then
        VoliaPreviewSubjectEntity.cleanup({ entity = vehicle })
        return nil, 'Не вдалося завантажити сцену для vehicle-суб’єкта'
    end
    SetVehicleOnGroundProperly(vehicle)
    if not VoliaPreviewSubjectEntity.prepareEntity(vehicle) then
        VoliaPreviewSubjectEntity.cleanup({ entity = vehicle })
        return nil, 'Не вдалося підготувати vehicle-суб’єкт'
    end
    return { entity = vehicle, type = 'vehicle', owned = true }
end

VoliaRegisterPreviewSubject('vehicle', {
    create = create,
    cleanup = VoliaPreviewSubjectEntity.cleanup
})
