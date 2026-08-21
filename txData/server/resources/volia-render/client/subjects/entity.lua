VoliaPreviewSubjectEntity = {}

---@param modelName string
---@return integer?, string?
function VoliaPreviewSubjectEntity.requestModel(modelName)
    if not VoliaPreviewActor.requestModel(modelName) then
        return nil, ('Не вдалося завантажити модель %s'):format(tostring(modelName))
    end
    return joaat(modelName)
end

---@param entity integer
---@return boolean
function VoliaPreviewSubjectEntity.prepareEntity(entity)
    if entity == nil or entity == 0 or not DoesEntityExist(entity) then return false end
    SetEntityAsMissionEntity(entity, true, true)
    FreezeEntityPosition(entity, true)
    SetEntityVelocity(entity, 0.0, 0.0, 0.0)
    SetEntityInvincible(entity, true)
    SetEntityVisible(entity, true, false)
    SetEntityAlpha(entity, 255, false)
    SetEntityCollision(entity, false, false)
    SetEntityCompletelyDisableCollision(entity, true, false)
    SetEntityDynamic(entity, false)
    return true
end

---@param subject VoliaPreviewSubjectContext
function VoliaPreviewSubjectEntity.cleanup(subject)
    local entity = subject and subject.entity
    if entity ~= nil and entity ~= 0 and DoesEntityExist(entity) then
        SetEntityAsMissionEntity(entity, true, true)
        DeleteEntity(entity)
    end
    if subject ~= nil then subject.entity = 0 end
end
