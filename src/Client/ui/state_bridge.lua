-- Міст між client state і NUI.

VoliaUiStateBridge = {}

function VoliaUiStateBridge.publishState(state)
    SendNUIMessage({
        action = "stateChanged",
        state = state
    })
end

function VoliaUiStateBridge.publishPlayerState(state)
	SendNUIMessage({
		action = "playerStateChanged",
		state = state
	})
end
