-- Серіалізує асинхронні authorization-операції окремо для кожного підключення.
-- Об'єкт operation також захищає від повторного використання FiveM player source.

VoliaAuthorizationOperationRegistry = {}

local operationsByPlayer = {}
local nextOperationId = 0

function VoliaAuthorizationOperationRegistry.begin(playerSource, operationType)
    if operationsByPlayer[playerSource] ~= nil then
        return nil, "Операція авторизації вже виконується"
    end

    local sessionGeneration = VoliaPlayerSession.getGeneration(playerSource)
    if sessionGeneration == nil then
        return nil, "Сесія гравця вже завершена"
    end

    nextOperationId = nextOperationId + 1
    local operation = {
        id = nextOperationId,
        type = operationType,
        playerSource = playerSource,
        sessionGeneration = sessionGeneration,
        startedAt = os.time()
    }

    operationsByPlayer[playerSource] = operation
    return operation
end

function VoliaAuthorizationOperationRegistry.isCurrent(operation)
    return type(operation) == "table"
        and operationsByPlayer[operation.playerSource] == operation
        and VoliaPlayerSession.isCurrent(operation.playerSource, operation.sessionGeneration)
end

function VoliaAuthorizationOperationRegistry.finish(operation)
    if type(operation) ~= "table" or operationsByPlayer[operation.playerSource] ~= operation then
        return false
    end

    operationsByPlayer[operation.playerSource] = nil
    return true
end

function VoliaAuthorizationOperationRegistry.clearPlayer(playerSource)
    operationsByPlayer[playerSource] = nil
end
