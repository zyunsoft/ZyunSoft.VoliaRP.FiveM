local ServiceClient = Volia.ServiceClient
local Events = ServiceClient.Server.Events

---@param eventId string
---@param callback fun(response: nil, error: ServiceError|nil)|nil
function Events.acknowledge(eventId, callback)
	return ServiceClient.Core.Client.execute({
		scope = 'server',
		operation = 'server.events.acknowledge',
		path = '/api/fivem/server/events/ack',
		method = 'POST',
		body = {
			eventId = eventId,
		},
	}, callback)
end
