VoliaPreviewCapture = {}

local pending = nil
local uploadBytesPerSecond = 8 * 1024 * 1024

local function isFiniteNumber(value, minimum, maximum)
    return type(value) == 'number' and value == value and value >= minimum and value <= maximum
end

function VoliaPreviewCapture.validateSettings(settings)
    if type(settings) ~= 'table' then return false end
    local source = settings.source or settings
    local crop = settings.crop or {}
    if type(source) ~= 'table' or (source.encoding ~= nil and source.encoding ~= 'png' and source.encoding ~= 'jpg' and source.encoding ~= 'webp') then
        return false
    end
    if source.maxWidth ~= nil and not isFiniteNumber(source.maxWidth, 64, 3840) then return false end
    if source.maxHeight ~= nil and not isFiniteNumber(source.maxHeight, 64, 2160) then return false end
    if source.quality ~= nil and not isFiniteNumber(source.quality, 0.1, 1.0) then return false end
    if crop.width ~= nil and not isFiniteNumber(crop.width, 64, 2048) then return false end
    if crop.height ~= nil and not isFiniteNumber(crop.height, 64, 2048) then return false end
    if crop.zoom ~= nil and not isFiniteNumber(crop.zoom, 1.0, 8.0) then return false end
    if crop.quality ~= nil and not isFiniteNumber(crop.quality, 0.1, 1.0) then return false end
    return true
end

local function requestScreenshot(options, callback)
    return pcall(function()
        exports['screencapture']:requestScreenshot(options, callback)
    end)
end

local function captureSource(current)
    local source = current.settings.source or current.settings
    local requested, requestError = requestScreenshot({
        encoding = source.encoding or 'png',
        quality = source.quality or 1.0,
        maxWidth = source.maxWidth or 1920,
        maxHeight = source.maxHeight or 1080
    }, function(data)
        if pending ~= current then return end
        if type(data) ~= 'string' or data == '' then
            pending = nil
            TriggerServerEvent('volia:preview-generator:error', current.jobId, 'Не вдалося отримати кадр')
            return
        end
        SendNUIMessage({ action = 'processCapture', data = data, crop = current.settings.crop })
    end)
    if requested and requestError ~= false then return end
    if pending == current then pending = nil end
    TriggerServerEvent('volia:preview-generator:error', current.jobId,
        'Screencapture недоступний: ' .. tostring(requestError))
end

function VoliaPreviewCapture.warmup(settings)
    if not VoliaPreviewCapture.validateSettings(settings) then return false end
    local source = settings.source or settings
    local completed = false
    local requested, requestError = requestScreenshot({
        encoding = source.encoding or 'png',
        quality = source.quality or 1.0,
        maxWidth = source.maxWidth or 1920,
        maxHeight = source.maxHeight or 1080
    }, function()
        completed = true
    end)
    if not requested or requestError == false then return false end

    local deadline = GetGameTimer() + 10000
    while not completed and GetGameTimer() < deadline do Wait(0) end
    return completed
end

function VoliaPreviewCapture.request(jobId, item, settings)
    if pending ~= nil or not VoliaPreviewCapture.validateSettings(settings) then return false end
    pending = { jobId = jobId, item = item, settings = settings, blackAttempts = 1 }
    captureSource(pending)
    return true
end

function VoliaPreviewCapture.reset()
    pending = nil
end

RegisterNUICallback('processedCapture', function(data, callback)
    local current = pending
    local valid = current ~= nil and type(data) == 'table' and type(data.data) == 'string'
        and #data.data >= 1024 and #data.data <= 2 * 1024 * 1024
    callback({ ok = valid })
    if not valid then return end
    pending = nil
    TriggerLatentServerEvent(
        'volia:preview-generator:image',
        uploadBytesPerSecond,
        current.jobId,
        current.item,
        data.data)
end)

RegisterNUICallback('captureError', function(data, callback)
    local current = pending
    callback({ ok = true })
    if current == nil then return end
    local message = type(data) == 'table' and type(data.message) == 'string'
        and data.message:sub(1, 300) or 'Не вдалося обрізати кадр'
    if message:find('чорний кадр', 1, true) ~= nil and current.blackAttempts < 3 then
        current.blackAttempts = current.blackAttempts + 1
        CreateThread(function()
            Wait(300)
            if pending == current then captureSource(current) end
        end)
        return
    end
    pending = nil
    TriggerServerEvent('volia:preview-generator:error', current.jobId, message)
end)
