-- Реєстр і dispatcher універсальних service events.

VoliaServiceEventDispatcher = {}

local handlers = {}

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

    if type(event) ~= "table" then
        callback(false, "Service event має бути таблицею")
        return
    end

    if type(event.id) ~= "string" or event.id == "" then
        callback(false, "Service event не має коректного id")
        return
    end

    if type(event.type) ~= "string" or event.type == "" then
        callback(false, "Service event не має коректного type")
        return
    end

    local handler = handlers[event.type]
    if handler == nil then
        callback(false, ("Handler для service event '%s' не зареєстрований"):format(event.type))
        return
    end

    local ok, errorMessage = pcall(handler, event, callback)
    if not ok then
        callback(false, errorMessage)
    end
end
