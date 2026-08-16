VoliaPreviewRunner = {}

---@class VoliaPreviewRunnerState
---@field jobId integer?
---@field startPending boolean
---@field scenario VoliaPreviewScenario?
---@field adapter VoliaPreviewSubjectAdapter?
---@field subject VoliaPreviewSubjectContext?

---@type VoliaPreviewRunnerState
local state = { jobId = nil, startPending = false, scenario = nil, adapter = nil, subject = nil }

local function fail(message, jobId)
    local activeJobId = jobId or state.jobId
    if activeJobId ~= nil then TriggerServerEvent('volia:preview-generator:error', activeJobId, message) end
end

local function createSubject()
    local scenario = state.scenario
    if scenario == nil then return nil, 'Сценарій не активний' end
    local adapter = VoliaPreviewSubjects[scenario.subject.type]
    if adapter == nil then return nil, 'Не знайдено адаптер ' .. tostring(scenario.subject.type) end
    local created, subject = pcall(adapter.create, scenario)
    if not created then return nil, tostring(subject) end
    if subject == nil or not DoesEntityExist(subject.entity) then return nil, 'Адаптер не створив entity' end
    state.adapter = adapter
    state.subject = subject
    local prepared, prepareError = pcall(scenario.prepare, subject.entity, subject)
    if not prepared then return nil, tostring(prepareError) end
    if type(adapter.enforce) == 'function' then
        local enforced, enforceError = pcall(adapter.enforce, subject, scenario)
        if not enforced then return nil, tostring(enforceError) end
    end
    return subject
end

local function enforceScenario(jobId, scenarioId)
    CreateThread(function()
        while state.jobId == jobId and state.scenario ~= nil and state.scenario.id == scenarioId do
            local scenario = state.scenario
            local adapter = state.adapter
            local subject = state.subject
            if scenario == nil or adapter == nil or subject == nil then return end
            VoliaPreviewWorld.enforce(scenario.stage)
            if type(adapter.enforce) == 'function' then
                local enforced, enforceError = pcall(adapter.enforce, subject, scenario)
                if not enforced then
                    fail('Помилка фіксації об’єкта: ' .. tostring(enforceError))
                    return
                end
            end
            if scenario.subject.disableControls then DisableAllControlActions(0) end
            Wait(0)
        end
    end)
end

local function cleanupSubject()
    local subject = state.subject
    if subject == nil then return end
    local scenario = state.scenario
    local adapter = state.adapter
    if scenario ~= nil and type(scenario.cleanup) == 'function' then
        pcall(scenario.cleanup, subject.entity, subject)
    end
    if adapter ~= nil and scenario ~= nil then
        pcall(adapter.cleanup, subject, scenario)
    end
    state.adapter = nil
    state.subject = nil
end

function VoliaPreviewRunner.isRunning()
    return state.startPending or state.jobId ~= nil
end

function VoliaPreviewRunner.reserve()
    if VoliaPreviewRunner.isRunning() then return false end
    state.startPending = true
    CreateThread(function()
        Wait(10000)
        if state.startPending and state.jobId == nil then
            state.startPending = false
            VoliaPreviewInterface.status('Сервер не відповів на запуск сценарію')
        end
    end)
    return true
end

function VoliaPreviewRunner.scenarioList()
    local result = {}
    for id, scenario in pairs(VoliaPreviewScenarios) do
        result[#result + 1] = { id = id, label = scenario.label }
    end
    table.sort(result, function(left, right) return left.label < right.label end)
    return result
end

function VoliaPreviewRunner.stop()
    VoliaPreviewCapture.reset()
    VoliaPreviewCamera.stop()
    cleanupSubject()
    VoliaPreviewWorld.leave()
    state.jobId = nil
    state.startPending = false
    state.scenario = nil
    state.adapter = nil
    state.subject = nil
end

RegisterNetEvent('volia:preview-generator:discover', function(jobId, scenarioId)
    local scenario = VoliaPreviewScenarios[scenarioId]
    if scenario == nil then
        fail('Невідомий сценарій', jobId)
        return
    end

    VoliaPreviewCamera.stop()
    cleanupSubject()
    VoliaPreviewWorld.transition()
    state.jobId = jobId
    state.startPending = false
    state.scenario = scenario
    VoliaPreviewInterface.close()
    VoliaPreviewInterface.progress(0, 0)
    VoliaPreviewWorld.enter(scenario.stage)

    local subject, subjectError = createSubject()
    if subject == nil then
        fail('Не вдалося підготувати об’єкт сценарію: ' .. tostring(subjectError))
        return
    end
    local adapter = state.adapter
    if adapter == nil then
        fail('Адаптер сценарію втрачено')
        return
    end
    local targeted, target, forward = pcall(adapter.cameraTarget, subject, scenario)
    if not targeted then
        fail('Не вдалося визначити камеру: ' .. tostring(target))
        return
    end
    VoliaPreviewCamera.start(target, forward, scenario.stage.camera)
    VoliaPreviewWorld.enforce(scenario.stage)
    enforceScenario(jobId, scenarioId)

    local catalogued, catalog = pcall(scenario.catalog, subject.entity, subject)
    if not catalogued or type(catalog) ~= 'table' or #catalog == 0 then
        fail('Сценарій повернув некоректний каталог: ' .. tostring(catalog))
        return
    end
    TriggerServerEvent('volia:preview-generator:catalog', jobId, scenarioId, catalog)
end)

RegisterNetEvent('volia:preview-generator:capture', function(jobId, item, total, current)
    local scenario = state.scenario
    local subject = state.subject
    local adapter = state.adapter
    if state.jobId ~= jobId or scenario == nil or subject == nil or adapter == nil then
        fail('Стан сценарію втрачено')
        return
    end
	if current == 1 then
        Wait(scenario.capture.initialSettleTime or 1000)
    end
    local applied, applyError = pcall(scenario.apply, subject.entity, item, subject)
    if not applied then
        fail('Не вдалося застосувати варіант: ' .. tostring(applyError))
        return
    end
    if type(adapter.enforce) == 'function' then
        local enforced, enforceError = pcall(adapter.enforce, subject, scenario)
        if not enforced then
            fail('Не вдалося зафіксувати об’єкт: ' .. tostring(enforceError))
            return
        end
    end
    Wait(scenario.capture.settleTime or 100)
    VoliaPreviewInterface.progress(current, total)
    TriggerServerEvent('volia:preview-generator:ready', jobId, item)
end)

RegisterNetEvent('volia:preview-generator:take-capture', function(jobId, item, capture)
    if state.jobId ~= jobId or not VoliaPreviewCapture.request(jobId, item, capture) then
        fail('Не вдалося запустити захоплення кадру')
    end
end)

RegisterNetEvent('volia:preview-generator:busy', function(message)
    state.startPending = false
    VoliaPreviewInterface.status(message or 'Генератор уже зайнятий')
end)

RegisterNetEvent('volia:preview-generator:finish', function(jobId, message)
    if state.jobId ~= jobId then return end
    VoliaPreviewRunner.stop()
    local result = message or 'Генерацію завершено'
    VoliaPreviewInterface.complete(result, VoliaPreviewRunner.scenarioList())
    print(('[Volia previews] %s'):format(result))
end)
