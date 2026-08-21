-- Runtime-перевірки DTO на client/server/HTTP межах.

VoliaContracts = {}

function VoliaContracts.isNonEmptyString(value, maximumLength)
    return type(value) == "string" and value ~= ""
        and (maximumLength == nil or #value <= maximumLength)
end

local function isBoundedClientPayload(value, depth, budget)
    if depth > 8 then return false end

    for key, item in pairs(value) do
        budget.count = budget.count + 1
        local validKey = VoliaContracts.isNonEmptyString(key, 100)
            or (type(key) == "number" and key >= 1 and key % 1 == 0)
        if budget.count > 256 or not validKey then
            return false
        end

        local itemType = type(item)
        if itemType == "string" then
            if #item > 4096 then return false end
        elseif itemType == "table" then
            if not isBoundedClientPayload(item, depth + 1, budget) then return false end
        elseif itemType ~= "number" and itemType ~= "boolean" then
            return false
        end
    end

    return true
end

local function isBoundedServicePayload(value, depth, budget)
    if depth > 12 then return false end
    for key, item in pairs(value) do
        budget.count = budget.count + 1
        if budget.count > 2048 then return false end
        if type(key) ~= "string" and type(key) ~= "number" then return false end
        if type(key) == "string" and #key > 256 then return false end

        local itemType = type(item)
        if itemType == "string" then
            if #item > 65536 then return false end
        elseif itemType == "table" then
            if not isBoundedServicePayload(item, depth + 1, budget) then return false end
        elseif itemType ~= "number" and itemType ~= "boolean" then
            return false
        end
    end
    return true
end

---@param value unknown
---@return boolean
local function isPlayerCharacterState(value)
    if type(value) ~= "table" or VoliaPlayerStateDefinitions.character[value.status] == nil then
        return false
    end
    local hasDraft = value.draftId ~= nil
    local validDraft = (value.draftId == nil and value.draftVersion == nil)
        or (type(value.draftId) == "number" and value.draftId > 0 and value.draftId % 1 == 0
            and type(value.draftVersion) == "number" and value.draftVersion > 0 and value.draftVersion % 1 == 0)
    return validDraft
        and (value.gender == nil or value.gender == 1 or value.gender == 2)
        and ((value.status ~= "editing" and value.status ~= "naming") or hasDraft)
        and ((value.status ~= "none" and value.status ~= "gender_selection" and value.status ~= "selected") or not hasDraft)
        and ((value.status ~= "none" and value.status ~= "gender_selection") or value.gender == nil)
        and ((value.status ~= "ready" and value.status ~= "selected") or value.gender ~= nil)
end

---@param value unknown
---@return boolean
function VoliaContracts.isPlayerState(value)
    return type(value) == "table"
        and type(value.source) == "number"
        and type(value.revision) == "number"
        and type(value.sessionGeneration) == "number"
        and VoliaPlayerStateDefinitions.lifecycle[value.lifecycle] ~= nil
        and VoliaPlayerStateDefinitions.authorization[value.authorization] ~= nil
        and VoliaPlayerStateDefinitions.authorizationFailure[value.authorizationFailure] ~= nil
        and isPlayerCharacterState(value.character)
        and type(value.runtimeAppearance) == "table"
        and (value.runtimeAppearance.modelOverride == nil
            or VoliaContracts.isNonEmptyString(value.runtimeAppearance.modelOverride, 256))
        and type(value.spawn) == "table"
        and VoliaPlayerStateDefinitions.spawn[value.spawn.status] ~= nil
        and type(value.world) == "table"
        and type(value.world.accessProfile) == "string"
        and type(value.world.area) == "string"
        and type(value.world.dimension) == "table"
        and type(value.world.dimension.id) == "number"
        and type(value.world.bucket) == "number"
end

---@param value unknown
---@return boolean
function VoliaContracts.isResourceState(value)
    return type(value) == "table"
        and type(value.revision) == "number"
        and VoliaStateDefinitions.resourceLifecycle[value.resourceLifecycle] ~= nil
        and VoliaStateDefinitions.service[value.service] ~= nil
        and VoliaStateDefinitions.authorization[value.authorization] ~= nil
        and type(value.errors) == "table"
end

function VoliaContracts.isClientRequest(value)
    return type(value) == "table"
        and VoliaContracts.isNonEmptyString(value.id, 128)
        and VoliaContracts.isNonEmptyString(value.action, 100)
        and (value.payload == nil
            or (type(value.payload) == "table"
                and isBoundedClientPayload(value.payload, 1, { count = 0 })))
end

function VoliaContracts.isServiceEvent(value)
    return type(value) == "table"
        and VoliaContracts.isNonEmptyString(value.id, 64)
        and VoliaContracts.isNonEmptyString(value.type, 128)
        and type(value.payload) == "table"
        and isBoundedServicePayload(value.payload, 1, { count = 0 })
end

function VoliaContracts.isAuthorizationFlow(value)
    return type(value) == "table"
        and VoliaContracts.isNonEmptyString(value.flowId, 64)
        and VoliaContracts.isNonEmptyString(value.authorizationUrl, 4096)
end

function VoliaContracts.isSessionValidation(value)
    return type(value) == "table"
        and VoliaContracts.isNonEmptyString(value.sessionId, 64)
        and VoliaContracts.isNonEmptyString(value.identityUserId, 64)
        and type(value.userId) == "number"
end

---@param value unknown
---@return boolean
function VoliaContracts.isCharacterSelection(value)
    if type(value) ~= "table" then return false end
    if value.status ~= "empty" and value.status ~= "draft" and value.status ~= "ready" then
        return false
    end
    local function hasCharacterData(model)
        return type(model) == "table"
            and type(model.id) == "number" and model.id > 0
            and type(model.data) == "table"
            and type(model.data.model) == "table"
            and (model.data.model.gender == 1 or model.data.model.gender == 2)
    end
    local function hasDraftData(draft)
        return type(draft) == "table"
            and type(draft.id) == "number" and draft.id > 0
            and type(draft.version) == "number" and draft.version > 0
            and type(draft.data) == "table"
            and type(draft.data.model) == "table"
            and (draft.data.model.gender == 1 or draft.data.model.gender == 2)
    end

    if value.status == "empty" then
        return value.character == nil and value.draft == nil
    end
    if value.status == "draft" then
        return hasDraftData(value.draft)
            and (value.character == nil or hasCharacterData(value.character))
    end
    return hasCharacterData(value.character) and value.draft == nil
end

function VoliaContracts.isTwoFactorAuthenticationRequirement(value)
    if type(value) ~= "table" or type(value.status) ~= "string" then
        return false
    end

    if value.status == "notrequired" then
        return true
    end

    return VoliaContracts.isNonEmptyString(value.challengeId, 64)
        and VoliaContracts.isNonEmptyString(value.correlationId, 256)
        and type(value.remainingAttempts) == "number"
        and VoliaContracts.isNonEmptyString(value.expiresAt, 64)
end

function VoliaContracts.isTwoFactorAuthenticationVerification(value)
    return type(value) == "table"
        and type(value.status) == "string"
        and VoliaContracts.isNonEmptyString(value.challengeId, 64)
        and type(value.remainingAttempts) == "number"
        and VoliaContracts.isNonEmptyString(value.expiresAt, 64)
end
