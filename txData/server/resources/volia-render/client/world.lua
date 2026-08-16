VoliaPreviewWorld = {}

function VoliaPreviewWorld.load(stage, ped)
    local location = stage.position
    local streaming = stage.streaming or {}
    SetFocusPosAndVel(location.x, location.y, location.z, 0.0, 0.0, 0.0)
    RequestCollisionAtCoord(location.x, location.y, location.z)

    if ped == nil then
        Wait(streaming.warmupMs or 1000)
        return
    end

    local deadline = GetGameTimer() + (streaming.timeoutMs or 15000)
    while GetGameTimer() < deadline do
        RequestCollisionAtCoord(location.x, location.y, location.z)
        if DoesEntityExist(ped) and HasCollisionLoadedAroundEntity(ped) then break end
        Wait(0)
    end
    Wait(streaming.settleMs or 250)
end

function VoliaPreviewWorld.enter(stage)
    DisplayHud(false)
    DisplayRadar(false)
end

function VoliaPreviewWorld.enforce(stage)
    if stage.timeScale ~= nil then SetTimeScale(stage.timeScale) end
end

function VoliaPreviewWorld.leave()
    SetTimeScale(1.0)
    ClearFocus()
    DisplayHud(true)
    DisplayRadar(true)
end

function VoliaPreviewWorld.transition()
    SetTimeScale(1.0)
    ClearFocus()
end
