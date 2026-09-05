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
	if transportError ~= nil and transportError ~= '' then
		return nil, ServiceClient.Core.Errors.create(
			'transport_error',
			'Не вдалося отримати відповідь від сервісу.',
			nil,
			{
				transportError = transportError,
			})
	end

	if status == nil or status <= 0 then
		return nil, ServiceClient.Core.Errors.create(
			'transport_error',
			'Не вдалося отримати відповідь від сервісу.',
			nil,
			{
				transportError = transportError,
			})
	end

	if status >= 200 and status < 300 then
		if body == nil or body == '' then
			return nil, nil
		end

		local ok, value = pcall(json.decode, body)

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
	local details = decodeObject(body)
	local code = 'http_' .. tostring(status)
	local message = 'Сервіс повернув помилку HTTP ' .. tostring(status) .. '.'

	if details ~= nil then
		code = readString(details.code) or code
		message = readString(details.title) or readString(details.detail) or message
	end

	return nil, ServiceClient.Core.Errors.create(code, message, status, details)
end

ServiceClient.Core.Response = Response
