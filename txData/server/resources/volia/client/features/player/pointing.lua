local dictionary = 'anim@mp_point'
local session
local stopped = false

local function available(ped)
	return not stopped and ped == PlayerPedId() and DoesEntityExist(ped)
		and Volia.UI.isGameplayInputAvailable() and not IsPauseMenuActive()
		and not IsEntityDead(ped) and not IsPedRagdoll(ped) and not IsPedFalling(ped)
		and not IsPedInAnyVehicle(ped, true) and not IsPedArmed(ped, 7)
		and not IsPlayerFreeAiming(PlayerId()) and not IsPlayerSwitchInProgress()
end

local function stop()
	local current = session
	if current == nil then return end
	session = nil
	if current.requested then RemoveAnimDict(dictionary) end
	if current.played and DoesEntityExist(current.ped) then
		if IsTaskMoveNetworkActive(current.ped) then
			RequestTaskMoveNetworkStateTransition(current.ped, 'Stop')
			if not IsEntityDead(current.ped) then ClearPedSecondaryTask(current.ped) end
		end
		SetPedConfigFlag(current.ped, 36, current.previousFlag)
	end
end

local function toggle()
	if session then stop(); return end
	local ped = PlayerPedId()
	if not available(ped) or IsTaskMoveNetworkActive(ped) then return end
	local current = { ped = ped, requested = false, played = false }
	session = current
	CreateThread(function()
		if session ~= current then return end
		RequestAnimDict(dictionary)
		current.requested = true
		local requestedAt = GetGameTimer()
		while not HasAnimDictLoaded(dictionary) do
			if session ~= current then return end
			if not available(ped) or (GetGameTimer() - requestedAt) % 4294967296 >= 5000 then
				stop()
				return
			end
			Wait(0)
		end
		if session ~= current then return end
		if not available(ped) or IsTaskMoveNetworkActive(ped) then stop(); return end
		current.previousFlag = GetPedConfigFlag(ped, 36, true)
		SetPedConfigFlag(ped, 36, true)
		current.played = true
		TaskMoveNetworkByName(ped, 'task_mp_pointing', 0.5, false, dictionary, 24)
		RemoveAnimDict(dictionary)
		current.requested = false
		local startedAt = GetGameTimer()
		local taskStarted = false
		while session == current do
			if not available(ped) then stop(); return end
			if IsTaskMoveNetworkActive(ped) then
				taskStarted = true
				local pitch = math.max(-70.0, math.min(42.0, GetGameplayCamRelativePitch()))
				local heading = math.max(-180.0, math.min(180.0, GetGameplayCamRelativeHeading()))
				SetTaskMoveNetworkSignalFloat(ped, 'Pitch', (pitch + 70.0) / 112.0)
				SetTaskMoveNetworkSignalFloat(ped, 'Heading', 1.0 - (heading + 180.0) / 360.0)
				SetTaskMoveNetworkSignalBool(ped, 'isBlocked', false)
				SetTaskMoveNetworkSignalBool(ped, 'isFirstPerson', GetFollowPedCamViewMode() == 4)
			elseif taskStarted or (GetGameTimer() - startedAt) % 4294967296 >= 1000 then
				stop()
				return
			end
			Wait(0)
		end
	end)
end

AddEventHandler('volia:player:pointing:toggle', toggle)
AddEventHandler('volia:ui:screen:applied', function()
	if session and not available(session.ped) then stop() end
end)
AddEventHandler('onClientResourceStop', function(resourceName)
	if resourceName ~= GetCurrentResourceName() then return end
	stopped = true
	stop()
end)
