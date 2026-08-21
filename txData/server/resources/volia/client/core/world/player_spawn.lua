VoliaPlayerSpawn = {}

local spawnLocation = {
    x = -1037.50,
    y = -2737.50,
    z = 20.05,
    heading = 328.90
}

local collisionTimeoutMilliseconds = 5000
local modelLoadTimeoutMilliseconds = 15000
local maximumBootstrapAttempts = 5
local activeSessionGeneration = nil
local bootstrapRunning = false
local bootstrapComplete = false
local bootstrapAttemptCount = 0
local bootstrapRequestId = 0
local readyRequestId = 0
local modelRequestId = 0
local stabilizedPed = nil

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

local function releaseSpawnPed(ped)
    if ped == nil or not DoesEntityExist(ped) then return end
    SetBlockingOfNonTemporaryEvents(ped, false)
    SetPedCanRagdoll(ped, true)
    SetPedCanPlayAmbientAnims(ped, true)
    SetPedCanPlayAmbientBaseAnims(ped, true)
    SetPedCanPlayGestureAnims(ped, true)
end

local function requestModel(modelName, validator)
    if type(modelName) ~= "string" or modelName == "" or #modelName > 128 then
        return nil
    end

    local modelHash = joaat(modelName)
    if not IsModelInCdimage(modelHash) or not IsModelValid(modelHash) then
        return nil
    end

    modelRequestId = modelRequestId + 1
    local requestId = modelRequestId
    local runtimeGeneration = VoliaClientRuntime.captureGeneration()
    local function canContinue()
        if requestId ~= modelRequestId or not VoliaClientRuntime.isCurrent(runtimeGeneration) then
            return false
        end
        if validator == nil then return true end
        local checked, valid = pcall(validator)
        return checked and valid == true
    end

    RequestModel(modelHash)
    local deadline = GetGameTimer() + modelLoadTimeoutMilliseconds
    while not HasModelLoaded(modelHash) do
        if not canContinue() or GetGameTimer() >= deadline then
            SetModelAsNoLongerNeeded(modelHash)
            return nil
        end
        Wait(0)
    end

    if not canContinue() then
        SetModelAsNoLongerNeeded(modelHash)
        return nil
    end

    return modelHash
end

local function waitForCollision(ped, requestId, runtimeGeneration)
    local location = spawnLocation
    local deadline = GetGameTimer() + collisionTimeoutMilliseconds
    RequestCollisionAtCoord(location.x, location.y, location.z)

    while DoesEntityExist(ped)
        and not HasCollisionLoadedAroundEntity(ped)
        and requestId == bootstrapRequestId
        and VoliaClientRuntime.isCurrent(runtimeGeneration)
        and GetGameTimer() < deadline do
        RequestCollisionAtCoord(location.x, location.y, location.z)
        Wait(0)
    end

    return DoesEntityExist(ped)
        and requestId == bootstrapRequestId
        and VoliaClientRuntime.isCurrent(runtimeGeneration)
        and HasCollisionLoadedAroundEntity(ped)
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
    if bootstrapRunning or bootstrapComplete or bootstrapAttemptCount >= maximumBootstrapAttempts
        or not VoliaClientRuntime.isActive() then return end
    bootstrapRunning = true
    bootstrapAttemptCount = bootstrapAttemptCount + 1
    local attempt = bootstrapAttemptCount
    bootstrapRequestId = bootstrapRequestId + 1
    local requestId = bootstrapRequestId
    local runtimeGeneration = VoliaClientRuntime.captureGeneration()

    CreateThread(function()
        local function abort()
            if requestId ~= bootstrapRequestId then return end
            if VoliaClientRuntime.isCurrent(runtimeGeneration) then ClearFocus() end
            bootstrapRunning = false
            if VoliaClientRuntime.isCurrent(runtimeGeneration)
                and sessionGeneration == activeSessionGeneration and not bootstrapComplete
                and attempt < maximumBootstrapAttempts then
                local retryDelay = math.min(4000, 250 * (2 ^ (attempt - 1)))
                Citizen.SetTimeout(retryDelay, function()
                    if VoliaClientRuntime.isCurrent(runtimeGeneration) then bootstrap(sessionGeneration) end
                end)
            elseif attempt >= maximumBootstrapAttempts then
                print(("[Volia] Spawn зупинено після %d невдалих спроб"):format(attempt))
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
        if not waitForCollision(ped, requestId, runtimeGeneration) then
            abort()
            return
        end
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
        stabilizedPed = ped
        local state = VoliaClientPlayerState.getSnapshot()
        if state ~= nil then
            VoliaPlayerGuard.onStateChanged(state)
        end
        ClearFocus()
        bootstrapRunning = false
        bootstrapComplete = true
        bootstrapAttemptCount = 0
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
        bootstrapAttemptCount = 0
        modelRequestId = modelRequestId + 1
    end

    local spawnStatus = state.spawn and state.spawn.status or nil
    if spawnStatus == "spawned" and stabilizedPed ~= nil then
        releaseSpawnPed(stabilizedPed)
        stabilizedPed = nil
    end
    local dimension = state.world and state.world.dimension or nil
    local privateWorld = type(dimension) == "table"
        and dimension.id ~= 0
        and dimension.owner == GetPlayerServerId(PlayerId())

    if privateWorld and (spawnStatus == "spawning" or (spawnStatus == "spawned" and not bootstrapComplete)) then
        bootstrap(state.sessionGeneration)
    end
end

function VoliaPlayerSpawn.setModel(modelName, validator)
    local modelHash = requestModel(modelName, validator)
    if modelHash == nil then return false end

    local previousPed = PlayerPedId()
    if not DoesEntityExist(previousPed) then
        SetModelAsNoLongerNeeded(modelHash)
        return false
    end
    local position = GetEntityCoords(previousPed)
    local heading = GetEntityHeading(previousPed)
    if validator ~= nil then
        local checked, valid = pcall(validator)
        if not checked or valid ~= true then
            SetModelAsNoLongerNeeded(modelHash)
            return false
        end
    end
    SetPlayerModel(PlayerId(), modelHash)
    SetModelAsNoLongerNeeded(modelHash)
    Wait(0)

    if validator ~= nil then
        local checked, valid = pcall(validator)
        if not checked or valid ~= true then return false end
    end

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

function VoliaPlayerSpawn.cancelModelRequest()
    modelRequestId = modelRequestId + 1
end

function VoliaPlayerSpawn.reset()
    activeSessionGeneration = nil
    bootstrapRequestId = bootstrapRequestId + 1
    readyRequestId = readyRequestId + 1
    bootstrapRunning = false
    bootstrapComplete = false
    bootstrapAttemptCount = 0
    modelRequestId = modelRequestId + 1
    ClearFocus()
end

function VoliaPlayerSpawn.onResourceStop()
    activeSessionGeneration = nil
    bootstrapRequestId = bootstrapRequestId + 1
    readyRequestId = readyRequestId + 1
    modelRequestId = modelRequestId + 1
    bootstrapRunning = false
    bootstrapComplete = false
    bootstrapAttemptCount = 0
    stabilizedPed = nil
end
