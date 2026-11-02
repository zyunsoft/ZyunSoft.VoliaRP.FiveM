local PlayerConnection = Volia.ServiceClient.Server.PlayerConnection
local Selection = Volia.Player.CharacterSelection

AddEventHandler('playerJoining', function(oldPlayerSource)
	local playerSource = source
	if not PlayerConnection.bind(playerSource, oldPlayerSource) then
		return DropPlayer(
			playerSource,
			'Не вдалося підготувати ігрову сесію. Спробуйте підключитися повторно.'
		)
	end

	local connection = PlayerConnection.get(playerSource)
	if connection == nil then
		Volia.Logger.error(
			('Втрачено контекст підключення гравця %s після прив’язки сесії.'):format(
				tostring(playerSource)
			)
		)
		return DropPlayer(
			playerSource,
			'Не вдалося завантажити персонажа. Спробуйте підключитися повторно.'
		)
	end
	Volia.Player.CharacterStatePersistence.restoreConnection(connection)
	if not Selection.open(playerSource) then
		return DropPlayer(
			playerSource,
			'Не вдалося завантажити персонажа. Спробуйте підключитися повторно.'
		)
	end
end)

AddEventHandler('onResourceStart', function(resourceName)
	if resourceName ~= GetCurrentResourceName() then
		return
	end

	for _, playerSource in ipairs(GetPlayers()) do
		local normalizedPlayerSource = tonumber(playerSource)
		if normalizedPlayerSource ~= nil then
			if not Selection.reset(normalizedPlayerSource) then
				Volia.Logger.error(
					('Не вдалося скинути стан вибору персонажа гравця %s після перезапуску ресурсу.'):format(
						tostring(normalizedPlayerSource)
					)
				)
			else
				PlayerConnection.refresh(normalizedPlayerSource, function(success,error)
					if error and error.code=='user_already_connected' then
						DropPlayer(normalizedPlayerSource,error.message)
						return
					end
					local connection = success and PlayerConnection.get(normalizedPlayerSource) or nil
					if connection ~= nil then
						Volia.Player.CharacterStatePersistence.restoreConnection(connection)
						if not Selection.refresh(normalizedPlayerSource) then connection = nil end
					end
					if connection == nil then
						Volia.Logger.error(
							('Не вдалося повернути гравця %s до вибору персонажа після перезапуску ресурсу.'):format(
								tostring(normalizedPlayerSource)
							)
						)
					end
				end)
			end
		end
	end
end)
