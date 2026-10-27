local pending = false
local generation = 0
local control = Volia.Vehicle.Controls.cinematicSlowmo
local function yes(value) return value == true or value == 1 end
local function playLockSound(vehicle, locked)
	PlaySoundFromEntity(-1, locked and 'REMOTE_CONTROL_CLOSE' or 'REMOTE_CONTROL_OPEN', vehicle, 'PI_MENU_SOUNDS', true, 0)
end
CreateThread(function()
	while true do
		if Volia.UI.isScreenActive('game') and Volia.UI.isGameplayInputAvailable() then
			local ped = PlayerPedId()
			local vehicle = GetVehiclePedIsIn(ped, false)
			local passenger = false
			if vehicle ~= 0 and GetPedInVehicleSeat(vehicle, -1) ~= ped then
				-- Замками з салону керує лише водій.
				DisableControlAction(0, control, true)
				vehicle, passenger = 0, true
			elseif vehicle == 0 then
				local target = Volia.Targeting.getTarget()
				vehicle = target and target.providerId == 'vehicle' and target.entity or 0
			end
			if vehicle ~= 0 and DoesEntityExist(vehicle) then
				DisableControlAction(0, control, true)
				local pressed = yes(IsDisabledControlJustPressed(0, control))
				if pressed and pending then Volia.Cooldowns.checkAction(Volia.Vehicle.actionCooldownKey) end
				if pressed and not pending and Volia.Cooldowns.tryAction(Volia.Vehicle.actionCooldownKey, Volia.Vehicle.actionCooldownMilliseconds) then
					local networkId = NetworkGetNetworkIdFromEntity(vehicle)
					if networkId and networkId ~= 0 then
						pending = true
						generation = generation + 1
						local version = generation
						local timeout = SetTimeout(10000, function()
							if version == generation and pending then
								pending = false; generation = generation + 1
								Volia.UI.send({type='ui:notification',payload={type='error',title='Транспорт',message='Сервер не підтвердив зміну замків.'}})
							end
						end)
						Volia.UI.requestServer('vehicle-locks-toggle', {networkId=networkId}, function(result)
							if version ~= generation or not pending then return end
							ClearTimeout(timeout); pending = false
							if type(result)=='table' and result.cooldown then Volia.Cooldowns.notifyBlocked(); return end
							if type(result) ~= 'table' or not result.ok then
								Volia.UI.send({type='ui:notification',payload={type='error',title='Транспорт',message=type(result)=='table' and result.error or 'Не вдалося змінити замки.'}})
							elseif result.allowed == true and type(result.locked) == 'boolean' and DoesEntityExist(vehicle)
								and NetworkGetNetworkIdFromEntity(vehicle) == networkId then
								playLockSound(vehicle, result.locked)
							end
						end)
					end
				end
				Wait(0)
			else Wait(passenger and 0 or 100) end
		else Wait(250) end
	end
end)
