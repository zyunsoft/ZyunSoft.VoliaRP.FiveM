local Reticles = Volia.Reticles
local stopped = false
local function refresh(force)
	local ped = PlayerPedId()
	Reticles.update({
		available = not stopped and Volia.UI.isScreenActive('game') and Volia.UI.isGameplayHudVisible()
			and Volia.UI.isGameplayInputAvailable() and not IsPauseMenuActive() and not IsEntityDead(ped)
			and not IsPlayerSwitchInProgress(),
		target = Volia.Targeting.getTarget(),
		aiming = IsPlayerFreeAiming(PlayerId()) or IsAimCamActive(),
		inVehicle = IsPedInAnyVehicle(ped, false),
		playerPed = ped,
	}, force)
end

-- Presentation transport belongs to the controller, not the selection registry.
AddEventHandler('volia:reticles:changed', function(state)
	Volia.UI.send({ type = 'ui:reticle', payload = state })
end)
Volia.UI.callback('reticle-state', function(_, done)
	done({ ok = true, reticle = Reticles.getState() })
end)

AddEventHandler('volia:targeting:changed', function() refresh() end)
AddEventHandler('volia:ui:gameplay-hud-visible', function() refresh() end)
AddEventHandler('volia:ui:ready', function() refresh(true) end)
AddEventHandler('onClientResourceStop', function(resourceName)
	if resourceName ~= GetCurrentResourceName() then return end
	stopped = true
	Reticles.update({ available = false }, true)
end)
CreateThread(function()
	while not stopped do refresh(); Wait(50) end
end)
