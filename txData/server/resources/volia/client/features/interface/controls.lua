local disabledControls = {
	weaponWheel = {
	control = 37,
	groups = { 0, 2 },
	},
}

local hiddenHudComponents = {
	weaponWheel = 18,
	weaponWheelStats = 19,
}

CreateThread(function()
	while true do
		Wait(0)

		for _, definition in pairs(disabledControls) do
			for _, group in ipairs(definition.groups) do
				DisableControlAction(group, definition.control, true)
			end
		end

		for _, component in pairs(hiddenHudComponents) do
			HideHudComponentThisFrame(component)
		end
	end
end)
