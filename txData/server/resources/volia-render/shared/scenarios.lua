---@class VoliaPreviewPosition
---@field x number
---@field y number
---@field z number
---@field heading number

---@class VoliaPreviewCamera
---@field distance number
---@field angle? number
---@field pitch? number
---@field height number
---@field targetHeight? number
---@field fov number
---@field settleMs? integer

---@class VoliaPreviewSubjectContext
---@field entity integer
---@field anchor? VoliaPreviewAnchor
---@field type string
---@field owned boolean

---@class VoliaPreviewAnchor
---@field position vector3
---@field heading number

---@class VoliaPreviewPedApi
---@field cameraTarget fun(ped: number, bone: number, heading?: number): vector3, number

---@type VoliaPreviewPedApi
VoliaPreviewPed = VoliaPreviewPed or {}

---@class VoliaPreviewSubjectAdapter
---@field create fun(settings: table): VoliaPreviewSubjectContext?, string?
---@field cleanup fun(subject: VoliaPreviewSubjectContext)

---@type table<string, VoliaPreviewSubjectAdapter>
VoliaPreviewSubjects = VoliaPreviewSubjects or {}

---@class VoliaPreviewWorldApi
---@field useSunnyNoon fun()
---@field useStillClearNoon fun()
---@field resetEnvironment fun()
---@field loadAt fun(location: VoliaPreviewPosition, streaming: table?, ped?: number): boolean
---@field enter fun()
---@field leave fun()
---@field transition fun()

---@type VoliaPreviewWorldApi
VoliaPreviewWorld = VoliaPreviewWorld or {}

---@class VoliaPreviewActorApi
---@field requestModel fun(modelName: string): boolean
---@field applyHeadBlend fun(ped: number, blend: table): boolean
---@field stabilize fun(ped: number): VoliaPreviewAnchor
---@field clearAppearance fun(ped: number)
---@field lockMaleNeutralFace fun(ped: number)
---@field lockFemaleNeutralFace fun(ped: number)
---@field enforce fun(ped: number, anchor?: VoliaPreviewAnchor)
---@field restore fun(ped: number)

---@type VoliaPreviewActorApi
VoliaPreviewActor = VoliaPreviewActor or {}

---@class VoliaPreviewScenario
---@field id string
---@field label string
---@field subject table
---@field camera fun(subject: VoliaPreviewSubjectContext): vector3, number, VoliaPreviewCamera
---@field capture fun(entity: number, item?: table, subject?: VoliaPreviewSubjectContext): table
---@field prepare fun(entity: number, subject: VoliaPreviewSubjectContext): VoliaPreviewAnchor
---@field enforce? fun(entity: number, subject: VoliaPreviewSubjectContext)
---@field beforeCapture? fun(entity: number, item: table, subject: VoliaPreviewSubjectContext)
---@field cleanup? fun(entity: number, subject: VoliaPreviewSubjectContext)
---@field catalog fun(entity: number, subject: VoliaPreviewSubjectContext): table
---@field apply fun(entity: number, item: table, subject: VoliaPreviewSubjectContext)
---@field validate? fun(item: table): boolean
---@field logCatalog? boolean

---@type table<string, VoliaPreviewScenario>
VoliaPreviewScenarios = {}

---@param scenario VoliaPreviewScenario
function VoliaRegisterPreviewScenario(scenario)
    assert(type(scenario) == 'table', 'Preview scenario must be a table')
    assert(type(scenario.id) == 'string' and scenario.id ~= '', 'Preview scenario id is required')
    assert(scenario.id:match('^[%w_-]+$') ~= nil, 'Preview scenario id contains unsafe characters')
    assert(VoliaPreviewScenarios[scenario.id] == nil, ('Duplicate preview scenario: %s'):format(scenario.id))
    assert(type(scenario.subject) == 'table', 'Scenario subject is required')
    assert(type(scenario.subject.type) == 'string' and scenario.subject.type:match('^[%w_-]+$') ~= nil,
        'Scenario subject.type is required')
    assert(type(scenario.camera) == 'function', 'Scenario camera is required')
    assert(type(scenario.capture) == 'function', 'Scenario capture is required')
    assert(type(scenario.prepare) == 'function', 'Scenario prepare is required')
    assert(type(scenario.catalog) == 'function' and type(scenario.apply) == 'function', 'Scenario catalog and apply are required')
    VoliaPreviewScenarios[scenario.id] = scenario
end
