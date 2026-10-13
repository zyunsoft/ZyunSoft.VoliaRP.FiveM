-- Тимчасово вимикає вибір зброї в транспорті, поки гра не вимикає ці контролі автоматично.
CreateThread(function()
	while true do
		Wait(0)

		if IsPedInAnyVehicle(PlayerPedId(), false) then
			DisableControlAction(0, 37, true)
			DisableControlAction(0, 99, true)
			DisableControlAction(0, 100, true)
		end
	end
end)
