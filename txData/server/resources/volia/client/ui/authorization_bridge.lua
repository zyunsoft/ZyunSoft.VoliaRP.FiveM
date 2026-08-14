-- Передає NUI стан flow і команди керування локальними session credentials.

local function publish(action, data)
    SendNUIMessage({
        action = action,
        data = data
    })
end

RegisterNetEvent("volia:authorization:flowStarted", function(flow)
    publish("authorizationFlowStarted", flow)
end)

RegisterNetEvent("volia:authorization:twoFactorRequired", function(challenge)
    publish("authorizationTwoFactorRequired", challenge)
end)

RegisterNetEvent("volia:authorization:terminated", function()
    VoliaClientAuthorizationBootstrap.clear()
    publish("authorizationSessionCleared")
end)

RegisterNetEvent("volia:authorization:sessionCleared", function()
    VoliaClientAuthorizationBootstrap.clear()
    VoliaClientAuthorizationSessionStore.clear()
    publish("authorizationSessionCleared")
end)

RegisterNetEvent("volia:authorization:sessionEstablished", function(session)
    VoliaClientAuthorizationSessionStore.save(session)
end)

RegisterNetEvent("volia:authorization:failed", function(result)
    publish("authorizationFailed", result)
end)
