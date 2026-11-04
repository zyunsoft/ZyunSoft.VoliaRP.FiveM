local UI, Vehicle = Volia.UI, Volia.Vehicle
local controls = Vehicle.Controls
local function yes(value) return value == true or value == 1 end

local function step(vehicle, direction)
	local count = GetNumUnlockedRadioStations()
	if type(count) ~= 'number' or count < 1 or count % 1 ~= 0 then return end
	local station = GetPlayerRadioStationIndex()
	if type(station) ~= 'number' or station < 0 or station >= count then station = count end
	-- The off position participates in both directions. Resolve station names
	-- from this game build rather than maintaining a second DLC station list.
	for _ = 1, count + 1 do
		station = (station + direction) % (count + 1)
		if station == count then
			SetVehRadioStation(vehicle, 'OFF')
			TriggerServerEvent('volia:vehicle:state:radio',NetworkGetNetworkIdFromEntity(vehicle),'OFF')
			return
		end
		local name = GetRadioStationName(station)
		if type(name) == 'string' and name ~= '' and name ~= 'NULL' then
			SetRadioToStationIndex(station)
			TriggerServerEvent('volia:vehicle:state:radio',NetworkGetNetworkIdFromEntity(vehicle),name)
			return
		end
	end
end

CreateThread(function()
	while true do
		local ped = PlayerPedId()
		local vehicle = UI.isScreenActive('game') and GetVehiclePedIsIn(ped, false) or 0
		if vehicle ~= 0 and yes(DoesEntityExist(vehicle)) then
			if UI.isGameplayInputAvailable() and not yes(IsEntityDead(ped)) and Volia.Player.Actions.allows('vehicle:radio') then
				local nextPressed, previousPressed = false, false
				-- Read GTA actions, so the player's native key remapping remains valid.
				-- Never bypass a menu/minigame lease via IsDisabledControlJustPressed.
				if not UI.isGameplayControlConsumed(controls.radioNext) then
					DisableControlAction(0, controls.radioNext, true)
					nextPressed = yes(IsDisabledControlJustPressed(0, controls.radioNext))
				end
				if not UI.isGameplayControlConsumed(controls.radioPrevious) then
					DisableControlAction(0, controls.radioPrevious, true)
					previousPressed = yes(IsDisabledControlJustPressed(0, controls.radioPrevious))
				end
				if nextPressed ~= previousPressed then step(vehicle, nextPressed and 1 or -1) end
			end
			Wait(0)
		else Wait(250) end
	end
end)
