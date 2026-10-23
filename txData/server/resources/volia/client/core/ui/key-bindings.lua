local blockedControls = {}
for _, binding in ipairs(Volia.UI.Contracts.keyBindings) do
	RegisterCommand(binding.command, function()
		if binding.overlay ~= nil and Volia.UI.isScreenActive(binding.screen) then
			Volia.UI.toggleOverlay(binding.overlay)
		elseif binding.event ~= nil and Volia.UI.isGameplayInputAvailable() then
			TriggerEvent(binding.event)
		end
	end, false)
	RegisterKeyMapping(binding.command, binding.label, 'keyboard', binding.key)

	if type(binding.blockedControl) == 'number' then
		blockedControls[binding.blockedControl] = true
	end
end

if next(blockedControls) ~= nil then
	CreateThread(function()
		while true do
			if Volia.UI.isGameplayInputAvailable() then
				for control in pairs(blockedControls) do
					DisableControlAction(0, control, true)
				end
				Wait(0)
			else
				Wait(250)
			end
		end
	end)
end
