-- Централізоване керування життєвим циклом player session.

VoliaPlayerSession = {}

local sessionGenerations = {}
local playerStateRevisions = {}
local lastSessionGeneration = 0

local function nextSessionGeneration(playerSource)
    lastSessionGeneration = lastSessionGeneration + 1
    sessionGenerations[playerSource] = lastSessionGeneration
    return lastSessionGeneration
end

local function nextPlayerStateRevision(playerSource)
    local revision = (playerStateRevisions[playerSource] or 0) + 1
    playerStateRevisions[playerSource] = revision
    return revision
end

local function publish(playerSource)
    VoliaStateSynchronizer.sendPlayerSnapshot(playerSource)
end

local function moveToAuthenticationWorld(playerSource, playerState)
    local dimension = VoliaDimensionManager.allocatePersonal(playerSource)

    playerState.world.dimension = dimension
    playerState.world.bucket = dimension.id

    SetPlayerRoutingBucket(playerSource, dimension.id)
end

function VoliaPlayerSession.start(playerSource)
    local generation = nextSessionGeneration(playerSource)
    local playerState = VoliaCreateGuestPlayerState(playerSource, generation)
    playerState.revision = nextPlayerStateRevision(playerSource)

    moveToAuthenticationWorld(playerSource, playerState)
    VoliaPlayerStateStore.set(playerSource, playerState)
    publish(playerSource)
end

function VoliaPlayerSession.resetToGuest(playerSource, reason, authorization, authorizationFailure)
    if not VoliaPlayerStateStore.exists(playerSource) then
        return false
    end

    VoliaAuthorizationOperationRegistry.clearPlayer(playerSource)
    VoliaRuntimeSessionRegistry.clearPlayer(playerSource)
    VoliaAuthorizationAttemptRegistry.clearPlayer(playerSource)
	VoliaTwoFactorAuthenticationChallengeRegistry.clearPlayer(playerSource)
	TriggerClientEvent("volia:authorization:sessionCleared", playerSource)

    local generation = nextSessionGeneration(playerSource)
    local playerState = VoliaCreateGuestPlayerState(playerSource, generation)
    playerState.revision = nextPlayerStateRevision(playerSource)
    playerState.lastResetReason = reason or "Сесію скинуто"
    playerState.authorization = authorization or "required"
    playerState.authorizationFailure = authorizationFailure or "none"

    local previousState = VoliaPlayerStateStore.get(playerSource)
    if previousState ~= nil and previousState.world ~= nil
        and previousState.world.dimension ~= nil then
        VoliaDimensionManager.release(previousState.world.dimension.id)
    end
    moveToAuthenticationWorld(playerSource, playerState)
    VoliaPlayerStateStore.set(playerSource, playerState)
    publish(playerSource)

    print(("[Volia] Сесія гравця %s скинута до авторизації: %s")
        :format(tostring(playerSource), playerState.lastResetReason))

    return true
end

function VoliaPlayerSession.getGeneration(playerSource)
    return sessionGenerations[playerSource]
end

-- Єдиний генератор revision для всіх змін canonical player state.
function VoliaPlayerSession.nextStateRevision(playerSource)
    return nextPlayerStateRevision(playerSource)
end

function VoliaPlayerSession.isCurrent(playerSource, sessionGeneration)
    return type(sessionGeneration) == "number"
        and sessionGenerations[playerSource] == sessionGeneration
end

function VoliaPlayerSession.remove(playerSource)
    local playerState = VoliaPlayerStateStore.get(playerSource)
    if playerState ~= nil and playerState.world ~= nil and playerState.world.dimension ~= nil then
        VoliaDimensionManager.release(playerState.world.dimension.id)
    end

    VoliaAuthorizationOperationRegistry.clearPlayer(playerSource)
    VoliaRuntimeSessionRegistry.clearPlayer(playerSource)
    VoliaAuthorizationAttemptRegistry.clearPlayer(playerSource)
    VoliaTwoFactorAuthenticationChallengeRegistry.clearPlayer(playerSource)
    VoliaPlayerStateStore.remove(playerSource)
    VoliaRequestDispatcher.removePlayer(playerSource)
    if VoliaCharacterRequestRuntime ~= nil then
        VoliaCharacterRequestRuntime.removePlayer(playerSource)
    end
    sessionGenerations[playerSource] = nil
    playerStateRevisions[playerSource] = nil
    VoliaStateSynchronizer.removePlayer(playerSource)
end
