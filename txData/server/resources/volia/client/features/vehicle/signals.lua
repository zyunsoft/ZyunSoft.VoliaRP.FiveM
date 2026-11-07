local Signals, UI = Volia.Vehicle.Signals, Volia.UI
local Registry=Volia.Vehicle.Registry
local Cache=Volia.Vehicle.State.Cache
local applied, pending, stopped = {}, nil, false
local function yes(value) return value==true or value==1 end

local function apply(vehicle, mode)
	if vehicle==0 or not yes(DoesEntityExist(vehicle)) or not yes(IsEntityAVehicle(vehicle))
		or not yes(NetworkGetEntityIsNetworked(vehicle)) then return end
	local previous = applied[vehicle]
	local model, networkId, owner = GetEntityModel(vehicle), NetworkGetNetworkIdFromEntity(vehicle), NetworkGetEntityOwner(vehicle)
	local clearing = mode==nil
	if clearing and (not previous or previous.model~=model or previous.networkId~=networkId) then
		applied[vehicle]=nil;return
	end
	if mode==nil then mode='off' end
	if not Signals.isMode(mode) then return end
	if not previous or previous.mode~=mode or previous.model~=model or previous.networkId~=networkId or previous.owner~=owner
		or GetVehicleIndicatorLights(vehicle)~=Signals.mask(mode) then
		SetVehicleIndicatorLights(vehicle,1,mode=='left' or mode=='hazards')
		SetVehicleIndicatorLights(vehicle,0,mode=='right' or mode=='hazards')
	end
	applied[vehicle] = not clearing and {mode=mode,model=model,networkId=networkId,owner=owner} or nil
end

local subscription = AddStateBagChangeHandler(Signals.stateKey,nil,function(bagName,_,value)
	if not stopped and UI.isScreenActive('game') then apply(GetEntityFromStateBagName(bagName),value) end
end)

-- A state bag may arrive before the entity. Reconcile streamed vehicles on discovery,
-- ownership migration and resource startup; never broadcast individual flashes.
CreateThread(function()
	while not stopped do
		if UI.isScreenActive('game') then
			local seen = {}
			local processed, started = 0, GetGameTimer()
			for _, record in ipairs(Registry.list()) do
				local vehicle=record.entity
				if yes(NetworkGetEntityIsNetworked(vehicle)) then
					seen[vehicle]=true
					local mode = Cache.read(vehicle,'signals')
					if mode ~= nil or applied[vehicle] then apply(vehicle,mode) end
				end
				processed=processed+1
				if processed>=16 or Volia.Clock.elapsed(started)>=2 then Wait(0);processed=0;started=GetGameTimer() end
			end
			for vehicle in pairs(applied) do if not seen[vehicle] then applied[vehicle]=nil end end
		else applied={} end
		Wait(500)
	end
end)

local function toggle(signal)
	if stopped or pending or not UI.isScreenActive('game') or not UI.isGameplayInputAvailable() then return end
	local ped = PlayerPedId()
	local vehicle = GetVehiclePedIsIn(ped,false)
	if vehicle==0 or not yes(DoesEntityExist(vehicle)) or yes(IsEntityDead(ped)) or GetPedInVehicleSeat(vehicle,-1)~=ped
		or not yes(NetworkGetEntityIsNetworked(vehicle)) then return end
	local networkId = NetworkGetNetworkIdFromEntity(vehicle)
	if networkId==0 then return end
	local token = {};pending=token
	UI.requestServer('vehicle-signals-toggle',{networkId=networkId,signal=signal},function(result)
		if pending~=token then return end
		pending=nil
		if PlayerPedId()~=ped or GetVehiclePedIsIn(ped,false)~=vehicle or not UI.isScreenActive('game') then return end
		if result.cooldown then Volia.Cooldowns.notifyBlocked()
		elseif not result.ok then
			UI.send({type='ui:notification',payload={type='error',title='Транспорт',message=result.error or 'Не вдалося перемкнути поворотники.'}})
		end
	end)
end
AddEventHandler('volia:vehicle:signals:left',function() toggle('left') end)
AddEventHandler('volia:vehicle:signals:right',function() toggle('right') end)
AddEventHandler('volia:vehicle:signals:hazards',function() toggle('hazards') end)
AddEventHandler('volia:player:character:loading',function() pending=nil;applied={} end)
AddEventHandler('volia:ui:screen:applied',function(screen)
	if not screen or screen.id~='game' then pending=nil;applied={} end
end)
AddEventHandler('onClientResourceStop',function(resource)
	if resource~=GetCurrentResourceName() then return end
	stopped=true;pending=nil;applied={}
	RemoveStateBagChangeHandler(subscription)
end)
