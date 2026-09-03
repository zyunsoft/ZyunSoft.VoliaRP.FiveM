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

ServiceClient.Core.Errors = Errors
