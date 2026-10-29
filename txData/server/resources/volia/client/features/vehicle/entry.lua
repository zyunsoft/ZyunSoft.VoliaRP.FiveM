local Vehicle = Volia.Vehicle
local entryControl = Vehicle.entryControl
local pending, generation, pendingVehicle = false, 0, nil
local pendingDone
local pendingContext
local authorizedVehicle, authorizedAt
local authorizationToken
local authorizedStarted = false
local deniedAttempt = false
local pressedAt, aimedVehicle
local failedEntry
local entryTask
local configuredPed = 0
local function yes(value) return value == true or value == 1 end
local function elapsed(now, started) return (now - started) % 4294967296 end
local function notify(message)
	Volia.UI.send({type='ui:notification', payload={type='error', title='Транспорт', message=message}})
end

local function nearVehicle(ped, vehicle)
	if not DoesEntityExist(vehicle) or not yes(IsEntityAVehicle(vehicle)) then return false end
	local range = Volia.UI.Contracts.reticles.interaction.maxDistance
	return Volia.ContextMenus.isTargetInRange(vehicle, range, 'bounds', ped)
end

local function preferredSeat(ped, vehicle)
	local seats = Vehicle.Seats.available(vehicle)
	if #seats == 0 then return nil end
	local position = GetEntityCoords(ped)
	local offset = GetOffsetFromEntityGivenWorldCoords(vehicle, position.x, position.y, position.z)
	local preferred = offset and offset.x > 0 and 0 or -1
	for _, seat in ipairs(seats) do if seat == preferred then return seat end end
	local alternate = preferred == -1 and 0 or -1
	for _, seat in ipairs(seats) do if seat == alternate then return seat end end
	return seats[1]
end

-- Keep task ownership until GTA confirms seating or we explicitly cancel it.
-- GTA can retain an enter-vehicle task even after its own timeout expires.
local function stopEntryTask()
	local task = entryTask
	entryTask = nil
	if task and yes(DoesEntityExist(task.ped)) then
		local occupied = GetVehiclePedIsIn(task.ped, false)
		if (occupied == 0 or occupied == task.vehicle) and not Vehicle.Seats.isSeated(task.ped, task.vehicle, task.seat) then
			ClearPedTasksImmediately(task.ped)
		end
	end
end

-- Direct placement is only a continuation of an already allowed entry attempt.
local function teleportEntryTask(task)
	if not task.allowed or task.ped ~= PlayerPedId() or yes(IsEntityDead(task.ped)) or yes(IsPedRagdoll(task.ped))
		or not Volia.UI.isScreenActive('game')
		or (GetVehiclePedIsIn(task.ped, false) ~= 0 and GetVehiclePedIsIn(task.ped, false) ~= task.vehicle)
		or not yes(DoesEntityExist(task.vehicle)) or NetworkGetNetworkIdFromEntity(task.vehicle) ~= task.networkId or GetEntityModel(task.vehicle) ~= task.model
		or not nearVehicle(task.ped, task.vehicle) or not Vehicle.Seats.isAvailableTo(task.ped, task.vehicle, task.seat) then return false end
	local locked = GetVehicleDoorLockStatus(task.vehicle)
	if type(locked) ~= 'number' or locked >= 2 then return false end
	stopEntryTask()
	task.fallbackAt = GetGameTimer()
	entryTask = task
	local ok = pcall(SetPedIntoVehicle, task.ped, task.vehicle, task.seat)
	if not ok then stopEntryTask() end
	return ok
end

local function startEntryTask(ped, vehicle, seat, networkId, allowed)
	local timeout = allowed and Vehicle.entryPathTimeoutMilliseconds or 4000
	entryTask = {ped=ped, vehicle=vehicle, seat=seat, networkId=networkId, model=GetEntityModel(vehicle),
		allowed=allowed, startedAt=GetGameTimer()}
	if allowed and (yes(IsEntityUpsidedown(vehicle)) or Vehicle.Seats.directPassenger(vehicle,seat)) then
		local ok = teleportEntryTask(entryTask)
		if not ok then stopEntryTask() end
		return ok
	end
	local ok = pcall(TaskEnterVehicle, ped, vehicle, timeout, seat, 1.0, 1, 0)
	if not ok then stopEntryTask() end
	return ok
end

local function stopFailedEntry()
	local current = failedEntry
	if not current then return end
	failedEntry = nil
	if Vehicle.Engine then Vehicle.Engine.cancelEntry(current.vehicle) end
	if entryTask and entryTask.vehicle == current.vehicle then stopEntryTask() end
	if DoesEntityExist(current.vehicle) and NetworkGetNetworkIdFromEntity(current.vehicle) == current.networkId and GetEntityModel(current.vehicle)==current.model then
		if current.changed then SetVehicleDoorsLockedForPlayer(current.vehicle, PlayerId(), false) end
	end
end

local function finishEntry(seated, message)
	local token = authorizationToken
	authorizationToken = nil
	local vehicle = authorizedVehicle
	generation = generation + 1 -- Also invalidate delayed tasks that have not started yet.
	authorizedVehicle, authorizedAt, authorizedStarted, deniedAttempt = nil, nil, false, false
	if seated then
		entryTask = nil
	else
		stopEntryTask()
		if vehicle and not failedEntry and Vehicle.Engine then Vehicle.Engine.cancelEntry(vehicle) end
	end
	stopFailedEntry()
	if token then
		local version, ped = generation, PlayerPedId()
		Volia.UI.requestServer('vehicle-enter-confirm', {token=token,seated=seated==true}, function(result)
			if message and generation==version and PlayerPedId()==ped and Volia.UI.isScreenActive('game')
				and not (type(result)=='table' and result.ok and result.reported==true) then
				notify(type(result)=='table' and result.error or message)
			end
		end)
	elseif message then notify(message) end
end

local function clearPending()
	if pendingContext and pendingContext.timeout then ClearTimeout(pendingContext.timeout) end
	pending, pendingVehicle, pendingDone, pendingContext = false, nil, nil, nil
end

local function showFailedEntry(ped, vehicle, seat, networkId)
	stopFailedEntry()
	if Vehicle.Engine then Vehicle.Engine.cancelEntry(vehicle) end
	local wasLocked = yes(GetVehicleDoorsLockedForPlayer(vehicle, PlayerId()))
	if not wasLocked then SetVehicleDoorsLockedForPlayer(vehicle, PlayerId(), true) end
	if not yes(GetVehicleDoorsLockedForPlayer(vehicle, PlayerId())) then
		if not wasLocked then SetVehicleDoorsLockedForPlayer(vehicle, PlayerId(), false) end
		return
	end
	local current = {ped=ped, vehicle=vehicle, networkId=networkId, model=GetEntityModel(vehicle), changed=not wasLocked}
	failedEntry = current
	local ok = startEntryTask(ped, vehicle, seat, networkId, false)
	if not ok then stopFailedEntry(); return end
	CreateThread(function()
		local started, startedTask = GetGameTimer(), false
		while failedEntry == current and elapsed(GetGameTimer(), started) < 4000 do
			if not Volia.UI.isGameplayInputAvailable() or not DoesEntityExist(vehicle)
				or NetworkGetNetworkIdFromEntity(vehicle) ~= networkId or GetEntityModel(vehicle) ~= current.model or PlayerPedId() ~= ped
				or not nearVehicle(ped, vehicle) or not yes(GetVehicleDoorsLockedForPlayer(vehicle, PlayerId())) then break end
			local trying = GetVehiclePedIsTryingToEnter(ped) == vehicle
			if trying then startedTask = true elseif startedTask then break end
			Wait(0)
		end
		if failedEntry == current then
			finishEntry(false)
		end
	end)
end

local function fail(done, error, cooldown)
	local result = {ok=false, error=error}
	if cooldown then result.cooldown = true end
	if type(done) == 'function' then done(result) elseif error and not cooldown then notify(error) end
end

local function requestSeat(vehicle, seat, done, fromMenu)
	local ped = PlayerPedId()
	if pending or authorizedVehicle then
		if not Volia.Cooldowns.checkAction(Vehicle.actionCooldownKey) then return fail(done, nil, true) end
		if not pending and deniedAttempt then
			-- The policy refusal is complete; its door animation may be replaced by a new attempt.
			finishEntry(false)
		else
			return fail(done, 'Попередня посадка ще триває.')
		end
	end
	if not Volia.UI.isScreenActive('game') or yes(IsEntityDead(ped)) or GetVehiclePedIsIn(ped, false) ~= 0
		or not DoesEntityExist(vehicle) or not yes(IsEntityAVehicle(vehicle)) or not nearVehicle(ped, vehicle) then
		return fail(done, 'Транспорт віддалився або став недоступним.')
	end
	local networkId = NetworkGetNetworkIdFromEntity(vehicle)
	local model = GetEntityModel(vehicle)
	local lastSeat = Vehicle.Seats.limit(vehicle)
	if not networkId or networkId < 1 or type(seat) ~= 'number' or seat % 1 ~= 0 or seat < -1 or seat > lastSeat then
		return fail(done, 'Обране місце недоступне.')
	end
	if not yes(IsVehicleSeatFree(vehicle, seat)) then return fail(done, 'Це місце вже зайняте.') end
	if not Volia.Cooldowns.tryAction(Vehicle.actionCooldownKey, Vehicle.actionCooldownMilliseconds) then
		return fail(done, nil, true)
	end
	if Vehicle.Engine then Vehicle.Engine.captureEntry(vehicle, seat) end
	pending, pendingVehicle, pendingDone = true, vehicle, done
	pendingContext = {ped=ped, networkId=networkId, model=model}
	generation = generation + 1
	local version = generation
	pendingContext.timeout = SetTimeout(10000, function()
		if version ~= generation or not pending then return end
		generation = generation + 1
		clearPending()
		if Vehicle.Engine then Vehicle.Engine.cancelEntry(vehicle) end
		fail(done, 'Сервер не підтвердив посадку.')
	end)
	Volia.UI.requestServer('vehicle-enter-request', {networkId=networkId, seat=seat}, function(result)
		if version ~= generation then return end
		clearPending()
		if type(result) ~= 'table' or not result.ok then
			if Vehicle.Engine then Vehicle.Engine.cancelEntry(vehicle) end
			return fail(done, type(result) == 'table' and result.error or 'Не вдалося перевірити посадку.')
		end
		if result.cooldown then
			if Vehicle.Engine then Vehicle.Engine.cancelEntry(vehicle) end
			Volia.Cooldowns.notifyBlocked()
			return fail(done, nil, true)
		end
		if PlayerPedId() ~= ped or yes(IsEntityDead(ped)) or not Volia.UI.isScreenActive('game') or GetVehiclePedIsIn(ped, false) ~= 0
			or not DoesEntityExist(vehicle) or NetworkGetNetworkIdFromEntity(vehicle) ~= networkId or GetEntityModel(vehicle) ~= model or not nearVehicle(ped, vehicle) then
			if Vehicle.Engine then Vehicle.Engine.cancelEntry(vehicle) end
			return fail(done, 'Транспорт віддалився, посадку скасовано.')
		end
		if not yes(IsVehicleSeatFree(vehicle, seat)) then
			if Vehicle.Engine then Vehicle.Engine.cancelEntry(vehicle) end
			return fail(done, 'Це місце вже зайняте.')
		end
		authorizedStarted = false
		deniedAttempt = result.allowed ~= true
		if result.allowed ~= true then
			if Vehicle.Engine then Vehicle.Engine.cancelEntry(vehicle) end
			authorizedVehicle, authorizedAt = vehicle, GetGameTimer()
			if type(done) == 'function' then done({ok=true, attempted=true}) end
			SetTimeout(fromMenu and 170 or 0, function()
				if version == generation and PlayerPedId() == ped and not yes(IsEntityDead(ped)) and DoesEntityExist(vehicle)
					and NetworkGetNetworkIdFromEntity(vehicle) == networkId and GetEntityModel(vehicle) == model and nearVehicle(ped, vehicle)
					and GetVehiclePedIsIn(ped, false) == 0 then showFailedEntry(ped, vehicle, seat, networkId) end
			end)
			return
		end
		authorizationToken = result.token
		authorizedVehicle, authorizedAt = vehicle, GetGameTimer()
		if type(done) == 'function' then done({ok=true}) end
		SetTimeout(fromMenu and 170 or 0, function()
			if version ~= generation then return end
			if PlayerPedId() ~= ped or yes(IsEntityDead(ped)) or not Volia.UI.isScreenActive('game')
				or not DoesEntityExist(vehicle) or NetworkGetNetworkIdFromEntity(vehicle) ~= networkId or GetEntityModel(vehicle) ~= model
				or not nearVehicle(ped, vehicle) or not yes(IsVehicleSeatFree(vehicle, seat)) or GetVehiclePedIsIn(ped, false) ~= 0 then
				finishEntry(false)
				return
			end
			local ok = startEntryTask(ped, vehicle, seat, networkId, true)
			if not ok then
				finishEntry(false, 'Не вдалося почати посадку.')
			end
		end)
	end)
end

Vehicle.Entry = {requestSeat = requestSeat}

local function clearPress()
	pressedAt, aimedVehicle = nil, nil
end

local function resetEntry(message)
	clearPress()
	local done = pendingDone
	if pendingVehicle and Vehicle.Engine then Vehicle.Engine.cancelEntry(pendingVehicle) end
	clearPending()
	finishEntry(false, message)
	if type(done) == 'function' then fail(done, 'Посадку скасовано.') end
end

CreateThread(function()
	while true do
		local ped = PlayerPedId()
		if ped ~= configuredPed and DoesEntityExist(ped) then
			SetPedConfigFlag(ped, 184, true) -- PreventAutoShuffleToDriversSeat.
			configuredPed = ped
		end
		if pendingContext and (pendingContext.ped ~= ped or yes(IsEntityDead(ped)) or yes(IsPedRagdoll(ped))
			or not Volia.UI.isScreenActive('game') or GetVehiclePedIsIn(ped, false) ~= 0
			or not yes(DoesEntityExist(pendingVehicle))
			or NetworkGetNetworkIdFromEntity(pendingVehicle) ~= pendingContext.networkId or GetEntityModel(pendingVehicle) ~= pendingContext.model
			or not nearVehicle(ped, pendingVehicle)) then resetEntry() end
		if yes(IsEntityDead(ped)) and authorizedVehicle then resetEntry() end
		if authorizedVehicle then
			local task = entryTask
			local trying = GetVehiclePedIsTryingToEnter(ped) == authorizedVehicle
				or (task ~= nil and yes(IsPedGettingIntoAVehicle(ped)))
			if trying then authorizedStarted = true end
			local seated = task ~= nil and Vehicle.Seats.isSeated(ped, authorizedVehicle, task.seat)
			local distant = not seated and not nearVehicle(ped, authorizedVehicle)
			local invalid = (GetVehiclePedIsIn(ped, false) ~= 0 and GetVehiclePedIsIn(ped, false) ~= authorizedVehicle)
				or not Volia.UI.isScreenActive('game') or yes(IsPedRagdoll(ped))
				or (task and (task.ped ~= ped or not yes(DoesEntityExist(task.vehicle))
					or NetworkGetNetworkIdFromEntity(task.vehicle) ~= task.networkId or GetEntityModel(task.vehicle) ~= task.model))
			if seated or distant or invalid or elapsed(GetGameTimer(), authorizedAt) > 12000
				or (not failedEntry and not task and not trying and (authorizedStarted or elapsed(GetGameTimer(), authorizedAt) > 500)) then
				finishEntry(seated)
			elseif task and task.allowed then
				local expired = task.fallbackAt and elapsed(GetGameTimer(), task.fallbackAt) >= Vehicle.entryFallbackTimeoutMilliseconds
				local blocked = not task.fallbackAt and (elapsed(GetGameTimer(), task.startedAt) >= Vehicle.entryPathTimeoutMilliseconds
					or (not trying and elapsed(GetGameTimer(), task.startedAt) > 500))
				if expired then
					resetEntry('Не вдалося сісти в транспорт.')
				elseif blocked then
					if not teleportEntryTask(task) then
						resetEntry('Транспорт або обране місце більше недоступні.')
					end
				end
			end
		end
		local active = Volia.UI.isScreenActive('game') and Volia.UI.isGameplayInputAvailable()
		if not active or yes(IsEntityDead(ped)) or GetVehiclePedIsIn(ped, false) ~= 0 then
			clearPress()
			if pendingVehicle and not pending then pendingVehicle = nil end
			Wait(active and 50 or 250)
		else
			DisableControlAction(0, entryControl, true)
			if Volia.UI.isGameplayControlConsumed(entryControl) then
				clearPress()
			else
				local now = GetGameTimer()
				local target = Volia.Targeting.getTarget()
				local vehicle = target and target.providerId == 'vehicle' and target.entity or 0
				if vehicle == 0 or not DoesEntityExist(vehicle) or not nearVehicle(ped, vehicle) then vehicle = 0 end
				if pressedAt and vehicle ~= aimedVehicle then clearPress() end
				if vehicle ~= 0 and IsDisabledControlJustPressed(0, entryControl) then
					pressedAt, aimedVehicle = now, vehicle
				end
				if pressedAt and vehicle == aimedVehicle then
					local held = yes(IsDisabledControlPressed(0, entryControl))
					if held and elapsed(now, pressedAt) >= Vehicle.seatMenuHoldMilliseconds then
						local openingVehicle = aimedVehicle
						clearPress()
						TriggerEvent('volia:context-menu:target:vehicle-seats:open', openingVehicle)
					elseif IsDisabledControlJustReleased(0, entryControl) then
						local openingVehicle = aimedVehicle
						clearPress()
						local seat = preferredSeat(ped, openingVehicle)
						if seat == nil then notify('У транспорті немає вільних місць.')
						else requestSeat(openingVehicle, seat) end
					end
				elseif pressedAt and elapsed(now, pressedAt) > 2000 then clearPress() end
			end
			Wait(0)
		end
	end
end)

AddEventHandler('volia:ui:screen:applied', function(screen)
	if screen and screen.id == 'game' then return end
	resetEntry()
end)

AddEventHandler('onClientResourceStop', function(resource)
	if resource == GetCurrentResourceName() then resetEntry() end
end)
