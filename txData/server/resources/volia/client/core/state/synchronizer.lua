VoliaClientStateSynchronizer = {}

local previewRecoveryGeneration = 0

RegisterNetEvent("volia:state:snapshot", function(snapshot)
    VoliaClientState.replace(snapshot)
    local appliedState = VoliaClientState.getSnapshot()
    if appliedState ~= nil
        and VoliaContracts.isResourceState(snapshot)
        and appliedState.revision == snapshot.revision then
        VoliaUiStateBridge.publishState(appliedState)
    end

    if appliedState ~= nil then
        TriggerServerEvent("volia:state:applied", appliedState.revision)
    end
end)

RegisterNetEvent("volia:player-state:snapshot", function(snapshot)
	local accepted = VoliaClientPlayerState.replace(snapshot)
	local appliedState = VoliaClientPlayerState.getSnapshot()
	local isCurrentSnapshot = VoliaContracts.isPlayerState(snapshot)
		and appliedState ~= nil
		and appliedState.sessionGeneration == snapshot.sessionGeneration
		and appliedState.revision == snapshot.revision

	if isCurrentSnapshot then
		VoliaUiStateBridge.publishPlayerState(appliedState)
	end

	if accepted then
		TriggerEvent("volia:player-state-ready")
		VoliaPlayerGuard.onStateChanged(appliedState)
		VoliaPlayerSpawn.onStateChanged(appliedState)
		VoliaClientAuthorizationBootstrap.onPlayerStateChanged(appliedState)
		if appliedState.lifecycle ~= "authorized"
			or appliedState.authorization ~= "authorized"
			or appliedState.character == nil
			or (appliedState.character.status ~= "editing" and appliedState.character.status ~= "naming") then
			previewRecoveryGeneration = previewRecoveryGeneration + 1
			VoliaCharacterPreview.stop()
		elseif not VoliaCharacterPreview.isActive() then
			previewRecoveryGeneration = previewRecoveryGeneration + 1
			local generation = previewRecoveryGeneration
			Citizen.SetTimeout(750, function()
				if generation ~= previewRecoveryGeneration or VoliaCharacterPreview.isActive() then
					return
				end
				VoliaRequestBus.send("character.getSelection")
			end)
		end
	end

	-- Повторний ACK зупиняє resend, якщо попередній ACK загубився.
	if isCurrentSnapshot then
		TriggerServerEvent("volia:player-state:applied", appliedState.revision)
	end
end)
