VoliaPreviewSubjects = VoliaPreviewSubjects or {}

---@param typeName string
---@param adapter VoliaPreviewSubjectAdapter
function VoliaRegisterPreviewSubject(typeName, adapter)
    assert(type(typeName) == 'string' and typeName:match('^[%w_-]+$') ~= nil,
        'Preview subject type is invalid')
    assert(type(adapter) == 'table' and type(adapter.create) == 'function' and type(adapter.cleanup) == 'function',
        'Preview subject adapter must provide create and cleanup')
    assert(VoliaPreviewSubjects[typeName] == nil, ('Duplicate preview subject adapter: %s'):format(typeName))
    VoliaPreviewSubjects[typeName] = adapter
end
