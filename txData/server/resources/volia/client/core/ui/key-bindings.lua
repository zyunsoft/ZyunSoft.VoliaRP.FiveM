for _, binding in ipairs(Volia.UI.Contracts.keyBindings) do
	RegisterCommand(binding.command, function()
		if Volia.UI.isScreenActive(binding.screen) then
			Volia.UI.toggleOverlay(binding.overlay)
		end
	end, false)
	RegisterKeyMapping(binding.command, binding.label, 'keyboard', binding.key)
end
