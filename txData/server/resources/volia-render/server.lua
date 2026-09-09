local resourceName = GetCurrentResourceName()

---@class VoliaPreviewJob
---@field id integer
---@field scenarioIds string[]
---@field scenarioIndex integer
---@field scenarioId string
---@field catalog table[]?
---@field index integer
---@field phase string
---@field deadline integer

---@type table<integer, VoliaPreviewJob>
local jobs = {}
local nextJobId = 0
---@type integer?
local activePlayerSource = nil
local jobTimeoutSeconds = 120
local maximumMetadataBytes = 16384
local maximumImagePayloadBytes = 2 * 1024 * 1024

---@return integer?
local function eventPlayerSource()
    local playerSource = tonumber(source)
    if playerSource == nil then return nil end
    return math.floor(playerSource)
end

---@param job VoliaPreviewJob
---@param phase string
local function touch(job, phase)
    job.phase = phase
    job.deadline = os.time() + jobTimeoutSeconds
end

local function isValidItem(item)
    if type(item) ~= 'table' then return false end
    local id = item.id ~= nil and item.id or item.value
    if type(id) == 'number' then return id >= 0 and id % 1 == 0 and id <= 100000 end
    return type(id) == 'string' and #id > 0 and #id <= 80 and id:match('^[%w_-]+$') ~= nil
end

local function relativeImagePath(item, scenario)
    local id = item.id ~= nil and item.id or item.value
    return ('scenarios/%s/images/%s.webp'):format(scenario.id, tostring(id))
end

local function scenarioAllowsItem(scenario, item)
    if scenario == nil then return false end
    if type(scenario.validate) ~= 'function' then return true end
    local validated, allowed = pcall(scenario.validate, item)
    return validated and allowed == true
end

local function logCatalog(scenario, catalog)
    if scenario == nil or scenario.logCatalog ~= true then return end

    print(('[Volia catalog] %s: %d елементів'):format(scenario.id, #catalog))
    for index, item in ipairs(catalog) do
        print(('[Volia catalog] %s[%d] %s'):format(scenario.id, index, json.encode(item)))
    end
end

local function validMetadata(metadata)
    if metadata == nil then return true end
    local encoded, value = pcall(json.encode, metadata)
    return encoded and type(value) == 'string' and #value <= maximumMetadataBytes
end

local function canonicalItem(item)
    local metadata = item.metadata
    return {
        id = item.id,
        value = item.value,
        category = item.category or (type(metadata) == 'table' and metadata.category or nil),
        gender = item.gender or (type(metadata) == 'table' and metadata.gender or nil),
        metadata = metadata
    }
end

local function sameItem(left, right)
    if not isValidItem(left) or not isValidItem(right) then return false end
    local leftId = left.id ~= nil and left.id or left.value
    local rightId = right.id ~= nil and right.id or right.value
    return tostring(leftId) == tostring(rightId)
end

local function scenarioManifestPath(scenario)
    return ('scenarios/%s/manifest.json'):format(scenario.id)
end

local function clearScenarioImages(scenario)
    return exports[resourceName]:clearScenarioOutput(scenario.id)
end

local function writeManifest(job)
    local scenario = VoliaPreviewScenarios[job.scenarioId]
    local manifest = {
        version = 1,
        generatedAt = os.date('!%Y-%m-%dT%H:%M:%SZ'),
        items = {}
    }
    for _, item in ipairs(job.catalog) do
        manifest.items[#manifest.items + 1] = {
            category = item.category,
            gender = item.gender,
            id = item.id ~= nil and item.id or item.value,
            metadata = item.metadata,
            image = relativeImagePath(item, scenario)
        }
    end
    local encoded, payload = pcall(json.encode, manifest)
    if not encoded then return false end
    return SaveResourceFile(resourceName, scenarioManifestPath(scenario), payload, -1)
end

---@param playerSource integer
---@param job VoliaPreviewJob
---@param message string
local function finish(playerSource, job, message)
    jobs[playerSource] = nil
    if activePlayerSource == playerSource then activePlayerSource = nil end
    TriggerClientEvent('volia:preview-generator:finish', playerSource, job.id, message)
    print(('[Volia previews] %s'):format(message))
end

---@param playerSource integer
---@param job VoliaPreviewJob
local function captureNext(playerSource, job)
    job.index = job.index + 1
    local item = job.catalog[job.index]
    if item == nil then
        if not writeManifest(job) then
            finish(playerSource, job, 'Помилка: не вдалося записати manifest сценарію')
            return
        end
        job.scenarioIndex = job.scenarioIndex + 1
        local nextScenarioId = job.scenarioIds[job.scenarioIndex]
        if nextScenarioId == nil then
            finish(playerSource, job, ('Готово: виконано сценаріїв %d'):format(#job.scenarioIds))
            return
        end
        job.scenarioId = nextScenarioId
        job.catalog = nil
        job.index = 0
        touch(job, 'discovering')
        TriggerClientEvent('volia:preview-generator:discover', playerSource, job.id, nextScenarioId)
        return
    end
    touch(job, 'applying')
    TriggerClientEvent('volia:preview-generator:capture', playerSource, job.id, item, #job.catalog, job.index)
end

local function validatedScenarioIds(value)
    if type(value) ~= 'table' or #value == 0 or #value > 100 then return nil end
    local result, seen = {}, {}
    for _, scenarioId in ipairs(value) do
        if type(scenarioId) ~= 'string' or VoliaPreviewScenarios[scenarioId] == nil then return nil end
        if not seen[scenarioId] then
            seen[scenarioId] = true
            result[#result + 1] = scenarioId
        end
    end
    return #result > 0 and result or nil
end

---@param playerSource integer
---@param requestedScenarioIds table
local function startJob(playerSource, requestedScenarioIds)
    if playerSource <= 0 then
        print('[Volia previews] Запустіть команду від імені підключеного клієнта')
        return
    end
    if activePlayerSource ~= nil then
        TriggerClientEvent('volia:preview-generator:busy', playerSource, 'Сценарій уже виконується')
        return
    end

    local scenarioIds = validatedScenarioIds(requestedScenarioIds)
    if scenarioIds == nil then
        TriggerClientEvent('volia:preview-generator:busy', playerSource, 'Не обрано жодного коректного сценарію')
        return
    end

    nextJobId = nextJobId + 1
    local job = {
        id = nextJobId,
        scenarioIds = scenarioIds,
        scenarioIndex = 1,
        scenarioId = scenarioIds[1],
        catalog = nil,
        index = 0
    }
    touch(job, 'discovering')
    jobs[playerSource] = job
    activePlayerSource = playerSource
    TriggerClientEvent('volia:preview-generator:discover', playerSource, job.id, job.scenarioId)
    print(('[Volia previews] Запущено job %d (%d сценаріїв) для гравця %d'):format(job.id, #scenarioIds, playerSource))
    CreateThread(function()
        while jobs[playerSource] == job do
            Wait(5000)
            if jobs[playerSource] == job and os.time() > job.deadline then
                finish(playerSource, job, 'Помилка: перевищено час очікування сценарію')
                return
            end
        end
    end)
end

RegisterCommand('volia_generate_previews', function(source)
    local playerSource = tonumber(source)
    if playerSource == nil or playerSource <= 0 then
        print('[Volia previews] Запустіть команду від імені підключеного клієнта')
        return
    end
    startJob(math.floor(playerSource), { 'hair_male' })
end, true)

RegisterCommand('volia_log_appearance_catalog', function(source)
    local playerSource = tonumber(source)
    if playerSource == nil or playerSource <= 0 then
        print('[Volia previews] Запустіть команду від імені підключеного клієнта')
        return
    end

    startJob(math.floor(playerSource), {
        'hair_male',
        'hair_female',
        'beard_male',
        'eyebrows_male',
        'eyebrows_female'
    })
end, true)

RegisterNetEvent('volia:preview-generator:start', function(scenarioIds)
    local playerSource = eventPlayerSource()
    if playerSource == nil or not IsPlayerAceAllowed(tostring(playerSource), 'command.volia_generate_previews') then
        if playerSource ~= nil then
            TriggerClientEvent('volia:preview-generator:busy', playerSource, 'Немає дозволу на запуск генератора')
        end
        return
    end
    startJob(playerSource, scenarioIds)
end)

RegisterNetEvent('volia:preview-generator:catalog', function(jobId, scenarioId, catalog)
    local playerSource = eventPlayerSource()
    if playerSource == nil then return end
    local job = jobs[playerSource]
    if job == nil or job.id ~= jobId or job.phase ~= 'discovering' or job.scenarioId ~= scenarioId
        or type(catalog) ~= 'table' or #catalog == 0 or #catalog > 1000 then return end
    local scenario = VoliaPreviewScenarios[job.scenarioId]
    local seen, normalizedCatalog = {}, {}
    for _, item in ipairs(catalog) do
        if not isValidItem(item) or not validMetadata(item.metadata) or not scenarioAllowsItem(scenario, item) then
            finish(playerSource, job, 'Помилка: сценарій повернув некоректний каталог')
            return
        end
        local itemId = tostring(item.id ~= nil and item.id or item.value)
        if seen[itemId] then
            finish(playerSource, job, ('Помилка: дублікат id у каталозі: %s'):format(itemId))
            return
        end
        seen[itemId] = true
        normalizedCatalog[#normalizedCatalog + 1] = canonicalItem(item)
    end

    job.catalog = normalizedCatalog
    logCatalog(scenario, normalizedCatalog)
    local invoked, cleared, clearError = pcall(clearScenarioImages, scenario)
    if not invoked or type(cleared) ~= 'number' then
        finish(playerSource, job, 'Помилка очистки сценарію: ' .. tostring(clearError or cleared))
        return
    end
    job.index = 1
    touch(job, 'applying')
    TriggerClientEvent('volia:preview-generator:capture', playerSource, job.id, job.catalog[1], #job.catalog, job.index)
end)

RegisterNetEvent('volia:preview-generator:ready', function(jobId, item)
    local playerSource = eventPlayerSource()
    if playerSource == nil then return end
    local job = jobs[playerSource]
    if job == nil or job.id ~= jobId or job.phase ~= 'applying'
        or type(job.catalog) ~= 'table' or not isValidItem(item) then return end
    local expected = job.catalog[job.index]
    local scenario = VoliaPreviewScenarios[job.scenarioId]
    if expected == nil
        or not scenarioAllowsItem(scenario, item)
        or not sameItem(expected, item) then return end
    touch(job, 'capturing')
    TriggerClientEvent('volia:preview-generator:take-capture', playerSource, job.id, expected)
end)

RegisterNetEvent('volia:preview-generator:image', function(jobId, item, data)
    local playerSource = eventPlayerSource()
    if playerSource == nil then return end
    local job = jobs[playerSource]
    if job == nil or job.id ~= jobId or job.phase ~= 'capturing' or type(job.catalog) ~= 'table' then return end
    if not isValidItem(item) or type(data) ~= 'string' or #data > maximumImagePayloadBytes
        or data:match('^data:image/webp;base64,') == nil then
        finish(playerSource, job, 'Помилка: отримано некоректний WebP-кадр')
        return
    end
    local expected = job.catalog[job.index]
    local scenario = VoliaPreviewScenarios[job.scenarioId]
    if expected == nil
        or not scenarioAllowsItem(scenario, item)
        or not sameItem(expected, item) then return end

    local itemId = item.id ~= nil and item.id or item.value
    local written, writeError = pcall(function()
        return exports[resourceName]:writeScenarioImage(scenario.id, tostring(itemId), data)
    end)
    if not written or writeError ~= true then
        finish(playerSource, job, ('Помилка: не вдалося записати кадр %s: %s')
            :format(tostring(itemId), tostring(writeError)))
        return
    end
    captureNext(playerSource, job)
end)

RegisterNetEvent('volia:preview-generator:error', function(jobId, message)
    local playerSource = eventPlayerSource()
    if playerSource == nil then return end
    local job = jobs[playerSource]
    if job ~= nil and job.id == jobId then
        finish(playerSource, job, 'Помилка: ' .. tostring(message):sub(1, 300))
    end
end)

RegisterNetEvent('volia:preview-generator:cancel', function(jobId)
    local playerSource = eventPlayerSource()
    if playerSource == nil then return end
    local job = jobs[playerSource]
    if job ~= nil and job.id == jobId then
        finish(playerSource, job, 'Генератор скасовано')
    end
end)

AddEventHandler('onResourceStop', function(resourceName)
    if resourceName ~= GetCurrentResourceName() then return end
    jobs = {}
    activePlayerSource = nil
end)

AddEventHandler('playerDropped', function()
    local playerSource = eventPlayerSource()
    if playerSource == nil then return end
    jobs[playerSource] = nil
    if activePlayerSource == playerSource then activePlayerSource = nil end
end)
