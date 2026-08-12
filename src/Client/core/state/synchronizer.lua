-- Приймає server state і передає оновлення до client state та NUI.

VoliaClientStateSynchronizer = {}

RegisterNetEvent("volia:state:snapshot", function(snapshot)
    if VoliaClientState.replace(snapshot) then
        VoliaUiStateBridge.publishState(VoliaClientState.getSnapshot())
    end

    local appliedState = VoliaClientState.getSnapshot()
    if appliedState ~= nil then
        TriggerServerEvent("volia:state:applied", appliedState.revision)
    end
end)

RegisterNetEvent("volia:player-state:snapshot", function(snapshot)
	if VoliaClientPlayerState.replace(snapshot) then
		local appliedState = VoliaClientPlayerState.getSnapshot()
		VoliaUiStateBridge.publishPlayerState(appliedState)
		VoliaPlayerGuard.onStateChanged(appliedState)
		VoliaClientAuthorizationBootstrap.onPlayerStateChanged(appliedState)
	end
end)
