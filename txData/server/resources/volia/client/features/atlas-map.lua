local config = {
    enabled = true,
    radar = {
        interior = `h4_fake_islandx`,
        x = 4700.0,
        y = -5145.0,
        z = 0.0,
        rotation = 0,
    },
    zoom = {
        map = {
            { 2.75, 0.9, 0.08, 0.0, 0.0 },
            { 2.8, 0.9, 0.08, 0.0, 0.0 },
            { 8.0, 0.9, 0.08, 0.0, 0.0 },
            { 20.0, 0.9, 0.08, 0.0, 0.0 },
            { 35.0, 0.9, 0.08, 0.0, 0.0 },
            { 55.0, 0.0, 0.1, 2.0, 1.0 },
            { 450.0, 0.0, 0.1, 1.0, 1.0 },
            { 4.5, 0.0, 0.0, 0.0, 0.0 },
            { 11.0, 0.0, 0.0, 2.0, 3.0 },
        },
        initialRadar = 1200,
        radar = 1100,
        refreshInterval = 10000,
    },
    boundaryBlips = {
        vec3(4800.85, -6159.22, 0.0),
        vec3(6420.60, -5169.87, 37.43),
    },
}

local currentResourceName = GetCurrentResourceName()
local isRunning = true
local boundaryBlips = {}

local function configureMapZoom()
    for level, zoomData in ipairs(config.zoom.map) do
        SetMapZoomDataLevel(level - 1, table.unpack(zoomData))
    end
end

local function createBoundaryBlips()
    for _, coords in ipairs(config.boundaryBlips) do
        local blip = AddBlipForCoord(coords.x, coords.y, coords.z)

        SetBlipSprite(blip, 1)
        SetBlipAlpha(blip, 0)
        SetBlipScale(blip, 0.1)
        SetBlipAsShortRange(blip, true)

        boundaryBlips[#boundaryBlips + 1] = blip
    end
end

local function removeBoundaryBlips()
    for _, blip in ipairs(boundaryBlips) do
        if DoesBlipExist(blip) then
            RemoveBlip(blip)
        end
    end

    boundaryBlips = {}
end

CreateThread(function()
    while isRunning and not NetworkIsSessionStarted() do
        Wait(0)
    end

    if not isRunning or not config.enabled then
        return
    end

    configureMapZoom()
    createBoundaryBlips()

    while isRunning do
        SetRadarAsExteriorThisFrame()
        SetRadarAsInteriorThisFrame(
            config.radar.interior,
            config.radar.x,
            config.radar.y,
            config.radar.z,
            config.radar.rotation
        )

        Wait(0)
    end
end)

CreateThread(function()
    while isRunning and not NetworkIsSessionStarted() do
        Wait(0)
    end

    if not isRunning or not config.enabled then
        return
    end

    SetRadarZoom(config.zoom.initialRadar)

    while isRunning do
        Wait(config.zoom.refreshInterval)

        if not isRunning then
            return
        end

        SetRadarZoom(config.zoom.radar)
    end
end)

AddEventHandler('onClientResourceStop', function(resourceName)
    if resourceName ~= currentResourceName then
        return
    end

    isRunning = false
    removeBoundaryBlips()
end)
