local ServiceClient = Volia.ServiceClient
local Events = ServiceClient.Server.Events

---@class PollEventsRequest
---@field take integer|nil
---@field leaseSeconds integer|nil

---@class Event
---@field id string
---@field sequence integer
---@field type string
---@field payload any
---@field context table|nil
---@field createdAt string
---@field leaseUntil string|nil
---@field attemptCount integer

---@class PollEventsResponse
---@field events Event[]

---@param request PollEventsRequest
---@param callback fun(response: PollEventsResponse|nil, error: ServiceError|nil)|nil
function Events.poll(request, callback)
	return ServiceClient.Core.Client.execute({
		scope = 'server',
		operation = 'server.events.poll',
		path = '/api/fivem/server/events/poll',
		method = 'POST',
		body = request,
	}, callback)
end
