---@class VoliaPreviewPosition
---@field x number
---@field y number
---@field z number
---@field heading number

---@class VoliaPreviewCamera
---@field distance number
---@field offsetX? number
---@field height number
---@field targetHeight? number
---@field fov number
---@field settleMs? integer

---@class VoliaPreviewSubject
---@field type string
---@field gender? 'male'|'female'
---@field model? string
---@field teleport? boolean
---@field freeze? boolean
---@field enforceStaticPose? boolean
---@field invincible? boolean
---@field visible? boolean
---@field alpha? integer
---@field collision? boolean
---@field clearTasks? boolean
---@field blockEvents? boolean
---@field ragdoll? boolean
---@field ambientAnimations? boolean
---@field ambientBaseAnimations? boolean
---@field gestureAnimations? boolean
---@field zeroVelocity? boolean
---@field disableControls? boolean
---@field visemeAnimations? boolean
---@field facial? { dictionary: string, animation: string }
---@field headBlend? { shapeFirst: integer, shapeSecond: integer, shapeThird?: integer, skinFirst: integer, skinSecond: integer, skinThird?: integer, shapeMix: number, skinMix: number, thirdMix?: number }

---@class VoliaPreviewScenario
---@field id string
---@field label string
---@field stage { position: VoliaPreviewPosition, camera: VoliaPreviewCamera, streaming?: { warmupMs?: integer, timeoutMs?: integer, settleMs?: integer }, timeScale?: number }
---@field subject VoliaPreviewSubject
---@field capture { output: string, source?: { encoding?: string, maxWidth?: integer, maxHeight?: integer, quality?: number }, settleTime?: integer, initialSettleTime?: integer, crop?: table }
---@field prepare fun(ped: number)
---@field cleanup? fun(entity: number, subject: table)
---@field catalog fun(ped: number): table
---@field apply fun(ped: number, item: table)
---@field validate? fun(item: table): boolean

---@type table<string, VoliaPreviewScenario>
VoliaPreviewScenarios = {}

---@param scenario VoliaPreviewScenario
function VoliaRegisterPreviewScenario(scenario)
    assert(type(scenario) == 'table', 'Preview scenario must be a table')
    assert(type(scenario.id) == 'string' and scenario.id ~= '', 'Preview scenario id is required')
    assert(scenario.id:match('^[%w_-]+$') ~= nil, 'Preview scenario id contains unsafe characters')
    assert(VoliaPreviewScenarios[scenario.id] == nil, ('Duplicate preview scenario: %s'):format(scenario.id))
    assert(type(scenario.stage) == 'table' and type(scenario.stage.position) == 'table', 'Scenario stage is required')
    assert(type(scenario.stage.camera) == 'table', 'Scenario camera is required')
    assert(type(scenario.stage.camera.distance) == 'number' and scenario.stage.camera.distance > 0, 'Scenario camera distance is invalid')
    assert(type(scenario.stage.camera.height) == 'number', 'Scenario camera height is invalid')
    assert(type(scenario.stage.camera.fov) == 'number' and scenario.stage.camera.fov > 0
        and scenario.stage.camera.fov <= 130, 'Scenario camera FOV is invalid')
    if scenario.stage.timeScale ~= nil then
        assert(type(scenario.stage.timeScale) == 'number' and scenario.stage.timeScale >= 0
            and scenario.stage.timeScale <= 1, 'Scenario time scale is invalid')
    end
    assert(type(scenario.subject) == 'table' and type(scenario.subject.type) == 'string', 'Scenario subject is required')
    assert(type(scenario.capture) == 'table' and type(scenario.capture.output) == 'string', 'Scenario capture is required')
    assert(scenario.capture.output == ('scenarios/%s/images'):format(scenario.id), 'Scenario output must use its own images directory')
    if scenario.capture.source ~= nil then
        assert(type(scenario.capture.source) == 'table', 'Scenario capture source must be a table')
        assert(type(scenario.capture.source.maxWidth) == 'number' and scenario.capture.source.maxWidth >= 1
            and scenario.capture.source.maxWidth <= 7680, 'Scenario source width is invalid')
        assert(type(scenario.capture.source.maxHeight) == 'number' and scenario.capture.source.maxHeight >= 1
            and scenario.capture.source.maxHeight <= 4320, 'Scenario source height is invalid')
    end
    if scenario.capture.crop ~= nil then
        assert(type(scenario.capture.crop) == 'table', 'Scenario crop must be a table')
        assert(type(scenario.capture.crop.width) == 'number' and scenario.capture.crop.width >= 1
            and scenario.capture.crop.width <= 2048, 'Scenario crop width is invalid')
        assert(type(scenario.capture.crop.height) == 'number' and scenario.capture.crop.height >= 1
            and scenario.capture.crop.height <= 2048, 'Scenario crop height is invalid')
    end
    assert(type(scenario.prepare) == 'function', 'Scenario prepare is required')
    assert(type(scenario.catalog) == 'function' and type(scenario.apply) == 'function', 'Scenario catalog and apply are required')
    VoliaPreviewScenarios[scenario.id] = scenario
end
