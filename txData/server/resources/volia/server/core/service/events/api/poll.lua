local ServiceClient = Volia.ServiceClient
local ServiceEvents = ServiceClient.Server.ServiceEvents

---@class PollServiceEventsRequest
---@field take integer|nil
---@field leaseSeconds integer|nil

---@class ServiceEvent
---@field id string
---@field sequence integer
---@field type string
---@field payload any
---@field context table|nil
---@field createdAt string
---@field leaseUntil string|nil
---@field attemptCount integer

---@class PollServiceEventsResponse
---@field events ServiceEvent[]

---@param request PollServiceEventsRequest
---@param callback fun(response: PollServiceEventsResponse|nil, error: ServiceError|nil)|nil
function ServiceEvents.poll(request, callback)
	return ServiceClient.Core.Client.execute({
		scope = 'server',
		operation = 'server.serviceEvents.poll',
		path = '/api/server/service-events/poll',
		method = 'POST',
		body = request,
	}, callback)
end
