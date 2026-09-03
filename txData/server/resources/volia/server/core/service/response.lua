local Response = {}
local ServiceClient = Volia.ServiceClient

local function decode(body)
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

---@param status number
---@param body string|nil
---@param transportError string|nil
---@return any, ServiceError|nil
function Response.parse(status, body, transportError)
	if transportError ~= nil and transportError ~= '' then
		return nil, ServiceClient.Core.Errors.create(
			'transport_error',
			transportError,
			nil,
			nil)
	end

	if status == nil or status <= 0 then
		return nil, ServiceClient.Core.Errors.create(
			'transport_error',
			'Не вдалося отримати відповідь від сервісу.',
			nil,
			nil)
	end

	if status >= 200 and status < 300 then
		return decode(body)
	end

	local details = nil
	local decoded = nil

	if body ~= nil and body ~= '' then
		local ok, value = pcall(json.decode, body)

		if ok and type(value) == 'table' then
			decoded = value
			details = value
		end
	end

	local code = 'http_' .. tostring(status)
	local message = 'Сервіс повернув помилку HTTP ' .. tostring(status) .. '.'

	if decoded ~= nil then
		code = decoded.code or code
		message = decoded.detail or decoded.title or message
	elseif body ~= nil and body ~= '' then
		message = body
	end

	return nil, ServiceClient.Core.Errors.create(code, message, status, details)
end

ServiceClient.Core.Response = Response
