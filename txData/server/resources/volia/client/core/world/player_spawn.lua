VoliaPlayerSpawn = {}

local spawnLocation = {
    x = -1037.50,
    y = -2737.50,
    z = 20.05,
    heading = 328.90
}

local collisionTimeoutMilliseconds = 5000
local modelLoadTimeoutMilliseconds = 15000
local activeSessionGeneration = nil
local bootstrapRunning = false
local bootstrapComplete = false
local bootstrapRequestId = 0
local readyRequestId = 0
local modelRequestId = 0

local function stabilizeSpawnPed(ped)
    FreezeEntityPosition(ped, true)
    SetEntityInvincible(ped, true)
    SetBlockingOfNonTemporaryEvents(ped, true)
    SetPedCanRagdoll(ped, false)
    SetPedCanPlayAmbientAnims(ped, false)
    SetPedCanPlayAmbientBaseAnims(ped, false)
    SetPedCanPlayGestureAnims(ped, false)
    ClearPedTasksImmediately(ped)
    TaskStandStill(ped, -1)
    SetPedComponentVariation(ped, 2, 0, 0, 0)
    SetPedHairColor(ped, 0, 0)
end

local function requestModel(modelName)
    if type(modelName) ~= "string" or modelName == "" or #modelName > 128 then
        return nil
    end

    local modelHash = joaat(modelName)
    if not IsModelInCdimage(modelHash) or not IsModelValid(modelHash) then
        return nil
    end

    modelRequestId = modelRequestId + 1
    local requestId = modelRequestId
    RequestModel(modelHash)
    local deadline = GetGameTimer() + modelLoadTimeoutMilliseconds
    while not HasModelLoaded(modelHash) do
        if requestId ~= modelRequestId or GetGameTimer() >= deadline then
            return nil
        end
        Wait(0)
    end

    return modelHash
end

local function waitForCollision(ped)
    local location = spawnLocation
    local deadline = GetGameTimer() + collisionTimeoutMilliseconds
    RequestCollisionAtCoord(location.x, location.y, location.z)

    while DoesEntityExist(ped)
        and not HasCollisionLoadedAroundEntity(ped)
        and GetGameTimer() < deadline do
        RequestCollisionAtCoord(location.x, location.y, location.z)
        Wait(0)
    end

    return DoesEntityExist(ped)
end

local function acknowledgeReady(sessionGeneration)
    readyRequestId = readyRequestId + 1
    local requestId = readyRequestId

    CreateThread(function()
        for _ = 1, 15 do
            local state = VoliaClientPlayerState.getSnapshot()
            if requestId ~= readyRequestId
                or sessionGeneration ~= activeSessionGeneration
                or (state ~= nil and state.spawn ~= nil and state.spawn.status == "spawned") then
                return
            end

            TriggerServerEvent("volia:player:spawnReady", sessionGeneration)
            Wait(1000)
        end
    end)
end

local function bootstrap(sessionGeneration)
    if bootstrapRunning or bootstrapComplete then return end
    bootstrapRunning = true
    bootstrapRequestId = bootstrapRequestId + 1
    local requestId = bootstrapRequestId

    CreateThread(function()
        local function abort()
            if requestId ~= bootstrapRequestId then return end
            ClearFocus()
            bootstrapRunning = false
            if sessionGeneration == activeSessionGeneration and not bootstrapComplete then
                Citizen.SetTimeout(250, function()
                    bootstrap(sessionGeneration)
                end)
            end
        end

        local location = spawnLocation
        SetFocusPosAndVel(location.x, location.y, location.z, 0.0, 0.0, 0.0)
        RequestCollisionAtCoord(location.x, location.y, location.z)

        NetworkResurrectLocalPlayer(
            location.x,
            location.y,
            location.z,
            location.heading,
            true,
            false)
        Wait(0)
        local ped = PlayerPedId()

        if requestId ~= bootstrapRequestId
            or sessionGeneration ~= activeSessionGeneration
            or not DoesEntityExist(ped) then
            abort()
            return
        end

        SetEntityCoordsNoOffset(ped, location.x, location.y, location.z, false, false, false)
        SetEntityHeading(ped, location.heading)
        waitForCollision(ped)
        ped = PlayerPedId()

        if requestId ~= bootstrapRequestId
            or sessionGeneration ~= activeSessionGeneration
            or not DoesEntityExist(ped) then
            abort()
            return
        end

        SetEntityCoordsNoOffset(ped, location.x, location.y, location.z, false, false, false)
        SetEntityHeading(ped, location.heading)
        stabilizeSpawnPed(ped)
        local state = VoliaClientPlayerState.getSnapshot()
        if state ~= nil then
            VoliaPlayerGuard.onStateChanged(state)
        end
        ClearFocus()
        bootstrapRunning = false
        bootstrapComplete = true
        acknowledgeReady(sessionGeneration)
    end)
end

function VoliaPlayerSpawn.onStateChanged(state)
    if type(state) ~= "table" or type(state.sessionGeneration) ~= "number" then return end

    if activeSessionGeneration ~= state.sessionGeneration then
        activeSessionGeneration = state.sessionGeneration
        bootstrapRequestId = bootstrapRequestId + 1
        readyRequestId = readyRequestId + 1
        bootstrapRunning = false
        bootstrapComplete = false
        modelRequestId = modelRequestId + 1
    end

    local spawnStatus = state.spawn and state.spawn.status or nil
    local dimension = state.world and state.world.dimension or nil
    local privateWorld = type(dimension) == "table"
        and dimension.id ~= 0
        and dimension.owner == GetPlayerServerId(PlayerId())

    if privateWorld and (spawnStatus == "spawning" or (spawnStatus == "spawned" and not bootstrapComplete)) then
        bootstrap(state.sessionGeneration)
    end
end

function VoliaPlayerSpawn.setModel(modelName)
    local modelHash = requestModel(modelName)
    if modelHash == nil then return false end

    local previousPed = PlayerPedId()
    local position = GetEntityCoords(previousPed)
    local heading = GetEntityHeading(previousPed)
    SetPlayerModel(PlayerId(), modelHash)
    SetModelAsNoLongerNeeded(modelHash)
    Wait(0)

    local ped = PlayerPedId()
    if not DoesEntityExist(ped) then return false end
    SetEntityCoordsNoOffset(ped, position.x, position.y, position.z, false, false, false)
    SetEntityHeading(ped, heading)

    local state = VoliaClientPlayerState.getSnapshot()
    if state ~= nil and VoliaPlayerGuard ~= nil then
        VoliaPlayerGuard.onStateChanged(state)
    end
    return true
end

function VoliaPlayerSpawn.reset()
    activeSessionGeneration = nil
    bootstrapRequestId = bootstrapRequestId + 1
    readyRequestId = readyRequestId + 1
    bootstrapRunning = false
    bootstrapComplete = false
    modelRequestId = modelRequestId + 1
    ClearFocus()
end
