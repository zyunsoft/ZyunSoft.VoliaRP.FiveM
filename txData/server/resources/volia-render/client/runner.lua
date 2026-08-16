VoliaPreviewRunner = {}

---@class VoliaPreviewRunnerState
---@field jobId integer?
---@field startPending boolean
---@field scenario VoliaPreviewScenario?
---@field subject VoliaPreviewSubjectContext?

---@type VoliaPreviewRunnerState
local state = { jobId = nil, startPending = false, scenario = nil, subject = nil }

local function fail(message, jobId)
    local activeJobId = jobId or state.jobId
    if activeJobId ~= nil then TriggerServerEvent('volia:preview-generator:error', activeJobId, message) end
end

local function createSubject()
    local scenario = state.scenario
    if scenario == nil then return nil, 'Сценарій не активний' end
    local created, subject, createError = pcall(scenario.create)
    if not created then return nil, tostring(subject) end
    if subject == nil or not DoesEntityExist(subject.entity) then
        return nil, tostring(createError or 'Сценарій не створив entity')
    end
    state.subject = subject
    local prepared, prepareResult = pcall(scenario.prepare, subject.entity, subject)
    if not prepared then return nil, tostring(prepareResult) end
    if type(prepareResult) == 'table' then subject.anchor = prepareResult end
    if type(scenario.enforce) == 'function' then
        local enforced, enforceError = pcall(scenario.enforce, subject.entity, subject)
        if not enforced then return nil, tostring(enforceError) end
    end
    return subject
end

local function enforceScenario(jobId, scenarioId)
    CreateThread(function()
        while state.jobId == jobId and state.scenario ~= nil and state.scenario.id == scenarioId do
            local scenario = state.scenario
            local subject = state.subject
            if scenario == nil or subject == nil then return end
            if type(scenario.enforce) == 'function' then
                local enforced, enforceError = pcall(scenario.enforce, subject.entity, subject)
                if not enforced then
                    fail('Помилка фіксації об’єкта: ' .. tostring(enforceError))
                    return
                end
            end
            Wait(0)
        end
    end)
end

local function cleanupSubject()
    local subject = state.subject
    if subject == nil then return end
    local scenario = state.scenario
    if scenario ~= nil and type(scenario.cleanup) == 'function' then
        pcall(scenario.cleanup, subject.entity, subject)
    end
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
    VoliaPreviewWorld.enter()

    local subject, subjectError = createSubject()
    if subject == nil then
        fail('Не вдалося підготувати об’єкт сценарію: ' .. tostring(subjectError))
        return
    end
    local targeted, target, forward, settings = pcall(scenario.camera, subject)
    if not targeted then
        fail('Не вдалося визначити камеру: ' .. tostring(target))
        return
    end
    local started, cameraError = VoliaPreviewCamera.start(target, forward, settings)
    if not started then
        fail('Не вдалося запустити камеру: ' .. tostring(cameraError))
        return
    end
    enforceScenario(jobId, scenarioId)

    local captured, captureSettings = pcall(scenario.capture, subject.entity, nil, subject)
    if not captured or type(captureSettings) ~= 'table' or not VoliaPreviewCapture.warmup(captureSettings) then
        fail('Не вдалося підготувати захоплення кадру')
        return
    end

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
    if state.jobId ~= jobId or scenario == nil or subject == nil then
        fail('Стан сценарію втрачено')
        return
    end
    local applied, applyError = pcall(scenario.apply, subject.entity, item, subject)
    if not applied then
        fail('Не вдалося застосувати варіант: ' .. tostring(applyError))
        return
    end
    if type(scenario.enforce) == 'function' then
        local enforced, enforceError = pcall(scenario.enforce, subject.entity, subject)
        if not enforced then
            fail('Не вдалося зафіксувати об’єкт: ' .. tostring(enforceError))
            return
        end
    end
    local captured, captureSettings = pcall(scenario.capture, subject.entity, item, subject)
    if not captured or type(captureSettings) ~= 'table' then
        fail('Сценарій повернув некоректні параметри кадру')
        return
    end
    Wait(current == 1 and (captureSettings.initialSettleTime or 1000) or (captureSettings.settleTime or 100))
    if type(scenario.beforeCapture) == 'function' then
        local prepared, prepareError = pcall(scenario.beforeCapture, subject.entity, item, subject)
        if not prepared then
            fail('Не вдалося підготувати кадр: ' .. tostring(prepareError))
            return
        end
    end
    VoliaPreviewInterface.progress(current, total)
    TriggerServerEvent('volia:preview-generator:ready', jobId, item)
end)

RegisterNetEvent('volia:preview-generator:take-capture', function(jobId, item)
    local scenario = state.scenario
    local subject = state.subject
    local captured, captureSettings = false, nil
    if scenario ~= nil and subject ~= nil then
        captured, captureSettings = pcall(scenario.capture, subject.entity, item, subject)
    end
    if state.jobId ~= jobId or not captured or type(captureSettings) ~= 'table'
        or not VoliaPreviewCapture.request(jobId, item, captureSettings) then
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
