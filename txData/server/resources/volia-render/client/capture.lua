VoliaPreviewCapture = {}

local pending = nil
local uploadBytesPerSecond = 8 * 1024 * 1024

local function captureSource(current)
    local source = current.settings.source or current.settings
    exports['screencapture']:requestScreenshot({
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
end

function VoliaPreviewCapture.request(jobId, item, settings)
    if pending ~= nil then return false end
    pending = { jobId = jobId, item = item, settings = settings, attempts = 1 }
    captureSource(pending)
    return true
end

function VoliaPreviewCapture.reset()
    pending = nil
end

RegisterNUICallback('processedCapture', function(data, callback)
    local current = pending
    pending = nil
    callback({ ok = current ~= nil })
    if current == nil or type(data.data) ~= 'string' or data.data == '' then return end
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
    if message:find('чорний кадр', 1, true) ~= nil and current.attempts < 3 then
        current.attempts = current.attempts + 1
        CreateThread(function()
            Wait(300)
            if pending == current then captureSource(current) end
        end)
        return
    end
    pending = nil
    TriggerServerEvent('volia:preview-generator:error', current.jobId, message)
end)
