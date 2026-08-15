local snapshotRetryGeneration = 0
local characterPreview = VoliaCharacterPreview
local playerGuard = VoliaPlayerGuard

local function requestSnapshotWithRetry()
    snapshotRetryGeneration = snapshotRetryGeneration + 1
    local generation = snapshotRetryGeneration

    CreateThread(function()
        for _ = 1, 15 do
            if generation ~= snapshotRetryGeneration
                or VoliaClientPlayerState.getSnapshot() ~= nil then
                return
            end

            VoliaRequestBus.send("state.requestSnapshot")
            Wait(1000)
        end
    end)
end

AddEventHandler("onClientResourceStart", function(resourceName)
    if resourceName ~= GetCurrentResourceName() then
        return
    end

    requestSnapshotWithRetry()
end)

AddEventHandler("onClientResourceStop", function(resourceName)
    if resourceName ~= GetCurrentResourceName() then return end
    characterPreview.stop(true)
    playerGuard.reset()
    snapshotRetryGeneration = snapshotRetryGeneration + 1
    SetNuiFocus(false, false)
    SetNuiFocusKeepInput(false)
end)

AddEventHandler("playerSpawned", function()
    local playerState = VoliaClientPlayerState.getSnapshot()
    if playerState ~= nil then
        VoliaPlayerGuard.onStateChanged(playerState)
    end
end)
