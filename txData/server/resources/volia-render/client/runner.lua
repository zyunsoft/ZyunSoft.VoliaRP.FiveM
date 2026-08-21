VoliaPreviewRunner = {}

---@class VoliaPreviewRunnerState
---@field generation integer
---@field jobId integer?
---@field startPending boolean
---@field scenario VoliaPreviewScenario?
---@field adapter VoliaPreviewSubjectAdapter?
---@field subject VoliaPreviewSubjectContext?

---@type VoliaPreviewRunnerState
local state = { generation = 0, jobId = nil, startPending = false, scenario = nil, adapter = nil, subject = nil }

local function isCurrent(jobId, generation)
    return state.jobId == jobId and state.generation == generation
end

local function reportFailure(jobId, generation, message)
    if isCurrent(jobId, generation) then
        TriggerServerEvent('volia:preview-generator:error', jobId, tostring(message):sub(1, 300))
    end
end

local function cleanupSubject()
    local subject = state.subject
    local scenario = state.scenario
    local adapter = state.adapter
    state.subject = nil
    state.adapter = nil
    if subject == nil then return end
    if subject.entity ~= nil and DoesEntityExist(subject.entity) then
        pcall(VoliaPreviewActor.restore, subject.entity)
    end
    if scenario ~= nil and type(scenario.cleanup) == 'function' then
        pcall(scenario.cleanup, subject.entity, subject)
    end
    if adapter ~= nil then pcall(adapter.cleanup, subject) end
end

function VoliaPreviewRunner.stop(notifyServer)
    local jobId = state.jobId
    state.generation = state.generation + 1
    VoliaPreviewActor.cancelModelRequest()
    VoliaPreviewCapture.reset()
    VoliaPreviewCamera.stop()
    cleanupSubject()
    VoliaPreviewWorld.leave()
    state.jobId = nil
    state.startPending = false
    state.scenario = nil
    state.adapter = nil
    state.subject = nil
    if notifyServer and jobId ~= nil then TriggerServerEvent('volia:preview-generator:cancel', jobId) end
end

-- onClientResourceStop викликається вже після зупинки ресурсу. У цей момент
-- заборонено торкатися GTA-native’ів або відправляти події: runtime сам
-- прибирає ресурсо-належні камера, NUI та локальні entity.
function VoliaPreviewRunner.onResourceStop()
    state.generation = state.generation + 1
    VoliaPreviewActor.cancelModelRequest()
    VoliaPreviewCapture.reset()
    state.jobId = nil
    state.startPending = false
    state.scenario = nil
    state.adapter = nil
    state.subject = nil
end

local function abort(jobId, generation, message)
    if not isCurrent(jobId, generation) then return end
    reportFailure(jobId, generation, message)
    VoliaPreviewRunner.stop(false)
    VoliaPreviewInterface.complete('Помилка: ' .. tostring(message), VoliaPreviewRunner.scenarioList())
end

local function createSubject(jobId, generation)
    local scenario = state.scenario
    if scenario == nil then return nil, 'Сценарій не активний' end
    local adapter = VoliaPreviewSubjects[scenario.subject.type]
    if adapter == nil then return nil, 'Не знайдено адаптер ' .. tostring(scenario.subject.type) end

    local created, subject, createError = pcall(adapter.create, scenario.subject)
    if not created then return nil, tostring(subject) end
    if not isCurrent(jobId, generation) then
        if subject ~= nil then pcall(adapter.cleanup, subject) end
        return nil, 'Запуск сценарію скасовано'
    end
    if subject == nil or not DoesEntityExist(subject.entity) then
        return nil, tostring(createError or 'Адаптер не створив entity')
    end

    state.adapter = adapter
    state.subject = subject
    local prepared, prepareResult = pcall(scenario.prepare, subject.entity, subject)
    if not prepared then return nil, tostring(prepareResult) end
    if not isCurrent(jobId, generation) then
        pcall(adapter.cleanup, subject)
        state.subject = nil
        state.adapter = nil
        return nil, 'Підготовку сценарію скасовано'
    end
    if type(prepareResult) == 'table' then subject.anchor = prepareResult end
    if type(scenario.enforce) == 'function' then
        local enforced, enforceError = pcall(scenario.enforce, subject.entity, subject)
        if not enforced then return nil, tostring(enforceError) end
    end
    return subject
end

local function enforceScenario(jobId, generation)
    CreateThread(function()
        while isCurrent(jobId, generation) do
            local scenario = state.scenario
            local subject = state.subject
            if scenario == nil or subject == nil or not DoesEntityExist(subject.entity) then
                abort(jobId, generation, 'Суб’єкт сценарію втрачено')
                return
            end
            if type(scenario.enforce) == 'function' then
                local enforced, enforceError = pcall(scenario.enforce, subject.entity, subject)
                if not enforced then
                    abort(jobId, generation, 'Помилка фіксації об’єкта: ' .. tostring(enforceError))
                    return
                end
            end
            Wait(0)
        end
    end)
end

function VoliaPreviewRunner.isRunning()
    return state.startPending or state.jobId ~= nil
end

function VoliaPreviewRunner.reserve()
    if VoliaPreviewRunner.isRunning() then return false end
    local generation = state.generation
    state.startPending = true
    CreateThread(function()
        Wait(10000)
        if state.generation == generation and state.startPending and state.jobId == nil then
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

RegisterNetEvent('volia:preview-generator:discover', function(jobId, scenarioId)
    local scenario = VoliaPreviewScenarios[scenarioId]
    if scenario == nil then
        TriggerServerEvent('volia:preview-generator:error', jobId, 'Невідомий сценарій')
        return
    end

    local continuingJob = state.jobId == jobId
    state.generation = state.generation + 1
    local generation = state.generation
    VoliaPreviewCapture.reset()
    VoliaPreviewCamera.stop()
    cleanupSubject()
    VoliaPreviewWorld.transition()
    state.jobId = jobId
    state.startPending = false
    state.scenario = scenario
    VoliaPreviewInterface.close()
    VoliaPreviewInterface.progress(0, 0)
    if not continuingJob then VoliaPreviewWorld.enter() end

    local subject, subjectError = createSubject(jobId, generation)
    if subject == nil then
        abort(jobId, generation, 'Не вдалося підготувати суб’єкт сценарію: ' .. tostring(subjectError))
        return
    end
    local targeted, target, heading, settings = pcall(scenario.camera, subject)
    if not targeted then
        abort(jobId, generation, 'Не вдалося визначити камеру: ' .. tostring(target))
        return
    end
    local started, cameraError = VoliaPreviewCamera.start(target, heading, settings)
    if not started then
        abort(jobId, generation, 'Не вдалося запустити камеру: ' .. tostring(cameraError))
        return
    end
    if not isCurrent(jobId, generation) then return end
    enforceScenario(jobId, generation)

    local captured, captureSettings = pcall(scenario.capture, subject.entity, nil, subject)
    if not captured or not VoliaPreviewCapture.validateSettings(captureSettings)
        or not VoliaPreviewCapture.warmup(captureSettings) then
        abort(jobId, generation, 'Не вдалося підготувати захоплення кадру')
        return
    end
    if not isCurrent(jobId, generation) then return end

    local catalogued, catalog = pcall(scenario.catalog, subject.entity, subject)
    if not catalogued or type(catalog) ~= 'table' or #catalog == 0 then
        abort(jobId, generation, 'Сценарій повернув некоректний каталог: ' .. tostring(catalog))
        return
    end
    TriggerServerEvent('volia:preview-generator:catalog', jobId, scenarioId, catalog)
end)

RegisterNetEvent('volia:preview-generator:capture', function(jobId, item, total, current)
    local generation = state.generation
    local scenario = state.scenario
    local subject = state.subject
    if not isCurrent(jobId, generation) or scenario == nil or subject == nil or not DoesEntityExist(subject.entity) then
        reportFailure(jobId, generation, 'Стан сценарію втрачено')
        return
    end
    local applied, applyError = pcall(scenario.apply, subject.entity, item, subject)
    if not applied then
        abort(jobId, generation, 'Не вдалося застосувати варіант: ' .. tostring(applyError))
        return
    end
    if type(scenario.enforce) == 'function' then
        local enforced, enforceError = pcall(scenario.enforce, subject.entity, subject)
        if not enforced then
            abort(jobId, generation, 'Не вдалося зафіксувати об’єкт: ' .. tostring(enforceError))
            return
        end
    end
    local captured, captureSettings = pcall(scenario.capture, subject.entity, item, subject)
    if not captured or not VoliaPreviewCapture.validateSettings(captureSettings) then
        abort(jobId, generation, 'Сценарій повернув некоректні параметри кадру')
        return
    end
    Wait(current == 1 and (captureSettings.initialSettleTime or 1000) or (captureSettings.settleTime or 100))
    if not isCurrent(jobId, generation) or not DoesEntityExist(subject.entity) then return end
    if type(scenario.beforeCapture) == 'function' then
        local prepared, prepareError = pcall(scenario.beforeCapture, subject.entity, item, subject)
        if not prepared then
            abort(jobId, generation, 'Не вдалося підготувати кадр: ' .. tostring(prepareError))
            return
        end
    end
    if not isCurrent(jobId, generation) then return end
    VoliaPreviewInterface.progress(current, total)
    TriggerServerEvent('volia:preview-generator:ready', jobId, item)
end)

RegisterNetEvent('volia:preview-generator:take-capture', function(jobId, item)
    local generation = state.generation
    local scenario = state.scenario
    local subject = state.subject
    if not isCurrent(jobId, generation) or scenario == nil or subject == nil or not DoesEntityExist(subject.entity) then
        reportFailure(jobId, generation, 'Стан сценарію втрачено перед захопленням кадру')
        return
    end
    local captured, captureSettings = pcall(scenario.capture, subject.entity, item, subject)
    if not captured or not VoliaPreviewCapture.validateSettings(captureSettings)
        or not VoliaPreviewCapture.request(jobId, item, captureSettings) then
        abort(jobId, generation, 'Не вдалося запустити захоплення кадру')
    end
end)

RegisterNetEvent('volia:preview-generator:busy', function(message)
    state.startPending = false
    VoliaPreviewInterface.status(message or 'Генератор уже зайнятий')
end)

RegisterNetEvent('volia:preview-generator:finish', function(jobId, message)
    if state.jobId ~= jobId then return end
    VoliaPreviewRunner.stop(false)
    local result = message or 'Генерацію завершено'
    VoliaPreviewInterface.complete(result, VoliaPreviewRunner.scenarioList())
    print(('[Volia previews] %s'):format(result))
end)
