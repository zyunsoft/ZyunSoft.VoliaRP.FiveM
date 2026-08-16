VoliaPreviewCamera = {}

local handle = nil

function VoliaPreviewCamera.start(target, heading, settings)
    VoliaPreviewCamera.stop()
    if type(target) ~= 'vector3' or type(heading) ~= 'number' or type(settings) ~= 'table'
        or type(settings.distance) ~= 'number' or type(settings.height) ~= 'number' or type(settings.fov) ~= 'number' then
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
