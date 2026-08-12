-- Єдиний транспорт запитів між клієнтом, NUI і сервером.

VoliaRequestBus = {}

local nextRequestId = 0

local function createRequestId()
    nextRequestId = nextRequestId + 1
    return ("%s:%s"):format(GetGameTimer(), nextRequestId)
end

function VoliaRequestBus.send(action, payload)
	TriggerServerEvent("volia:request", {
		id = createRequestId(),
		action = action,
		payload = payload
	})
end

RegisterNUICallback("volia:request", function(request, callback)
	if type(request) ~= "table" or type(request.action) ~= "string" then
		callback({
			accepted = false,
			message = "Некоректний запит NUI"
		})
		return
	end

	VoliaRequestBus.send(request.action, request.payload)
    callback({
        accepted = true
    })
end)

RegisterNetEvent("volia:request:response", function(result)
	SendNUIMessage({
		action = "requestResult",
		result = result
	})
end)
