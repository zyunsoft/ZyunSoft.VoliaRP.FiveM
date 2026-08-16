VoliaPreviewCamera = {}

local handle = nil

function VoliaPreviewCamera.start(target, position, settings)
    VoliaPreviewCamera.stop()

    handle = CreateCam('DEFAULT_SCRIPTED_CAMERA', true)
	local angle = math.rad(settings.angle or 0.0)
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
end

function VoliaPreviewCamera.stop()
    if handle == nil or not DoesCamExist(handle) then return end
    RenderScriptCams(false, false, 0, true, true)
    DestroyCam(handle, false)
    handle = nil
end
