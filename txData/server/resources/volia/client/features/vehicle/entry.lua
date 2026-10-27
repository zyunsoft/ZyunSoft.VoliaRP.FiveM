local pending, authorized, generation = false, false, 0
local pressedAt, aimedVehicle
local failedEntry
local pendingVehicle
local function yes(value) return value == true or value == 1 end
local function notify(message)
	Volia.UI.send({type='ui:notification', payload={type='error', title='Транспорт', message=message}})
end
local function stopFailedEntry()
	local current = failedEntry
	if not current then return end
	failedEntry = nil
	if Volia.Vehicle.Engine then Volia.Vehicle.Engine.cancelEntry(current.vehicle) end
	if DoesEntityExist(current.vehicle) and NetworkGetNetworkIdFromEntity(current.vehicle) == current.networkId then
		if GetVehiclePedIsTryingToEnter(current.ped) == current.vehicle then ClearPedTasks(current.ped) end
		if current.changed then SetVehicleDoorsLockedForPlayer(current.vehicle, PlayerId(), false) end
	end
end
local function showFailedEntry(ped, vehicle, seat, networkId)
	stopFailedEntry()
	if Volia.Vehicle.Engine then Volia.Vehicle.Engine.cancelEntry(vehicle) end
	local wasLocked = yes(GetVehicleDoorsLockedForPlayer(vehicle, PlayerId()))
	if not wasLocked then SetVehicleDoorsLockedForPlayer(vehicle, PlayerId(), true) end
	if not yes(GetVehicleDoorsLockedForPlayer(vehicle, PlayerId())) then
		if not wasLocked then SetVehicleDoorsLockedForPlayer(vehicle, PlayerId(), false) end
		return
	end
	local current = {ped=ped, vehicle=vehicle, networkId=networkId, changed=not wasLocked}
	failedEntry = current
	authorized = true
	local ok = pcall(TaskEnterVehicle, ped, vehicle, 4000, seat, 1.0, 1, 0)
	if not ok then stopFailedEntry(); authorized = false; return end
	CreateThread(function()
		local started, startedTask = GetGameTimer(), false
		while failedEntry == current and (GetGameTimer()-started) % 4294967296 < 4000 do
			if not DoesEntityExist(vehicle) or NetworkGetNetworkIdFromEntity(vehicle) ~= networkId
				or PlayerPedId() ~= ped or not Volia.UI.isGameplayInputAvailable()
				or not yes(GetVehicleDoorsLockedForPlayer(vehicle, PlayerId())) then break end
			local trying = GetVehiclePedIsTryingToEnter(ped) == vehicle
			if trying then startedTask = true elseif startedTask then break end
			Wait(0)
		end
		if failedEntry == current then stopFailedEntry(); authorized = false end
	end)
end
local function reset()
	generation = generation + 1
	if pendingVehicle and Volia.Vehicle.Engine then Volia.Vehicle.Engine.cancelEntry(pendingVehicle) end
	pendingVehicle = nil
	pending, authorized, pressedAt, aimedVehicle = false, false, nil, nil
	stopFailedEntry()
end
AddEventHandler('volia:ui:screen:applied', function(screen)
	if not screen or screen.id ~= 'game' then reset() end
end)
AddEventHandler('onClientResourceStop', function(resource)
	if resource == GetCurrentResourceName() then reset() end
end)
CreateThread(function()
	while true do
		local active = Volia.UI.isScreenActive('game') and Volia.UI.isGameplayInputAvailable()
		local ped = PlayerPedId()
		if not active or yes(IsEntityDead(ped)) or GetVehiclePedIsIn(ped, false) ~= 0 then
			if pending or authorized or pressedAt then reset() end
			Wait(active and 50 or 250)
		else
			local now = GetGameTimer()
			local aimed = Volia.Targeting.getTarget()
			local vehicleInAim = aimed and aimed.providerId == 'vehicle' and aimed.entity or nil
			if not vehicleInAim or not DoesEntityExist(vehicleInAim) then
				-- Stop GTA from independently entering the nearest vehicle.
				DisableControlAction(0, 23, true)
			else
				local cooling = Volia.Cooldowns.remaining(Volia.Vehicle.actionCooldownKey) > 0
				if cooling then DisableControlAction(0, 23, true) end
				local pressed = cooling and yes(IsDisabledControlJustPressed(0, 23)) or yes(IsControlJustPressed(0, 23))
				if pressed then
					if cooling then
						pressedAt, aimedVehicle = nil, nil
						Volia.Cooldowns.checkAction(Volia.Vehicle.actionCooldownKey)
					else pressedAt, aimedVehicle = now, vehicleInAim end
				end
			end
			if pressedAt and (now-pressedAt) % 4294967296 > 2000 then pressedAt, aimedVehicle = nil, nil end
			local target = GetVehiclePedIsTryingToEnter(ped)
			if authorized and not failedEntry and (not target or target == 0) then authorized = false end
			if pressedAt and not pending and not authorized and target and target ~= 0 and DoesEntityExist(target) then
				if target ~= aimedVehicle then
					pressedAt, aimedVehicle = nil, nil
					ClearPedTasks(ped)
					if Volia.Vehicle.Engine then Volia.Vehicle.Engine.cancelEntry(target) end
					goto continue
				end
				local seat = GetSeatPedIsTryingToEnter(ped)
				local networkId = NetworkGetNetworkIdFromEntity(target)
				pressedAt, aimedVehicle = nil, nil
				if not Volia.Cooldowns.tryAction(Volia.Vehicle.actionCooldownKey, Volia.Vehicle.actionCooldownMilliseconds) then ClearPedTasks(ped); goto continue end
				ClearPedTasks(ped)
				if not networkId or networkId == 0 or type(seat) ~= 'number' or seat < -1 then
					notify('Транспорт недоступний для синхронізації.')
				else
					if Volia.Vehicle.Engine then Volia.Vehicle.Engine.captureEntry(target, seat) end
					pending = true
					pendingVehicle = target
					local version = generation
					local timer = SetTimeout(10000, function()
						if version == generation and pending then
							if Volia.Vehicle.Engine then Volia.Vehicle.Engine.cancelEntry(target) end
							reset(); notify('Сервер не підтвердив посадку.')
						end
					end)
					Volia.UI.requestServer('vehicle-enter-request', {networkId=networkId,seat=seat}, function(result)
						if version ~= generation then return end
						ClearTimeout(timer); pending = false; pendingVehicle = nil
						if not active or not Volia.UI.isGameplayInputAvailable() or PlayerPedId() ~= ped or not DoesEntityExist(target)
							or NetworkGetNetworkIdFromEntity(target) ~= networkId
							or GetVehiclePedIsIn(ped, false) ~= 0 then
							if Volia.Vehicle.Engine then Volia.Vehicle.Engine.cancelEntry(target) end
							return
						end
						if type(result) ~= 'table' or not result.ok then
							if Volia.Vehicle.Engine then Volia.Vehicle.Engine.cancelEntry(target) end
							return notify(type(result)=='table' and result.error or 'Не вдалося перевірити посадку.')
						end
						if result.cooldown then
							if Volia.Vehicle.Engine then Volia.Vehicle.Engine.cancelEntry(target) end
							Volia.Cooldowns.notifyBlocked(); return
						end
						if not result.allowed then return showFailedEntry(ped, target, seat, networkId) end
						authorized = true
						TaskEnterVehicle(ped, target, 10000, seat, 1.0, 1, 0)
					end)
				end
			end
			::continue::
			Wait(0)
		end
	end
end)
