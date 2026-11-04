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
local ignitionBank = 'BARRY3C_IGNITION_FAIL'
local audioReady, audioLoading, audioRequested, audioStopped, audioWarned = false, false, false, false, false
local ignitionSounds = {}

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
local function loadIgnitionBank()
	if audioReady or audioLoading or audioStopped then return end
	audioLoading = true
	CreateThread(function()
		local started = GetGameTimer()
		while not audioStopped and Volia.Clock.elapsed(started) < 1500 do
			audioRequested = true
			if yes(RequestScriptAudioBank(ignitionBank, false)) then
				audioReady, audioWarned = true, false
				break
			end
			Wait(50)
		end
		audioLoading = false
		if not audioReady and not audioStopped and not audioWarned then
			audioWarned = true
			Volia.Logger.warn('Не вдалося завантажити аудіобанк запуску двигуна.')
		end
	end)
end
local function playIgnitionAttempt(ped, vehicle)
	local version = generation
	loadIgnitionBank()
	CreateThread(function()
		local started = GetGameTimer()
		while not audioReady and not audioStopped and Volia.Clock.elapsed(started) < 1500 do
			loadIgnitionBank()
			Wait(50)
		end
		if audioReady and not audioStopped and version == generation and PlayerPedId() == ped and isDriver(ped, vehicle) then
			local soundId = GetSoundId()
			if not soundId or soundId < 0 then
				Volia.Logger.warn('Не вдалося отримати звуковий канал запуску двигуна.')
				return
			end
			ignitionSounds[soundId] = true
			PlaySoundFromEntity(soundId, 'IGNITION_FAIL', vehicle, 'BARRY_03_SOUNDSET', false, 0)
			SetTimeout(1500, function()
				if not ignitionSounds[soundId] then return end
				StopSound(soundId)
				ReleaseSoundId(soundId)
				ignitionSounds[soundId] = nil
			end)
		end
	end)
end
AddEventHandler('onClientResourceStop', function(resource)
	if resource ~= GetCurrentResourceName() then return end
	audioStopped = true
	for soundId in pairs(ignitionSounds) do
		StopSound(soundId)
		ReleaseSoundId(soundId)
		ignitionSounds[soundId] = nil
	end
	if audioRequested then ReleaseNamedScriptAudioBank(ignitionBank) end
end)
local function reset()
	generation = generation + 1
	pending, hornLatch = false, false
	Vehicle.Hold.reset(stopHold)
end
AddEventHandler('volia:player:character:loading', function()
	reset()
	current, currentPed = 0, nil
	entryVehicle, entryEngine, entryCapturedAt = 0, nil, nil
	configured, entrySnapshot, desiredOff = false, nil, false
	for soundId in pairs(ignitionSounds) do
		StopSound(soundId)
		ReleaseSoundId(soundId)
		ignitionSounds[soundId] = nil
	end
end)
-- The same executor applies normal ignition and server-authorized feature grants.
-- It owns desiredOff so a successful feature cannot be undone by the engine loop.
function Vehicle.Engine.isReady(vehicle)
 return configured and current==vehicle and not pending and Vehicle.State.isReady(vehicle) and isDriver(PlayerPedId(),vehicle)
end
local function attempt(ped, vehicle, target, options)
 options=options or {}
 if pending then
  if options.complete then options.complete({ok=false,error='Інша дія з двигуном ще триває.'})
  else Volia.Cooldowns.checkAction(Vehicle.actionCooldownKey) end
  return
 end
 if not options.grant and not Volia.Cooldowns.tryAction(Vehicle.actionCooldownKey, Vehicle.actionCooldownMilliseconds) then return end
 local networkId=NetworkGetNetworkIdFromEntity(vehicle)
 if not networkId or networkId==0 then
  if options.complete then options.complete({ok=false,error='Транспорт недоступний для синхронізації.'})
  else notify('Транспорт недоступний для синхронізації.') end
  return
 end
 if target then playIgnitionAttempt(ped,vehicle) end
 pending=true
 local version, startIssued, finished, timeout=generation,false,false,nil
 local function sameDriver()
  return version==generation and PlayerPedId()==ped and isDriver(ped,vehicle) and NetworkGetNetworkIdFromEntity(vehicle)==networkId
 end
 local function valid()
  return sameDriver() and Volia.UI.isGameplayInputAvailable(options.inputOwner) and (not options.isCurrent or options.isCurrent())
 end
 local function finish(result)
  if finished then return end
  finished=true
  if timeout then ClearTimeout(timeout) end
  if version==generation then pending=false end
  if not result.ok and startIssued and sameDriver() and not running(vehicle) then desiredOff=true end
  if options.complete then options.complete(result)
  elseif result.cooldown then Volia.Cooldowns.notifyBlocked()
  elseif not result.ok and not result.cancelled then notify(result.error or 'Не вдалося виконати дію.') end
 end
 timeout=SetTimeout(12000,function()finish({ok=false,error='Сервер не підтвердив дію з двигуном.'})end)
 local function authorized(result)
  if finished then return end
  if not valid() then return finish({ok=false,cancelled=true}) end
  if type(result)~='table' or not result.ok or not result.allowed then
   return finish(type(result)=='table' and result or {ok=false,error='Не вдалося виконати дію.'})
  end
  CreateThread(function()
   local ok,error=xpcall(function()
    local started=GetGameTimer()
    while not finished and valid() and not yes(NetworkHasControlOfEntity(vehicle)) and Volia.Clock.elapsed(started)<1000 do
     NetworkRequestControlOfEntity(vehicle);Wait(0)
    end
    if finished then return end
    if not valid() then return finish({ok=false,cancelled=true}) end
    if not yes(NetworkHasControlOfEntity(vehicle)) then return finish({ok=false,error='Не вдалося отримати керування транспортом.'}) end
    Vehicle.State.applyEngine(vehicle,target,not target)
    startIssued=target;desiredOff=not target
    if target then hornLatch=true end
    Volia.UI.requestServer('vehicle-engine-confirm',{token=result.token},function(confirmation)
     if finished then return end
     if not valid() then return finish({ok=false,cancelled=true}) end
     finish(type(confirmation)=='table' and confirmation or {ok=false,error='Не вдалося підтвердити стан двигуна.'})
    end)
   end,debug.traceback)
   if not ok then Volia.Logger.error('Engine execution failed: '..tostring(error));finish({ok=false,error='Дію з двигуном перервано.'}) end
  end)
 end
 if options.grant then authorized(options.grant)
 else Volia.UI.requestServer('vehicle-engine-request',{networkId=networkId,running=target},authorized) end
end
function Vehicle.Engine.applyGrant(vehicle, grant, options, complete)
 if type(complete)~='function' then return end
 if not Vehicle.Engine.isReady(vehicle) or type(grant)~='table' or grant.ok~=true or grant.allowed~=true
  or type(grant.token)~='string' or type(options)~='table' or type(options.isCurrent)~='function' then
  return complete({ok=false,error='Транспорт не готовий до запуску.'})
 end
 attempt(PlayerPedId(),vehicle,true,{grant=grant,inputOwner=options.inputOwner,isCurrent=options.isCurrent,complete=complete})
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
				elseif entryCapturedAt and Volia.Clock.elapsed(entryCapturedAt) > 15000 then
					entryVehicle, entryEngine, entryCapturedAt = 0, nil, nil
				end
			else entryVehicle, entryEngine, entryCapturedAt = 0, nil, nil end
			Wait(active and 50 or 250)
		else
			if current ~= vehicle or currentPed ~= ped then
				current, currentPed = vehicle, ped; reset()
				loadIgnitionBank()
				configured, entrySnapshot = false, nil
				ownershipStarted, lastOwnershipRequest = GetGameTimer(), nil
				if entryVehicle == vehicle then entrySnapshot = entryEngine end
				desiredOff = entrySnapshot == false or (entrySnapshot == nil and not running(vehicle))
				entryVehicle, entryEngine, entryCapturedAt = 0, nil, nil
			end
			if not configured and yes(NetworkHasControlOfEntity(vehicle)) then
				local initial = entrySnapshot
				local saved=Vehicle.State.get(vehicle,'engineRunning')
				if saved~=nil then initial=saved end
				if initial == nil then initial = running(vehicle) end
				desiredOff = not initial
				Vehicle.State.applyEngine(vehicle, initial, true)
				configured, entrySnapshot = true, nil
			elseif not configured and Volia.Clock.elapsed(ownershipStarted) < 2000
				and (lastOwnershipRequest == nil or Volia.Clock.elapsed(lastOwnershipRequest) >= 250) then
				lastOwnershipRequest = GetGameTimer()
				NetworkRequestControlOfEntity(vehicle)
			end
			local enabled = Volia.UI.isGameplayInputAvailable()
			local engineOn = running(vehicle)
			if desiredOff and engineOn and yes(NetworkHasControlOfEntity(vehicle)) then
				Vehicle.State.applyEngine(vehicle, false, true)
				engineOn = false
			end
			if desiredOff or not engineOn then
				-- GTA may start the engine on throttle even after disableAutoStart.
				DisableControlAction(0, 71, true)
				DisableControlAction(0, 87, true)
			end
			local contextPressed = yes(IsControlPressed(0, controls.context)) or yes(IsDisabledControlPressed(0, controls.context))
			-- The same physical key can activate context and the native horn.
			-- Keep suppression through minigame/input ownership changes as well.
			if not engineOn or hornLatch then DisableControlAction(0, controls.horn, true) end
			if hornLatch and not contextPressed and not yes(IsDisabledControlPressed(0, controls.horn)) then hornLatch = false end
			if enabled and not Volia.UI.isGameplayControlConsumed(controls.context) then
				DisableControlAction(0, controls.radioWheel, true)
				local radioPressed = yes(IsDisabledControlPressed(0, controls.radioWheel))
				local start = yes(IsControlJustPressed(0, controls.context)) or yes(IsDisabledControlJustPressed(0, controls.context))
				local stop = Vehicle.Hold.update(stopHold, radioPressed, GetGameTimer())
				if (not engineOn and start) or (engineOn and stop) then
					if configured and Vehicle.State.isReady(vehicle) then attempt(ped, vehicle, not engineOn)
					else notify('Зачекайте, поки транспорт буде готовий до керування.') end
				end
			else
				Vehicle.Hold.reset(stopHold)
			end
			Wait(0)
		end
	end
end)

AddEventHandler('volia:vehicle:state:applied',function(vehicle,name,value)
 if name=='engineRunning' and vehicle==current and type(value)=='boolean' and not pending then desiredOff=not value end
end)
