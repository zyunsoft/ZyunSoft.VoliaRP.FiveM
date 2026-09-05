local playerClientReadyEvent = 'volia:player:client-ready'
local playerReadyRequestEvent = 'volia:player:ready-request'
local readySignalInProgress = false

local function signalReady()
	if readySignalInProgress then
		return
	end

	readySignalInProgress = true
	CreateThread(function()
		while not NetworkIsPlayerActive(PlayerId()) do
			Wait(0)
		end

		TriggerServerEvent(playerClientReadyEvent)
		readySignalInProgress = false
	end)
end

RegisterNetEvent(playerReadyRequestEvent)
AddEventHandler(playerReadyRequestEvent, signalReady)

AddEventHandler('onClientResourceStart', function(resourceName)
	if resourceName ~= GetCurrentResourceName() then
		return
	end

	signalReady()
end)
