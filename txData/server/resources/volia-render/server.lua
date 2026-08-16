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

local base64Alphabet = 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/'
local base64Values = {}
for index = 1, #base64Alphabet do
    base64Values[base64Alphabet:sub(index, index)] = index - 1
end

local function decodeBase64(data)
    local payload = data:match('^data:[^;]+;base64,(.+)$') or data
    payload = payload:gsub('[^' .. base64Alphabet .. '=]', '')
    local decoded = {}

    for chunk in payload:gmatch('....') do
        local first = base64Values[chunk:sub(1, 1)] or 0
        local second = base64Values[chunk:sub(2, 2)] or 0
        local third = base64Values[chunk:sub(3, 3)] or 0
        local fourth = base64Values[chunk:sub(4, 4)] or 0
        local bytes = first * 262144 + second * 4096 + third * 64 + fourth
        decoded[#decoded + 1] = string.char(
            math.floor(bytes / 65536) % 256,
            math.floor(bytes / 256) % 256,
            bytes % 256)
    end

    local padding = payload:match('(=+)$')
    if padding ~= nil then
        local removeCount = #padding
        local tail = decoded[#decoded]
        decoded[#decoded] = tail:sub(1, #tail - removeCount)
    end

    return table.concat(decoded)
end

local function isValidItem(item)
    if type(item) ~= 'table' then return false end
    local id = item.id ~= nil and item.id or item.value
    if type(id) == 'number' then return id >= 0 and id % 1 == 0 and id <= 100000 end
    return type(id) == 'string' and #id > 0 and #id <= 80 and id:match('^[%w_-]+$') ~= nil
end

local function relativeImagePath(item, scenario)
    local id = item.id ~= nil and item.id or item.value
    return ('%s/%s.webp'):format(scenario.capture.output, tostring(id))
end

local function scenarioAllowsItem(scenario, item)
    return scenario ~= nil and (type(scenario.validate) ~= 'function' or scenario.validate(item))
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
    return SaveResourceFile(resourceName, scenarioManifestPath(scenario), json.encode(manifest), -1)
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
    local seen = {}
    for _, item in ipairs(catalog) do
        if not isValidItem(item) or not scenarioAllowsItem(scenario, item) then
            finish(playerSource, job, 'Помилка: сценарій повернув некоректний каталог')
            return
        end
        local itemId = tostring(item.id ~= nil and item.id or item.value)
        if seen[itemId] then
            finish(playerSource, job, ('Помилка: дублікат id у каталозі: %s'):format(itemId))
            return
        end
        seen[itemId] = true
    end

    job.catalog = catalog
    local cleared, clearError = pcall(clearScenarioImages, scenario)
    if not cleared then
        finish(playerSource, job, 'Помилка очистки сценарію: ' .. tostring(clearError))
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
    TriggerClientEvent('volia:preview-generator:take-capture', playerSource, job.id, expected, scenario.capture)
end)

RegisterNetEvent('volia:preview-generator:image', function(jobId, item, data)
    local playerSource = eventPlayerSource()
    if playerSource == nil then return end
    local job = jobs[playerSource]
    if job == nil or job.id ~= jobId or job.phase ~= 'capturing' or type(job.catalog) ~= 'table' then return end
    if not isValidItem(item) or type(data) ~= 'string' or #data > 8388608
        or data:match('^data:image/webp;base64,') == nil then
        finish(playerSource, job, 'Помилка: отримано некоректний WebP-кадр')
        return
    end
    local expected = job.catalog[job.index]
    local scenario = VoliaPreviewScenarios[job.scenarioId]
    if expected == nil
        or not scenarioAllowsItem(scenario, item)
        or not sameItem(expected, item) then return end

    local image = decodeBase64(data)
    if #image < 1024 then
        finish(playerSource, job, ('Не вдалося декодувати кадр %s')
            :format(tostring(item.id ~= nil and item.id or item.value)))
        return
    end
    local path = relativeImagePath(item, scenario)
    if not SaveResourceFile(resourceName, path, image, #image) then
        finish(playerSource, job, ('Помилка: не вдалося записати %s'):format(path))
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

AddEventHandler('playerDropped', function()
    local playerSource = eventPlayerSource()
    if playerSource == nil then return end
    jobs[playerSource] = nil
    if activePlayerSource == playerSource then activePlayerSource = nil end
end)
