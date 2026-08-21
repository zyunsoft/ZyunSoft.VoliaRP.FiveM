VoliaPreviewWorld = {}

local session = { active = false, hudWasHidden = false, radarWasHidden = false }

function VoliaPreviewWorld.setEnvironment(environment)
    if type(environment) ~= 'table' then return end
    if type(environment.weather) == 'string' then
        SetWeatherTypeNowPersist(environment.weather)
        SetWeatherTypePersist(environment.weather)
        SetOverrideWeather(environment.weather)
    end
    if type(environment.hour) == 'number' then
        NetworkOverrideClockTime(environment.hour, environment.minute or 0, environment.second or 0)
    end
end

function VoliaPreviewWorld.useSunnyNoon()
    VoliaPreviewWorld.setEnvironment({ weather = 'EXTRASUNNY', hour = 12 })
end

function VoliaPreviewWorld.useStillClearNoon()
    VoliaPreviewWorld.setEnvironment({ weather = 'CLEAR', hour = 12 })
    SetWindSpeed(0.0)
    SetWindDirection(0.0)
    ClearCloudHat()
    SetCloudHatOpacity(0.0)
end

function VoliaPreviewWorld.resetEnvironment()
    ClearOverrideWeather()
    ClearWeatherTypePersist()
    ClearCloudHat()
    NetworkClearClockTimeOverride()
end

function VoliaPreviewWorld.loadAt(location, streaming, ped)
    streaming = streaming or {}
    SetFocusPosAndVel(location.x, location.y, location.z, 0.0, 0.0, 0.0)
    RequestCollisionAtCoord(location.x, location.y, location.z)
    RequestAdditionalCollisionAtCoord(location.x, location.y, location.z)

    if ped == nil then
        Wait(streaming.warmupMs or 1000)
        return true
    end

    local deadline = GetGameTimer() + (streaming.timeoutMs or 15000)
    local loaded = false
    while GetGameTimer() < deadline do
        RequestCollisionAtCoord(location.x, location.y, location.z)
        RequestAdditionalCollisionAtCoord(location.x, location.y, location.z)
        if DoesEntityExist(ped) and HasCollisionLoadedAroundEntity(ped) then
            loaded = true
            break
        end
        Wait(0)
    end
    Wait(streaming.settleMs or 250)
    return loaded
end

function VoliaPreviewWorld.enter()
    if session.active then return end
    session.active = true
    session.hudWasHidden = IsHudHidden()
    session.radarWasHidden = IsRadarHidden()
    DisplayHud(false)
    DisplayRadar(false)
end

function VoliaPreviewWorld.leave()
    SetTimeScale(1.0)
    ClearFocus()
    if session.active then
        DisplayHud(not session.hudWasHidden)
        DisplayRadar(not session.radarWasHidden)
    end
    session.active = false
end

function VoliaPreviewWorld.transition()
    SetTimeScale(1.0)
    ClearFocus()
end
