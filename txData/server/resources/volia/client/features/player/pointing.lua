local dictionary = 'anim@mp_point'
local session
local stopped = false
Volia.Player.Pointing = {isActive=function()
 return session~=nil and session.played and session.ped==PlayerPedId() and IsTaskMoveNetworkActive(session.ped)
end}

local function available(ped)
	return not stopped and Volia.Animations.isAvailable(ped)
		and (Volia.Player.Stance == nil or not Volia.Player.Stance.isActive())
		and Volia.UI.isGameplayInputAvailable() and not IsPauseMenuActive()
		and not IsPedArmed(ped, 7)
		and not IsPlayerFreeAiming(PlayerId())
end

local function stop()
	local current = session
	if current == nil then return end
	session = nil
	current.scope:release()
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
	local current = { ped = ped, played = false }
	current.scope = Volia.Animations.acquire(ped, 'player-pointing', function()
		if session == current then stop() end
	end)
	if not current.scope then return end
	session = current
	CreateThread(function()
		if session ~= current then return end
		if not current.scope:load('dict', dictionary, function()
			if session ~= current then return false end
			if not available(ped) then stop(); return false end
			return true
		end) then return end
		if session ~= current then return end
		if not available(ped) or IsTaskMoveNetworkActive(ped) then stop(); return end
		current.previousFlag = GetPedConfigFlag(ped, 36, true)
		SetPedConfigFlag(ped, 36, true)
		current.played = true
		TaskMoveNetworkByName(ped, 'task_mp_pointing', 0.5, false, dictionary, 24)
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
			elseif taskStarted or Volia.Clock.elapsed(startedAt) >= 1000 then
				stop()
				return
			end
			Wait(0)
		end
	end)
end

AddEventHandler('volia:player:pointing:toggle', toggle)
AddEventHandler('volia:player:character:loading', stop)
AddEventHandler('volia:player:stance:changed', function()
	if session and not available(session.ped) then stop() end
end)
AddEventHandler('volia:ui:screen:applied', function()
	if session and not available(session.ped) then stop() end
end)
AddEventHandler('onClientResourceStop', function(resourceName)
	if resourceName ~= GetCurrentResourceName() then return end
	stopped = true
	stop()
end)
