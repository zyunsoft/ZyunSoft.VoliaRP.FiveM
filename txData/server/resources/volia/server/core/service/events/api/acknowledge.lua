local ServiceClient = Volia.ServiceClient
local ServiceEvents = ServiceClient.Server.ServiceEvents

---@param eventId string
---@param callback fun(response: nil, error: ServiceError|nil)|nil
function ServiceEvents.acknowledge(eventId, callback)
	return ServiceClient.Core.Client.execute({
		scope = 'server',
		operation = 'server.serviceEvents.acknowledge',
		path = '/api/server/service-events/ack',
		method = 'POST',
		body = {
			eventId = eventId,
		},
	}, callback)
end
