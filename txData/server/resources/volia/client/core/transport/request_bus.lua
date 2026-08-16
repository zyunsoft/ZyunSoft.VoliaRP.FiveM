VoliaRequestBus = {}

local nextRequestId = 0

local function createRequestId()
    nextRequestId = nextRequestId + 1
    return ("%s:%s"):format(GetGameTimer(), nextRequestId)
end

function VoliaRequestBus.send(action, payload)
	local request = {
			id = createRequestId(),
			action = action,
			payload = payload
		}
	if not VoliaContracts.isClientRequest(request) then return false end
	TriggerServerEvent("volia:request", request)
	return true
end

RegisterNUICallback("volia:request", function(request, callback)
	if type(request) ~= "table" or type(request.action) ~= "string" then
		callback({
			accepted = false,
			message = "Некоректний запит NUI"
		})
		return
	end

		local accepted = VoliaRequestBus.send(request.action, request.payload)
	    callback({
	        accepted = accepted,
	        message = accepted and nil or "Некоректні параметри запиту"
	    })
end)

RegisterNUICallback("volia:uiReady", function(_, callback)
	callback({ accepted = true })
	TriggerEvent("volia:ui:ready")
end)

RegisterNUICallback("volia:character:camera", function(data, callback)
	if type(data) == "table" then
		VoliaCharacterPreview.adjustCamera(
			data.yawDelta,
			data.distanceDelta,
			data.pitchDelta)
	end
	callback({ accepted = true })
end)

RegisterNUICallback("volia:character:preview", function(data, callback)
    if VoliaCharacterPreview.acceptsUpdates()
        and type(data) == "table" and type(data.data) == "table"
        and type(data.revision) == "number" then
        VoliaCharacterPreview.update(data.data, data.revision)
    end
    callback({ accepted = true })
end)

RegisterNetEvent("volia:request:response", function(result)
	SendNUIMessage({
		action = "requestResult",
		result = result
	})
end)
