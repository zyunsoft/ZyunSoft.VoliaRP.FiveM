local pending = false
local generation = 0
local control = Volia.Vehicle.Controls.cinematicSlowmo
local function yes(value) return value == true or value == 1 end
CreateThread(function()
	while true do
		if Volia.UI.isScreenActive('game') and Volia.UI.isGameplayInputAvailable() then
			local ped = PlayerPedId()
			local vehicle = GetVehiclePedIsIn(ped, false)
			if vehicle == 0 then
				local target = Volia.Targeting.getTarget()
				vehicle = target and target.providerId == 'vehicle' and target.entity or 0
			end
			if vehicle ~= 0 and DoesEntityExist(vehicle) then
				DisableControlAction(0, control, true)
				if not pending and yes(IsDisabledControlJustPressed(0, control)) and Volia.Cooldowns.tryAction(Volia.Vehicle.actionCooldownKey, Volia.Vehicle.actionCooldownMilliseconds) then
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
							if version ~= generation then return end
							ClearTimeout(timeout); pending = false
							if type(result)=='table' and result.cooldown then Volia.Cooldowns.notifyBlocked(); return end
							if type(result) ~= 'table' or not result.ok then
								Volia.UI.send({type='ui:notification',payload={type='error',title='Транспорт',message=type(result)=='table' and result.error or 'Не вдалося змінити замки.'}})
							end
						end)
					end
				end
				Wait(0)
			else Wait(100) end
		else Wait(250) end
	end
end)
