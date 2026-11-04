local Vehicle = Volia.Vehicle
local Seatbelt = {}
Vehicle.Seatbelt = Seatbelt
local currentPed, currentVehicle, fastened = nil, nil, nil
local currentNetworkId, currentModel
local flyBaseline, flyApplied
local generation, pending = 0, false
local screenId
local unsupported = { [8]=true, [13]=true, [14]=true, [15]=true, [16]=true, [21]=true }
local flyThroughWindscreen = 32
local function yes(value) return value == true or value == 1 end

local function restoreFlyFlag()
	if currentPed and flyBaseline ~= nil and DoesEntityExist(currentPed)
		and yes(GetPedConfigFlag(currentPed, flyThroughWindscreen, true)) == flyApplied then
		SetPedConfigFlag(currentPed, flyThroughWindscreen, flyBaseline)
	end
	flyBaseline, flyApplied = nil, nil
end

function Seatbelt.reset()
	generation = generation + 1
	pending = false
	restoreFlyFlag()
	currentPed, currentVehicle, fastened = nil, nil, nil
	currentNetworkId, currentModel = nil, nil
end
AddEventHandler('volia:player:character:loading', Seatbelt.reset)

function Seatbelt.state(ped, vehicle)
	if ped and ped ~= 0 and ped ~= PlayerPedId() then return nil end
	local dead = ped and ped ~= 0 and IsEntityDead(ped)
	local occupied = ped and ped ~= 0 and GetVehiclePedIsIn(ped, false) or 0
	if not ped or ped == 0 or dead == true or dead == 1 or not vehicle or vehicle == 0 or not DoesEntityExist(vehicle) then
		-- A late HUD sample must not clear the active belt in a newly entered vehicle.
		if occupied == 0 or dead == true or dead == 1 or not ped or ped == 0 then Seatbelt.reset() end
		return nil
	end
	if occupied ~= vehicle then return nil end
	local networkId, model = NetworkGetNetworkIdFromEntity(vehicle), GetEntityModel(vehicle)
	if currentPed ~= ped or currentVehicle ~= vehicle or currentNetworkId ~= networkId or currentModel ~= model then
		Seatbelt.reset()
		currentPed, currentVehicle = ped, vehicle
		currentNetworkId, currentModel = networkId, model
		if unsupported[GetVehicleClass(vehicle)] then fastened = nil else fastened = false end
		if fastened ~= nil then
            flyBaseline = yes(GetPedConfigFlag(ped, flyThroughWindscreen, true))
            if Vehicle.Impact then Vehicle.Impact.prepareOccupant(ped)end
        end
	end
	if fastened ~= nil then
		-- Scripted crash handling owns ejection for every seat. Disable the competing native path.
		local expected = false
		if yes(GetPedConfigFlag(ped, flyThroughWindscreen, true)) ~= expected then
			SetPedConfigFlag(ped, flyThroughWindscreen, expected)
		end
		flyApplied = expected
	end
	return fastened
end

AddEventHandler('volia:vehicle:seatbelt:toggle', function()
	if not Volia.UI.isGameplayInputAvailable() then return end
	if pending then Volia.Cooldowns.checkAction(Vehicle.actionCooldownKey); return end
	local ped = PlayerPedId()
	local vehicle = GetVehiclePedIsIn(ped, false)
	local value = Seatbelt.state(ped, vehicle)
	if value == nil or not Volia.Cooldowns.tryAction(Vehicle.actionCooldownKey, Vehicle.actionCooldownMilliseconds) then return end
	local networkId = NetworkGetNetworkIdFromEntity(vehicle)
	local model = GetEntityModel(vehicle)
	if not networkId or networkId == 0 then
		return Volia.UI.send({type='ui:notification',payload={type='error',title='Пасок безпеки',message='Транспорт недоступний для синхронізації.'}})
	end
	pending = true
	local version = generation
	if not Volia.Player.Actions.allows('vehicle:seatbelt') then pending=false;return end
	-- The shared transport retries this same operation until its terminal result.
	Volia.UI.requestServer('vehicle-seatbelt-toggle', {networkId=networkId,fastened=value}, function(result)
		if version ~= generation then return end
		pending = false
		if PlayerPedId() ~= ped or GetVehiclePedIsIn(ped, false) ~= vehicle or not DoesEntityExist(vehicle)
			or NetworkGetNetworkIdFromEntity(vehicle) ~= networkId or GetEntityModel(vehicle) ~= model then return end
		if type(result) ~= 'table' or not result.ok or type(result.fastened) ~= 'boolean' then
			return Volia.UI.send({type='ui:notification',payload={type='error',title='Пасок безпеки',
				message=type(result)=='table' and type(result.error)=='string' and result.error or 'Не вдалося змінити стан паска.'}})
		end
		if result.cooldown then Volia.Cooldowns.notifyBlocked(); return end
		fastened = result.fastened
		if not fastened and Vehicle.Impact then Vehicle.Impact.prepareOccupant(ped)end
		Seatbelt.state(ped, vehicle)
	end)
end)

AddEventHandler('onClientResourceStop', function(resource)
	if resource == GetCurrentResourceName() then Seatbelt.reset() end
end)

AddEventHandler('volia:ui:screen:applied', function(screen)
	local nextId = type(screen) == 'table' and screen.id or nil
	if nextId ~= screenId then Seatbelt.reset() end
	screenId = nextId
end)

CreateThread(function()
	while true do
		if Volia.UI.isScreenActive('game') then
			local ped = PlayerPedId()
			local vehicle = GetVehiclePedIsIn(ped, false)
			local buckled = Seatbelt.state(ped, vehicle)
			if Vehicle.Impact then Vehicle.Impact.update(ped, vehicle, buckled) end
			if buckled == true then
				DisableControlAction(0, 75, true)
			end
			local pressed = buckled == true and IsDisabledControlJustPressed(0, 75)
				or (buckled ~= true and vehicle ~= 0 and IsControlJustPressed(0, 75))
			if yes(pressed) and Volia.UI.isGameplayInputAvailable()
				and Volia.Cooldowns.try('vehicle:seatbelt:exit-warning', 3000) then
				Volia.UI.requestServer('vehicle-exit-attempt', {networkId=NetworkGetNetworkIdFromEntity(vehicle)}, function() end)
			end
			Wait((vehicle ~= 0 or (Vehicle.Impact and Vehicle.Impact.isEjecting())) and 0 or 250)
		else
			Seatbelt.reset()
			Wait(250)
		end
	end
end)
