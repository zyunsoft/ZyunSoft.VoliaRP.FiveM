local Service = Volia.ServiceClient
local Synchronization = {}
Service.Core.Synchronization = Synchronization

-- Shared lifecycle for an initial snapshot followed by service update events.
-- Features own extraction, validation and publication of their domain state.
function Synchronization.register(options)
	local receivedEvent, pending, stopped = false, false, false
	local lastFailure
	local retryDelay = 5000
	local request
	local function apply(value)
		local success, applied, message = pcall(options.apply, value)
		if not success then
			return false, tostring(applied)
		end
		return applied, message
	end
	local function fail(message)
		if message ~= lastFailure then
			lastFailure = message
			Volia.Logger.error(('Не вдалося синхронізувати %s: %s'):format(options.description, message))
		end
	end
	Service.Server.Events.register(options.eventType, function(event, done)
		local payload = type(event) == 'table' and event.payload or nil
		local data = type(payload) == 'table' and payload[options.payloadField] or nil
		local applied, message = apply(data)
		if not applied then
			return done(
				Service.Core.Errors.create(options.errorCode, message or 'Некоректна відповідь сервісу.', nil, nil)
			)
		end
		receivedEvent = true
		done(nil)
	end)
	request = function()
		if stopped or receivedEvent or pending then
			return
		end
		pending = true
		Service.Core.Client.execute(
			{ scope = 'server', operation = options.operation, path = options.path, method = 'GET' },
			function(data, error)
				pending = false
				if stopped or receivedEvent then
					return
				end
				local applied, message = false, nil
				if error == nil then
					applied, message = apply(data)
				end
				if error ~= nil or not applied then
					fail(error ~= nil and tostring(error.message) or tostring(message or 'Некоректна відповідь сервісу.'))
					SetTimeout(retryDelay, request)
					retryDelay = math.min(retryDelay * 2, 30000)
				else
					lastFailure = nil
					retryDelay = 5000
				end
			end
		)
	end
	CreateThread(function()
		Wait(1000)
		request()
	end)
	AddEventHandler('onResourceStop', function(resource)
		if resource == GetCurrentResourceName() then
			stopped = true
		end
	end)
end
