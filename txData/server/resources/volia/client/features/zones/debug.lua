local definitions, drawing = nil, false
RegisterNetEvent('volia:zones:debug', function(value)
	if source ~= 65535 then return end
	if drawing then
		definitions = nil
		Volia.UI.send({type='ui:notification',payload={type='info',title='Оператор',message='Відображення меж зон вимкнено.'}})
		return
	end
	if type(value) ~= 'table' then return end
	definitions, drawing = value, true
	Volia.UI.send({type='ui:notification',payload={type='info',title='Оператор',message='Відображення меж зон увімкнено. Зелені й жовті контури показано у світі.'}})
	CreateThread(function()
		while definitions ~= nil do
			local position = GetEntityCoords(PlayerPedId())
			for _, zone in ipairs(definitions) do
				local points = zone.points
				local minZ, maxZ = Volia.World.Zones.heightBounds(zone)
				if type(points) == 'table' and #points >= 4 and minZ ~= nil then
					local green = zone.type == 'green'
					for i, point in ipairs(points) do
						local nextPoint = points[i % #points + 1]
						if (position.x-point.x)^2 + (position.y-point.y)^2 < 1000000 then
							local red, blue = green and 30 or 240, 70
							local colorGreen = green and 200 or 170
							DrawLine(point.x,point.y,minZ,nextPoint.x,nextPoint.y,minZ,red,colorGreen,blue,220)
							DrawLine(point.x,point.y,maxZ,nextPoint.x,nextPoint.y,maxZ,red,colorGreen,blue,220)
							DrawLine(point.x,point.y,minZ,point.x,point.y,maxZ,red,colorGreen,blue,220)
						end
					end
				end
			end
			Wait(0)
		end
		drawing = false
	end)
end)
AddEventHandler('onClientResourceStop', function(resourceName)
	if resourceName == GetCurrentResourceName() then definitions = nil end
end)
