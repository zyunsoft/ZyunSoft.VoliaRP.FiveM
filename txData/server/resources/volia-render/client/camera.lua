VoliaPreviewCamera = {}

local handle = nil

local function isFiniteNumber(value, minimum, maximum)
    return type(value) == 'number' and value == value and value >= minimum and value <= maximum
end

function VoliaPreviewCamera.start(target, heading, settings)
    VoliaPreviewCamera.stop()
    if type(target) ~= 'vector3' or not isFiniteNumber(heading, -3600, 3600) or type(settings) ~= 'table'
        or not isFiniteNumber(settings.distance, 0.05, 100.0)
        or not isFiniteNumber(settings.height, -100.0, 100.0)
        or not isFiniteNumber(settings.fov, 1.0, 130.0)
        or (settings.angle ~= nil and not isFiniteNumber(settings.angle, -3600, 3600))
        or (settings.pitch ~= nil and not isFiniteNumber(settings.pitch, -89.0, 89.0))
        or (settings.targetHeight ~= nil and not isFiniteNumber(settings.targetHeight, -100.0, 100.0)) then
        return false, 'Некоректні параметри камери'
    end

    handle = CreateCam('DEFAULT_SCRIPTED_CAMERA', true)
	if handle == nil or not DoesCamExist(handle) then return false, 'Не вдалося створити камеру' end
	local angle = math.rad((heading or 0.0) + 180.0 + (settings.angle or 0.0))
    local pitch = math.rad(settings.pitch or 0.0)
    local distance = settings.distance

    local horizontalDistance = math.cos(pitch) * distance

    local offsetX = math.sin(angle) * horizontalDistance
    local offsetY = math.cos(angle) * horizontalDistance
    local offsetZ = math.sin(pitch) * distance

    SetCamCoord(
        handle,
        target.x + offsetX,
        target.y + offsetY,
        target.z + settings.height + offsetZ
    )
    PointCamAtCoord(handle, target.x, target.y, target.z + (settings.targetHeight or 0.0))
    SetCamFov(handle, settings.fov)
    SetCamActive(handle, true)
    RenderScriptCams(true, false, 0, true, true)
    Wait(settings.settleMs or 250)
    return true
end

function VoliaPreviewCamera.stop()
    if handle == nil then return end
    if DoesCamExist(handle) then
        RenderScriptCams(false, false, 0, true, true)
        DestroyCam(handle, false)
    end
    handle = nil
end
