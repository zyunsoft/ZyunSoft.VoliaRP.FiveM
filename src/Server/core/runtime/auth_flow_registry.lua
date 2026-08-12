-- Лише runtime-прив'язка централізованого auth flow до активного гравця.
-- Сам auth flow зберігається в Service.

VoliaRuntimeAuthFlowRegistry = {}

local flowsById = {}
local flowIdByPlayer = {}
local flowIdByExternalUserId = {}
local flowIdByIdentifierKey = {}

local function composeIdentifierKey(socialClubId, discordId)
    return (socialClubId or "") .. ":" .. (discordId or "")
end

function VoliaRuntimeAuthFlowRegistry.create(playerSource, sessionGeneration, flow)
    assert(type(playerSource) == "number", "Для auth flow потрібен player source")
    assert(type(sessionGeneration) == "number", "Для auth flow потрібен session generation")
    assert(type(flow) == "table" and type(flow.flowId) == "string" and flow.flowId ~= "", "Auth flow має містити id")

    VoliaRuntimeAuthFlowRegistry.clearPlayer(playerSource)
    local stored = {
        flowId = flow.flowId,
        correlationId = flow.correlationId,
        externalUserId = flow.externalUserId,
        socialClubId = flow.socialClubId,
        discordId = flow.discordId,
        nickname = flow.nickname,
        playerSource = playerSource,
        sessionGeneration = sessionGeneration,
        authorizationUrl = flow.authorizationUrl,
        createdAt = os.time()
    }

    flowsById[stored.flowId] = stored
    flowIdByPlayer[playerSource] = stored.flowId
    if type(stored.externalUserId) == "string" and stored.externalUserId ~= "" then
        flowIdByExternalUserId[stored.externalUserId] = stored.flowId
    end
    flowIdByIdentifierKey[composeIdentifierKey(stored.socialClubId, stored.discordId)] = stored.flowId
    return stored
end

function VoliaRuntimeAuthFlowRegistry.markCompleted(flow, completion)
    assert(type(flow) == "table", "Для завершення потрібен auth flow")
    flow.completion = completion
    return flow
end

function VoliaRuntimeAuthFlowRegistry.get(flowId) return flowsById[flowId] end

function VoliaRuntimeAuthFlowRegistry.getByPlayer(playerSource)
    local flowId = flowIdByPlayer[playerSource]
    return flowId == nil and nil or flowsById[flowId]
end

function VoliaRuntimeAuthFlowRegistry.findByExternalUserId(externalUserId)
    local flowId = flowIdByExternalUserId[externalUserId]
    return flowId == nil and nil or flowsById[flowId]
end

function VoliaRuntimeAuthFlowRegistry.findByIdentifiers(socialClubId, discordId)
    local flowId = flowIdByIdentifierKey[composeIdentifierKey(socialClubId, discordId)]
    return flowId == nil and nil or flowsById[flowId]
end

function VoliaRuntimeAuthFlowRegistry.attach(flow, playerSource, sessionGeneration)
    if flow.playerSource ~= nil and flowIdByPlayer[flow.playerSource] == flow.flowId then
        flowIdByPlayer[flow.playerSource] = nil
    end
    VoliaRuntimeAuthFlowRegistry.clearPlayer(playerSource)
    flow.playerSource = playerSource
    flow.sessionGeneration = sessionGeneration
    flowIdByPlayer[playerSource] = flow.flowId
    flowsById[flow.flowId] = flow
    return flow
end

function VoliaRuntimeAuthFlowRegistry.detachPlayer(playerSource)
    local flowId = flowIdByPlayer[playerSource]
    if flowId == nil then return nil end
    local flow = flowsById[flowId]
    flowIdByPlayer[playerSource] = nil
    if flow ~= nil then flow.playerSource = nil; flow.sessionGeneration = nil end
    return flow
end

function VoliaRuntimeAuthFlowRegistry.clear(flowId)
    local flow = flowsById[flowId]
    if flow == nil then return false end
    if flow.playerSource ~= nil and flowIdByPlayer[flow.playerSource] == flowId then flowIdByPlayer[flow.playerSource] = nil end
    if flow.externalUserId ~= nil and flowIdByExternalUserId[flow.externalUserId] == flowId then flowIdByExternalUserId[flow.externalUserId] = nil end
    local identifierKey = composeIdentifierKey(flow.socialClubId, flow.discordId)
    if flowIdByIdentifierKey[identifierKey] == flowId then flowIdByIdentifierKey[identifierKey] = nil end
    flowsById[flowId] = nil
    return true
end

function VoliaRuntimeAuthFlowRegistry.clearPlayer(playerSource)
    local flow = VoliaRuntimeAuthFlowRegistry.detachPlayer(playerSource)
    if flow == nil then return false end
    return VoliaRuntimeAuthFlowRegistry.clear(flow.flowId)
end
