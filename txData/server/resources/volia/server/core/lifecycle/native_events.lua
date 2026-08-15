local resourceRuntime = VoliaResourceRuntime
local servicePoller = VoliaServicePoller
local serviceMonitor = VoliaServiceMonitor
local resourceReadiness = VoliaResourceReadiness
local playerStateStore = VoliaPlayerStateStore
local playerSession = VoliaPlayerSession
local stateSynchronizer = VoliaStateSynchronizer
local logger = VoliaLogger

assert(resourceRuntime and servicePoller and serviceMonitor and resourceReadiness
    and playerStateStore and playerSession and stateSynchronizer and logger,
    "Server lifecycle dependencies must be loaded before native events")

AddEventHandler("playerConnecting", function(_, _, deferrals)
    resourceReadiness.waitForReady(deferrals)
end)

AddEventHandler("playerJoining", function()
    local playerSource = tonumber(source)

    playerSession.start(playerSource)

    Citizen.SetTimeout(0, function()
        stateSynchronizer.sendSnapshot(playerSource)
    end)
end)

AddEventHandler("onResourceStart", function(resourceName)
    if resourceName ~= GetCurrentResourceName() then
        return
    end

    Citizen.SetTimeout(0, function()
        for _, rawPlayerSource in ipairs(GetPlayers()) do
            local playerSource = tonumber(rawPlayerSource)

            if not playerStateStore.exists(playerSource) then
                playerSession.start(playerSource)
                stateSynchronizer.sendSnapshot(playerSource)
            end
        end
    end)
end)

AddEventHandler("onResourceStop", function(resourceName)
    if resourceName ~= GetCurrentResourceName() then return end

    resourceRuntime.stop()
    servicePoller.stop()
    serviceMonitor.stop()
end)

AddEventHandler("playerDropped", function(reason)
    local playerSource = tonumber(source)

    playerSession.remove(playerSource)

    logger.debug(("Гравець %s відключився: %s")
        :format(tostring(playerSource), reason or "причина не вказана"))
end)
