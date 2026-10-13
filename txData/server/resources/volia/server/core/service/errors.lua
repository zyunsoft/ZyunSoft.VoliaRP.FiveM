local Errors = {}
local ServiceClient = Volia.ServiceClient

---@class ServiceError
---@field code string
---@field message string
---@field status number|nil
---@field details table|nil

---@param code string
---@param message string
---@param status number|nil
---@param details table|nil
---@return ServiceError
function Errors.create(code, message, status, details)
	return {
		code = code,
		message = message,
		status = status,
		details = details,
	}
end

---@param error ServiceError
---@return string
function Errors.describe(error)
	local details = error.details
	local transportError = type(details) == 'table' and details.transportError or nil
	if type(transportError) == 'string' and transportError ~= '' then
		return tostring(error.message) .. ' (' .. transportError .. ')'
	end
	local traceId = type(details) == 'table' and details.traceId or nil
	if type(traceId) == 'string' and traceId ~= '' then
		return tostring(error.message) .. ' (traceId: ' .. traceId .. ')'
	end
	return tostring(error.message)
end

ServiceClient.Core.Errors = Errors
