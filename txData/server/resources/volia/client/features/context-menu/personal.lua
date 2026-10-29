-- This feature owns the on-foot policy. Registry, focus and controls remain central.
local function yes(value) return value == true or value == 1 end
local binding
for _, item in ipairs(Volia.UI.Contracts.keyBindings) do
	if item.event == 'volia:context-menu:personal:toggle' then binding = item; break end
end
Volia.ContextMenus.register('personal', {
	control = binding.control,
	canOpen = function(alreadyOpen)
		local ped = PlayerPedId()
		return (alreadyOpen or Volia.UI.isGameplayInputAvailable())
			and yes(DoesEntityExist(ped)) and not yes(IsEntityDead(ped))
			and not yes(IsPedInAnyVehicle(ped, true)) and not yes(IsPlayerSwitchInProgress())
	end,
})
AddEventHandler('volia:context-menu:personal:toggle', function() Volia.ContextMenus.toggle(yes(IsPedInAnyVehicle(PlayerPedId(), true)) and 'vehicle-interior' or 'personal') end)
