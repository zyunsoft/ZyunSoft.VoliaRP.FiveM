---@class VoliaPreviewSubjectContext
---@field entity integer

---@class VoliaPreviewSubjectAdapter
---@field create fun(scenario: VoliaPreviewScenario): VoliaPreviewSubjectContext?
---@field enforce? fun(context: VoliaPreviewSubjectContext, scenario: VoliaPreviewScenario)
---@field cameraTarget fun(context: VoliaPreviewSubjectContext, scenario: VoliaPreviewScenario): vector3, vector3
---@field cleanup fun(context: VoliaPreviewSubjectContext, scenario: VoliaPreviewScenario)

---@type table<string, VoliaPreviewSubjectAdapter>
VoliaPreviewSubjects = {}

---@param subjectType string
---@param adapter VoliaPreviewSubjectAdapter
function VoliaRegisterPreviewSubject(subjectType, adapter)
    assert(type(subjectType) == 'string' and subjectType ~= '')
    assert(type(adapter) == 'table' and type(adapter.create) == 'function')
    assert(type(adapter.cameraTarget) == 'function' and type(adapter.cleanup) == 'function')
    assert(VoliaPreviewSubjects[subjectType] == nil, ('Duplicate preview subject adapter: %s'):format(subjectType))
    VoliaPreviewSubjects[subjectType] = adapter
end
