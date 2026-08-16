VoliaPreviewCapture = {}

local pending = nil
local uploadBytesPerSecond = 8 * 1024 * 1024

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
    if requested then return end
    if pending == current then pending = nil end
    TriggerServerEvent('volia:preview-generator:error', current.jobId,
        'Screencapture недоступний: ' .. tostring(requestError))
end

function VoliaPreviewCapture.warmup(settings)
    local source = settings.source or settings
    local completed = false
    local requested = requestScreenshot({
        encoding = source.encoding or 'png',
        quality = source.quality or 1.0,
        maxWidth = source.maxWidth or 1920,
        maxHeight = source.maxHeight or 1080
    }, function()
        completed = true
    end)
    if not requested then return false end

    local deadline = GetGameTimer() + 10000
    while not completed and GetGameTimer() < deadline do Wait(0) end
    return completed
end

function VoliaPreviewCapture.request(jobId, item, settings)
    if pending ~= nil then return false end
    pending = { jobId = jobId, item = item, settings = settings, blackAttempts = 1 }
    captureSource(pending)
    return true
end

function VoliaPreviewCapture.reset()
    pending = nil
end

RegisterNUICallback('processedCapture', function(data, callback)
    local current = pending
    callback({ ok = current ~= nil })
    if current == nil or type(data.data) ~= 'string' or data.data == '' then return end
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
    local message = data.message or 'Не вдалося обрізати кадр'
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
