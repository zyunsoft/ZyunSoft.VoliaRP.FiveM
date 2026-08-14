-- Мінімальна runtime-прив'язка 2FA challenge до актуального підключення.
-- Джерелом істини та TTL залишається Service/Redis.

VoliaTwoFactorAuthenticationChallengeRegistry = {}

local challengesByPlayer = {}

function VoliaTwoFactorAuthenticationChallengeRegistry.set(playerSource, challenge)
    assert(type(playerSource) == "number", "Для 2FA challenge потрібен player source")
    assert(type(challenge) == "table", "Для 2FA challenge потрібні дані")
    assert(VoliaContracts.isNonEmptyString(challenge.id, 64), "Потрібен 2FA challenge id")
    assert(VoliaContracts.isNonEmptyString(challenge.correlationId, 256), "Потрібен correlation id")
    assert(type(challenge.sessionGeneration) == "number", "Потрібна generation сесії гравця")

    challengesByPlayer[playerSource] = {
        id = challenge.id,
        correlationId = challenge.correlationId,
        purpose = challenge.purpose,
        sessionGeneration = challenge.sessionGeneration,
        status = challenge.status,
        remainingAttempts = challenge.remainingAttempts,
        expiresAt = challenge.expiresAt
    }
    return challengesByPlayer[playerSource]
end

function VoliaTwoFactorAuthenticationChallengeRegistry.get(playerSource)
    local challenge = challengesByPlayer[playerSource]
    if challenge == nil then return nil end
    if not VoliaPlayerSession.isCurrent(playerSource, challenge.sessionGeneration) then
        challengesByPlayer[playerSource] = nil
        return nil
    end
    return challenge
end

function VoliaTwoFactorAuthenticationChallengeRegistry.clearPlayer(playerSource)
    local existed = challengesByPlayer[playerSource] ~= nil
    challengesByPlayer[playerSource] = nil
    return existed
end
