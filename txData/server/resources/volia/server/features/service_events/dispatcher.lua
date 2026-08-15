-- Реєстр і dispatcher універсальних service events.

VoliaServiceEventDispatcher = {}

local handlers = {}
local handlerTimeoutMilliseconds = math.max(
    1000,
    GetConvarInt("ServiceEvents__HandlerTimeoutMilliseconds", 35000))

function VoliaServiceEventDispatcher.register(eventType, handler)
    if type(eventType) ~= "string" or eventType == "" then
        error("Тип service event має бути непорожнім рядком")
    end

    if type(handler) ~= "function" then
        error("Handler service event має бути функцією")
    end

    if handlers[eventType] ~= nil then
        error(("Handler service event '%s' вже зареєстрований"):format(eventType))
    end

    handlers[eventType] = handler
end

function VoliaServiceEventDispatcher.dispatch(event, callback)
    if type(callback) ~= "function" then
        error("Для dispatcher service event потрібно передати callback")
    end

    if not VoliaContracts.isServiceEvent(event) then
        callback(false, "Service event не відповідає runtime-контракту")
        return
    end

    local handler = handlers[event.type]
    if handler == nil then
        callback(false, ("Handler для service event '%s' не зареєстрований"):format(event.type))
        return
    end

    local completed = false
    local function complete(success, errorMessage)
        if completed then return end
        completed = true
        callback(success, errorMessage)
    end

    Citizen.SetTimeout(handlerTimeoutMilliseconds, function()
        complete(false, ("Перевищено час обробки service event '%s'"):format(event.type))
    end)

    local ok, errorMessage = pcall(handler, event, complete)
    if not ok then
        complete(false, errorMessage)
    end
end
