local blockedControls = {}
local interactionControls = {}
local heldControls = {}
local function yes(value) return value == true or value == 1 end
for _, binding in ipairs(Volia.UI.Contracts.keyBindings) do
	if type(binding.control) == 'number' then
		interactionControls[#interactionControls + 1] = binding
	else
		local command = binding.releaseEvent and ('+' .. binding.command) or binding.command
		RegisterCommand(command, function()
			if not Volia.UI.isScreenActive(binding.screen) then return end
			if binding.overlay ~= nil then
				Volia.UI.toggleOverlay(binding.overlay)
			elseif binding.event ~= nil and Volia.UI.isGameplayInputAvailable() then
				TriggerEvent(binding.event)
			end
		end, false)
		if binding.releaseEvent then
			-- A release must reach its owner even if focus or the screen changed while held.
			RegisterCommand('-' .. binding.command, function() TriggerEvent(binding.releaseEvent) end, false)
		end
		RegisterKeyMapping(command, binding.label, 'keyboard', binding.key)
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
				local eligible = Volia.UI.isScreenActive(binding.screen)
				if eligible and binding.onFoot then
					local ped = PlayerPedId()
					eligible = not yes(IsPedInAnyVehicle(ped, true)) and not yes(IsPedGettingIntoAVehicle(ped))
				end
				if eligible then
					screenActive = true
					DisableControlAction(0, binding.control, true)
					local activated
					if binding.trigger == 'pressed' then
						activated = IsDisabledControlJustPressed(0, binding.control)
					else
						activated = IsDisabledControlJustReleased(0, binding.control)
					end
					if yes(activated) and not Volia.UI.isGameplayControlConsumed(binding.control) then
						if binding.releaseEvent and Volia.UI.isGameplayInputAvailable() then heldControls[binding] = true end
						if binding.overlay ~= nil then
							Volia.UI.toggleOverlay(binding.overlay)
						elseif binding.event ~= nil and Volia.UI.isGameplayInputAvailable() then
							TriggerEvent(binding.event)
						end
					end
					if heldControls[binding] and IsDisabledControlJustReleased(0, binding.control) then
						heldControls[binding] = nil
						TriggerEvent(binding.releaseEvent)
					end
				elseif heldControls[binding] then
					heldControls[binding] = nil
					TriggerEvent(binding.releaseEvent)
				end
			end
			Wait(screenActive and 0 or 250)
		end
	end)
end
