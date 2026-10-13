local Response = {}
local ServiceClient = Volia.ServiceClient

---@class ServiceProblemDetails
---@field type string|nil
---@field title string|nil
---@field status number|nil
---@field detail string|nil
---@field instance string|nil
---@field code string|nil
---@field traceId string|nil

---@param body string|nil
---@return table|nil
local function decodeObject(body)
	if body == nil or body == '' then
		return nil
	end

	local ok, value = pcall(json.decode, body)

	if not ok or type(value) ~= 'table' then
		return nil
	end

	return value
end

---@param value any
---@return string|nil
local function readString(value)
	if type(value) ~= 'string' or value == '' then
		return nil
	end

	return value
end

---@param status number
---@param body string|nil
---@param transportError string|nil
---@return any, ServiceError|nil
function Response.parse(status, body, transportError)
	local responseStatus = tonumber(status)
	local responseBody = body
	if transportError ~= nil and transportError ~= '' then
		local transportResponse = decodeObject(transportError)
		local transportStatus = transportResponse ~= nil
			and tonumber(transportResponse.status)
			or nil
		if responseStatus == nil or responseStatus <= 0 then
			if transportStatus ~= nil and transportStatus > 0 then
				responseStatus = transportStatus
				responseBody = transportError
				transportError = nil
			end
		elseif responseStatus >= 400 and (responseBody == nil or responseBody == '') then
			responseBody = transportError
			transportError = nil
		end
	end

	if transportError ~= nil and transportError ~= '' then
		return nil, ServiceClient.Core.Errors.create(
			'transport_error',
			'Не вдалося отримати відповідь від сервісу.',
			responseStatus,
			{
				transportError = transportError,
			})
	end

	if responseStatus == nil or responseStatus <= 0 then
		return nil, ServiceClient.Core.Errors.create(
			'transport_error',
			'Не вдалося отримати відповідь від сервісу.',
			nil,
			nil)
	end

	if responseStatus >= 200 and responseStatus < 300 then
		if responseBody == nil or responseBody == '' then
			return nil, nil
		end

		local ok, value = pcall(json.decode, responseBody)

		if not ok then
			return nil, ServiceClient.Core.Errors.create(
				'invalid_response',
				'Сервіс повернув некоректну JSON-відповідь.',
				nil,
				nil)
		end

		return value, nil
	end

	---@type ServiceProblemDetails|nil
	local details = decodeObject(responseBody)
	local code = 'http_' .. tostring(responseStatus)
	local message = 'Сервіс повернув помилку HTTP ' .. tostring(responseStatus) .. '.'

	if details ~= nil then
		code = readString(details.code) or code
		message = readString(details.title) or readString(details.detail) or message
	end

	return nil, ServiceClient.Core.Errors.create(code, message, responseStatus, details)
end

ServiceClient.Core.Response = Response
