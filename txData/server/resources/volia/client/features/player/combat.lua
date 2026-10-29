-- Політика бойової взаємодії належить ігровому режиму, а не формам інтерфейсу.
local loading = false

local function applyCombatPolicy()
	local enabled = not loading and Volia.UI.isScreenActive('game')
		and Volia.World.Zones.canLocalAttack()
		and (not Volia.Player.Actions or Volia.Player.Actions.allows('combat'))
	local player = PlayerId()
	local ped = PlayerPedId()
	NetworkSetFriendlyFireOption(enabled)
	SetPlayerLockon(player, enabled)
	if ped ~= 0 and DoesEntityExist(ped) then
		SetCanAttackFriendly(ped, enabled, false)
	end
end

AddEventHandler('volia:injuries:local-changed', applyCombatPolicy)
AddEventHandler('volia:ui:screen:applied', applyCombatPolicy)
AddEventHandler('volia:zones:local-changed', applyCombatPolicy)
AddEventHandler('volia:player:character:loading', function()
	loading = true
	applyCombatPolicy()
end)
AddEventHandler('volia:player:character:spawned', function()
	loading = false
	applyCombatPolicy()
end)
AddEventHandler('onClientResourceStart', function(resourceName)
	if resourceName == GetCurrentResourceName() then applyCombatPolicy() end
end)
AddEventHandler('onClientResourceStop', function(resourceName)
	if resourceName ~= GetCurrentResourceName() then return end
	loading = true
	applyCombatPolicy()
end)
