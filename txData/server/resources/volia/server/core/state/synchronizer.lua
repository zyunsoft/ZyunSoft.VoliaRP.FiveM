-- Синхронізує canonical server state з клієнтами та контролює застосовану revision.

VoliaStateSynchronizer = {}

local resourceAcknowledgements = {}
local playerAcknowledgements = {}

local function sendSnapshot(playerSource)
    TriggerClientEvent(
        "volia:state:snapshot",
        playerSource,
        VoliaServerState.getSnapshot())
end

local function sendPlayerSnapshot(playerSource)
    local playerState = VoliaPlayerStateStore.get(playerSource)
    if playerState == nil then
        return
    end

    TriggerClientEvent(
        "volia:player-state:snapshot",
        playerSource,
        playerState)
end

RegisterNetEvent("volia:state:requestSnapshot", function()
    sendSnapshot(source)
end)

RegisterNetEvent("volia:state:applied", function(revision)
    local playerSource = source
    local currentState = VoliaServerState.getSnapshot()

    if type(revision) ~= "number" then
        return
    end

    if revision == currentState.revision then
        resourceAcknowledgements[playerSource] = revision
    elseif revision < currentState.revision then
        sendSnapshot(playerSource)
    end
end)

RegisterNetEvent("volia:player-state:applied", function(revision)
    local playerSource = source
    local currentState = VoliaPlayerStateStore.get(playerSource)

    if currentState == nil or type(revision) ~= "number" then
        return
    end

    if revision == currentState.revision then
        playerAcknowledgements[playerSource] = revision
    elseif revision < currentState.revision then
        sendPlayerSnapshot(playerSource)
    end
end)

function VoliaStateSynchronizer.sendSnapshot(playerSource)
    sendSnapshot(playerSource)
end

function VoliaStateSynchronizer.sendPlayerSnapshot(playerSource)
    sendPlayerSnapshot(playerSource)
end

function VoliaStateSynchronizer.removePlayer(playerSource)
    resourceAcknowledgements[playerSource] = nil
    playerAcknowledgements[playerSource] = nil
end

CreateThread(function()
    while true do
        local resourceState = VoliaServerState.getSnapshot()

        for _, rawPlayerSource in ipairs(GetPlayers()) do
            local playerSource = tonumber(rawPlayerSource)
            local playerState = VoliaPlayerStateStore.get(playerSource)

            if playerState ~= nil then
                if resourceAcknowledgements[playerSource] ~= resourceState.revision then
                    sendSnapshot(playerSource)
                end

                if playerAcknowledgements[playerSource] ~= playerState.revision then
                    sendPlayerSnapshot(playerSource)
                end
            end
        end

        Wait(10000)
    end
end)
