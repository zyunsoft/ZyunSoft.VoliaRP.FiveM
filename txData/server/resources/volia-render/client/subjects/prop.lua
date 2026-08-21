local function create(settings)
    if type(settings) ~= 'table' or type(settings.position) ~= 'table' then
        return nil, 'Некоректна позиція prop-суб’єкта'
    end
    local position = settings.position
    if type(position.x) ~= 'number' or type(position.y) ~= 'number' or type(position.z) ~= 'number' or type(position.heading) ~= 'number' then
        return nil, 'Некоректна позиція prop-суб’єкта'
    end
    local modelHash, modelError = VoliaPreviewSubjectEntity.requestModel(settings.model)
    if modelHash == nil then return nil, modelError end

    VoliaPreviewWorld.loadAt(position, settings.streaming)
    local prop = CreateObjectNoOffset(modelHash, position.x, position.y, position.z, false, false, false)
    SetModelAsNoLongerNeeded(modelHash)
    if prop == nil or prop == 0 or not DoesEntityExist(prop) then
        if prop ~= nil and prop ~= 0 and DoesEntityExist(prop) then DeleteEntity(prop) end
        return nil, 'Не вдалося створити prop-суб’єкт'
    end
    if not VoliaPreviewWorld.loadAt(position, settings.streaming, prop) then
        VoliaPreviewSubjectEntity.cleanup({ entity = prop })
        return nil, 'Не вдалося завантажити сцену для prop-суб’єкта'
    end
    if not VoliaPreviewSubjectEntity.prepareEntity(prop) then
        VoliaPreviewSubjectEntity.cleanup({ entity = prop })
        return nil, 'Не вдалося підготувати prop-суб’єкт'
    end
    SetEntityHeading(prop, position.heading)
    return { entity = prop, type = 'prop', owned = true }
end

VoliaRegisterPreviewSubject('prop', {
    create = create,
    cleanup = VoliaPreviewSubjectEntity.cleanup
})
