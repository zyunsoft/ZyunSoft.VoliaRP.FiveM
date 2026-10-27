local Vehicle = Volia.Vehicle
local controls = Vehicle.Controls
local stopHold = Vehicle.Hold.new(Vehicle.engineHoldMilliseconds)
local current, generation, pending, hornLatch = 0, 0, false, false
local currentPed
local entryVehicle, entryEngine = 0, nil
local entryCapturedAt
local configured, entrySnapshot = false, nil
local desiredOff = false
local ownershipStarted, lastOwnershipRequest

local function yes(value) return value == true or value == 1 end
local function notify(message)
	Volia.UI.send({type='ui:notification', payload={type='error', title='Транспорт', message=message}})
end
local function running(vehicle) return yes(GetIsVehicleEngineRunning(vehicle)) end
Vehicle.Engine = {}
function Vehicle.Engine.captureEntry(vehicle, seat)
	if seat == -1 and vehicle and vehicle ~= 0 and DoesEntityExist(vehicle) then
		entryVehicle, entryEngine, entryCapturedAt = vehicle, running(vehicle), GetGameTimer()
	end
end
function Vehicle.Engine.cancelEntry(vehicle)
	if vehicle == entryVehicle then entryVehicle, entryEngine, entryCapturedAt = 0, nil, nil end
end
local function isDriver(ped, vehicle)
	return vehicle ~= 0 and DoesEntityExist(vehicle) and GetVehiclePedIsIn(ped, false) == vehicle
		and GetPedInVehicleSeat(vehicle, -1) == ped
end
local function reset()
	generation = generation + 1
	pending, hornLatch = false, false
	Vehicle.Hold.reset(stopHold)
end
local function attempt(ped, vehicle, target)
	if pending then return end
	if not Volia.Cooldowns.tryAction(Vehicle.actionCooldownKey, Vehicle.actionCooldownMilliseconds) then return end
	local networkId = NetworkGetNetworkIdFromEntity(vehicle)
	if not networkId or networkId == 0 then return notify('Транспорт недоступний для синхронізації.') end
	pending = true
	local version = generation
	local timeout
	local function valid() return version == generation and PlayerPedId() == ped and isDriver(ped, vehicle)
		and NetworkGetNetworkIdFromEntity(vehicle) == networkId and Volia.UI.isGameplayInputAvailable() end
	local function cancel()
		ClearTimeout(timeout)
		if version == generation then pending = false end
	end
	timeout = SetTimeout(10000, function()
		if version == generation and pending then pending = false; generation = generation + 1; notify('Сервер не підтвердив дію з двигуном.') end
	end)
	Volia.UI.requestServer('vehicle-engine-request', {networkId=networkId, running=target}, function(result)
		if not valid() then cancel(); return end
		if type(result) ~= 'table' or not result.ok or not result.allowed then
			ClearTimeout(timeout); pending = false
			if type(result) == 'table' and result.cooldown then Volia.Cooldowns.notifyBlocked(); return end
			if type(result) ~= 'table' or not result.ok then notify(type(result)=='table' and result.error or 'Не вдалося виконати дію.') end
			return
		end
		CreateThread(function()
			local started = GetGameTimer()
			while valid() and not yes(NetworkHasControlOfEntity(vehicle)) and (GetGameTimer()-started) % 4294967296 < 1000 do
				NetworkRequestControlOfEntity(vehicle)
				Wait(0)
			end
			if not valid() then cancel(); return end
			if not yes(NetworkHasControlOfEntity(vehicle)) then
				ClearTimeout(timeout); pending = false; notify('Не вдалося отримати керування транспортом.'); return
			end
			SetVehicleEngineOn(vehicle, target, true, true)
			desiredOff = not target
			if target then hornLatch = true end
			Volia.UI.requestServer('vehicle-engine-confirm', {token=result.token}, function(confirmation)
				if version ~= generation then return end
				ClearTimeout(timeout); pending = false
				if type(confirmation) ~= 'table' or not confirmation.ok then
					notify(type(confirmation)=='table' and confirmation.error or 'Не вдалося підтвердити стан двигуна.')
				end
			end)
		end)
	end)
end

CreateThread(function()
	while true do
		local active = Volia.UI.isScreenActive('game')
		local ped = PlayerPedId()
		local vehicle = active and GetVehiclePedIsIn(ped, false) or 0
		local driver = active and isDriver(ped, vehicle)
		if not driver then
			if current ~= 0 then current, currentPed = 0, nil; configured, entrySnapshot, desiredOff = false, nil, false; reset() end
			if active and vehicle == 0 then
				local candidate = GetVehiclePedIsTryingToEnter(ped)
				if candidate and candidate ~= 0 and DoesEntityExist(candidate) and GetSeatPedIsTryingToEnter(ped) == -1 then
					if candidate ~= entryVehicle then Vehicle.Engine.captureEntry(candidate, -1) end
				elseif entryCapturedAt and (GetGameTimer()-entryCapturedAt) % 4294967296 > 15000 then
					entryVehicle, entryEngine, entryCapturedAt = 0, nil, nil
				end
			else entryVehicle, entryEngine, entryCapturedAt = 0, nil, nil end
			Wait(active and 50 or 250)
		else
			if current ~= vehicle or currentPed ~= ped then
				current, currentPed = vehicle, ped; reset()
				configured, entrySnapshot = false, nil
				ownershipStarted, lastOwnershipRequest = GetGameTimer(), nil
				if entryVehicle == vehicle then entrySnapshot = entryEngine end
				desiredOff = entrySnapshot == false or (entrySnapshot == nil and not running(vehicle))
				entryVehicle, entryEngine, entryCapturedAt = 0, nil, nil
			end
			if not configured and yes(NetworkHasControlOfEntity(vehicle)) then
				local initial = entrySnapshot
				if initial == nil then initial = running(vehicle) end
				desiredOff = not initial
				SetVehicleEngineOn(vehicle, initial, true, true)
				SetVehicleKeepEngineOnWhenAbandoned(vehicle, true)
				configured, entrySnapshot = true, nil
			elseif not configured and (GetGameTimer()-ownershipStarted) % 4294967296 < 2000
				and (lastOwnershipRequest == nil or (GetGameTimer()-lastOwnershipRequest) % 4294967296 >= 250) then
				lastOwnershipRequest = GetGameTimer()
				NetworkRequestControlOfEntity(vehicle)
			end
			local enabled = Volia.UI.isGameplayInputAvailable()
			local engineOn = running(vehicle)
			if desiredOff and engineOn and yes(NetworkHasControlOfEntity(vehicle)) then
				SetVehicleEngineOn(vehicle, false, true, true)
				engineOn = false
			end
			if desiredOff or not engineOn then
				-- GTA may start the engine on throttle even after disableAutoStart.
				DisableControlAction(0, 71, true)
				DisableControlAction(0, 87, true)
			end
			if enabled then
				DisableControlAction(0, controls.radioWheel, true)
				local contextPressed = yes(IsControlPressed(0, controls.context)) or yes(IsDisabledControlPressed(0, controls.context))
				local radioPressed = yes(IsDisabledControlPressed(0, controls.radioWheel))
				if not engineOn or hornLatch then DisableControlAction(0, controls.horn, true) end
				if hornLatch and not contextPressed and not yes(IsDisabledControlPressed(0, controls.horn)) then hornLatch = false end
				local start = yes(IsControlJustPressed(0, controls.context)) or yes(IsDisabledControlJustPressed(0, controls.context))
				local stop = Vehicle.Hold.update(stopHold, radioPressed, GetGameTimer())
				if not pending and not engineOn and start then attempt(ped, vehicle, true) end
				if not pending and engineOn and stop then attempt(ped, vehicle, false) end
			else
				Vehicle.Hold.reset(stopHold)
			end
			Wait(0)
		end
	end
end)
