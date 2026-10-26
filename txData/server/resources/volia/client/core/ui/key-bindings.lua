local blockedControls = {}
local interactionControls = {}
for _, binding in ipairs(Volia.UI.Contracts.keyBindings) do
	if type(binding.control) == 'number' then
		interactionControls[#interactionControls + 1] = binding
	else
		RegisterCommand(binding.command, function()
			if binding.overlay ~= nil and Volia.UI.isScreenActive(binding.screen) then
				Volia.UI.toggleOverlay(binding.overlay)
			elseif binding.event ~= nil and Volia.UI.isGameplayInputAvailable() then
				TriggerEvent(binding.event)
			end
		end, false)
		RegisterKeyMapping(binding.command, binding.label, 'keyboard', binding.key)
	end

	if type(binding.blockedControl) == 'number' then
		blockedControls[binding.blockedControl] = true
	end
end

if next(blockedControls) ~= nil or #interactionControls > 0 then
	CreateThread(function()
		while true do
			if Volia.UI.isGameplayInputAvailable() then
				for control in pairs(blockedControls) do
					DisableControlAction(0, control, true)
				end
			end
			local screenActive = false
			for _, binding in ipairs(interactionControls) do
				if Volia.UI.isScreenActive(binding.screen) then
					screenActive = true
					DisableControlAction(0, binding.control, true)
					if IsDisabledControlJustReleased(0, binding.control) then
						if binding.overlay ~= nil then
							Volia.UI.toggleOverlay(binding.overlay)
						elseif binding.event ~= nil and Volia.UI.isGameplayInputAvailable() then
							TriggerEvent(binding.event)
						end
					end
				end
			end
			Wait(screenActive and 0 or 250)
		end
	end)
end
