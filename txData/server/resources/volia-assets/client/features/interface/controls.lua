-- Вимикає непотрібні елементи ігрового інтерфейсу та керування.
local vehicleWeaponSelectionControls = {
	14, 15, 16, 17, 37, -- Колесо зброї, прокручування та Tab.
	99, 100, 115, 116, -- Перемикання зброї наземного й повітряного транспорту.
	157, 158, 159, 160, 161, 162, 163, 164, 165, -- Прямий вибір категорії зброї.
}

CreateThread(function()
	DisplayHud(false)

	while true do
		Wait(0)

		if IsPedInAnyVehicle(PlayerPedId(), false) then
			for _, control in ipairs(vehicleWeaponSelectionControls) do
				DisableControlAction(0, control, true)
			end
			HudWeaponWheelIgnoreSelection()
		end
	end
end)

AddEventHandler('playerSpawned', function()
	DisplayHud(false)
end)
