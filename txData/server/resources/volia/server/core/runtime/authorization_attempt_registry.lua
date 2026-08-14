-- Лише короткоживуча runtime-прив'язка Service AuthFlow до активного FiveM-підключення.
-- AuthFlow, його статус і результат належать Service та тут не кешуються.

VoliaAuthorizationAttemptRegistry = {}

local attemptsByFlowId = {}
local flowIdByPlayer = {}
local retentionSeconds = 1800

local function isExpired(attempt)
    return attempt.expiresAt <= os.time()
end

function VoliaAuthorizationAttemptRegistry.create(playerSource, sessionGeneration, flow)
    assert(type(playerSource) == "number", "Для authorization attempt потрібен player source")
    assert(type(sessionGeneration) == "number", "Для authorization attempt потрібен session generation")
    assert(type(flow) == "table" and type(flow.flowId) == "string" and flow.flowId ~= "",
        "Authorization attempt має містити flow id")

    local previousAttempt = attemptsByFlowId[flow.flowId]
    local displacedPlayerSource = previousAttempt ~= nil
        and previousAttempt.playerSource ~= playerSource
        and previousAttempt.playerSource or nil

    VoliaAuthorizationAttemptRegistry.clearPlayer(playerSource)
    VoliaAuthorizationAttemptRegistry.clear(flow.flowId)

    local attempt = {
        flowId = flow.flowId,
        playerSource = playerSource,
        sessionGeneration = sessionGeneration,
        authorizationUrl = flow.authorizationUrl,
        createdAt = os.time(),
        expiresAt = os.time() + retentionSeconds
    }

    attemptsByFlowId[attempt.flowId] = attempt
    flowIdByPlayer[playerSource] = attempt.flowId
    return attempt, displacedPlayerSource
end

function VoliaAuthorizationAttemptRegistry.get(flowId)
    local attempt = attemptsByFlowId[flowId]
    if attempt == nil then return nil end

    if not VoliaPlayerSession.isCurrent(attempt.playerSource, attempt.sessionGeneration) then
        VoliaAuthorizationAttemptRegistry.clear(flowId)
        return nil
    end

    if isExpired(attempt) then
        VoliaAuthorizationAttemptRegistry.clear(flowId)
        VoliaPlayerSession.resetToGuest(
            attempt.playerSource,
            "Час очікування авторизації минув",
            "expired",
            "expired")
        return nil
    end

    return attempt
end

function VoliaAuthorizationAttemptRegistry.getByPlayer(playerSource)
    local flowId = flowIdByPlayer[playerSource]
    return flowId == nil and nil or VoliaAuthorizationAttemptRegistry.get(flowId)
end

function VoliaAuthorizationAttemptRegistry.clear(flowId)
    local attempt = attemptsByFlowId[flowId]
    if attempt == nil then return false end

    attemptsByFlowId[flowId] = nil
    if flowIdByPlayer[attempt.playerSource] == flowId then
        flowIdByPlayer[attempt.playerSource] = nil
    end
    return true
end

function VoliaAuthorizationAttemptRegistry.clearPlayer(playerSource)
    local flowId = flowIdByPlayer[playerSource]
    return flowId ~= nil and VoliaAuthorizationAttemptRegistry.clear(flowId) or false
end

function VoliaAuthorizationAttemptRegistry.clearExpired()
    local expiredAttempts = {}
    for flowId, attempt in pairs(attemptsByFlowId) do
        if isExpired(attempt)
            or not VoliaPlayerSession.isCurrent(attempt.playerSource, attempt.sessionGeneration) then
            expiredAttempts[#expiredAttempts + 1] = attempt
        end
    end
    for _, attempt in ipairs(expiredAttempts) do
        local isCurrent = VoliaPlayerSession.isCurrent(attempt.playerSource, attempt.sessionGeneration)
        VoliaAuthorizationAttemptRegistry.clear(attempt.flowId)
        if isCurrent and isExpired(attempt) then
            VoliaPlayerSession.resetToGuest(
                attempt.playerSource,
                "Час очікування авторизації минув",
                "expired",
                "expired")
        end
    end
    return #expiredAttempts
end

CreateThread(function()
    while true do
        Wait(60000)
        VoliaAuthorizationAttemptRegistry.clearExpired()
    end
end)
