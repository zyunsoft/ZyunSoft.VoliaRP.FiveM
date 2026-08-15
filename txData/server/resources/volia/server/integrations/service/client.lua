-- Єдиний дозволений HTTP gateway до Service.

ServiceClient = {}

local resourceRuntime = VoliaResourceRuntime
local logger = VoliaLogger
local baseAddress = GetConvar("Service__BaseAddress", "")
local accessToken = GetConvar("Service__AccessToken", "")
local requestTimeoutMilliseconds = math.max(1000, GetConvarInt("Service__RequestTimeoutMilliseconds", 30000))

local function normalizePath(path)
    if type(path) ~= "string" or path == "" then
        error("Шлях ServiceClient має бути непорожнім рядком")
    end

    return path:sub(1, 1) == "/" and path or "/" .. path
end

local function decodeResponse(responseBody)
    if responseBody == nil or responseBody == "" then
        return nil, "Service повернув порожню відповідь"
    end

    local ok, decoded = pcall(json.decode, responseBody)
    if not ok then
        return nil, "Service повернув некоректний JSON"
    end

    return decoded
end

local function buildError(statusCode, errorData, responseBody)
    local responseData = nil
    if type(responseBody) == "string" and responseBody ~= "" then
        local decoded, decodeError = decodeResponse(responseBody)
        if decodeError == nil and type(decoded) == "table" then
            responseData = decoded
        end
    end

    -- UI отримує лише безпечне повідомлення без stack trace.
    if statusCode >= 500 then
        logger.error(("Service HTTP %s: %s"):format(tostring(statusCode), tostring(errorData or responseBody or "без деталей")))
        return {
            status = statusCode,
            message = "Сервіс тимчасово недоступний"
        }
    end

    local message = responseData and (responseData.message or responseData.detail or responseData.title) or errorData

    if message == nil or message == "" then
        message = "Запит до Service завершився помилкою HTTP зі статусом " .. tostring(statusCode)
    end

    return {
        status = statusCode,
        message = message,
        code = responseData and responseData.code or nil
    }
end

function ServiceClient.request(method, path, body, callback)
    if type(callback) ~= "function" then
        error("Для ServiceClient потрібно передати callback")
    end

    if not resourceRuntime.isActive() then return end

    if baseAddress == "" then
        callback(nil, { message = "Не налаштовано Service__BaseAddress" })
        return
    end

    if accessToken == "" then
        callback(nil, { message = "Не налаштовано Service__AccessToken" })
        return
    end

    local requestBody = nil
    if body ~= nil then
        local ok, encoded = pcall(json.encode, body)
        if not ok then
            callback(nil, { message = "Не вдалося закодувати тіло запиту до Service" })
            return
        end

        requestBody = encoded
    end

    local url = baseAddress:gsub("/+$", "") .. normalizePath(path)
    local headers = {
        ["Authorization"] = "Bearer " .. accessToken,
        ["Content-Type"] = "application/json",
        ["Accept"] = "application/json"
    }

    local requestGeneration = resourceRuntime.captureGeneration()
    local completed = false
    local function complete(...)
        if completed then return end
        completed = true
        if not resourceRuntime.isCurrent(requestGeneration) then return end
        callback(...)
    end

    Citizen.SetTimeout(requestTimeoutMilliseconds, function()
        complete(nil, {
            message = "Перевищено час очікування відповіді Service"
        })
    end)

    local started, startError = pcall(PerformHttpRequest, url, function(statusCode, responseBody, _, errorData)
        if not resourceRuntime.isCurrent(requestGeneration) then
            completed = true
            return
        end
        if type(statusCode) ~= "number" then
            complete(nil, { message = "Service не повернув коректний HTTP-статус" })
            return
        end
        if statusCode < 200 or statusCode >= 300 then
            complete(nil, buildError(statusCode, errorData, responseBody))
            return
        end

        -- 204 для poll означає відсутність нових даних.
        if statusCode == 204 and (responseBody == nil or responseBody == "") then
            complete({}, nil, statusCode)
            return
        end

        local decoded, decodeError = decodeResponse(responseBody)
        if decodeError ~= nil then
            complete(nil, {
                status = statusCode,
                message = decodeError
            })
            return
        end

        complete(decoded, nil, statusCode)
    end, method or "GET", requestBody, headers)

    if not started then
        complete(nil, { message = "Не вдалося запустити HTTP-запит до Service: " .. tostring(startError) })
    end
end

function ServiceClient.get(path, callback)
    ServiceClient.request("GET", path, nil, callback)
end

function ServiceClient.post(path, body, callback)
    ServiceClient.request("POST", path, body, callback)
end

function ServiceClient.put(path, body, callback)
    ServiceClient.request("PUT", path, body, callback)
end
