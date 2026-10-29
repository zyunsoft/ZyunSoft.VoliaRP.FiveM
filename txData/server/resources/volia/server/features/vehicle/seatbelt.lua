local Vehicle = Volia.Vehicle
local Connection = Volia.ServiceClient.Server.PlayerConnection
local State = Volia.Player.State
local sessions = {}
local Seatbelt = {}
Vehicle.SeatbeltServer = Seatbelt
local unsupported = {bike=true,boat=true,heli=true,plane=true,train=true,submarine=true,trailer=true}

-- This FiveM setting is disabled by default and must be replicated to clients.
SetConvarReplicated('game_enableFlyThroughWindscreen', 'true')

function Seatbelt.isFastened(player, vehicle)
 local state=sessions[player]
 return state~=nil and state.fastened==true and state.connection==Connection.get(player)
  and state.characterId==State.getSelectedCharacterId(player) and state.entity==vehicle
  and DoesEntityExist(vehicle) and state.model==GetEntityModel(vehicle)
  and NetworkGetEntityFromNetworkId(state.networkId)==vehicle and GetVehiclePedIsIn(GetPlayerPed(player),false)==vehicle
end
function Seatbelt.reset(player) sessions[player] = nil end

Volia.UI.Screens.onChange(function(player, screen)
	if not screen or screen.id ~= 'game' then Seatbelt.reset(player) end
end)

Volia.UI.Requests.register('vehicle-seatbelt-toggle', function(player, data, done)
	if Vehicle.SeatTransfers and Vehicle.SeatTransfers.isActorBusy(player) then return done({ok=false,error='Спочатку завершіть пересадку.'}) end
	local connection = Connection.get(player)
	local screen = Volia.UI.Screens.get(player)
	if not connection or not screen or screen.id ~= 'game' or type(data) ~= 'table'
		or type(data.networkId) ~= 'number' or data.networkId < 1 or data.networkId % 1 ~= 0
		or type(data.fastened) ~= 'boolean' then return done({ok=false,error='Пасок недоступний.'}) end
	local selected = State.getSelectedCharacterId(player)
	local character
	for _, item in ipairs(connection.characters or {}) do
		if item.id == selected and tonumber(item.status) == 2 then character = item; break end
	end
	local ped, entity = GetPlayerPed(player), NetworkGetEntityFromNetworkId(data.networkId)
	if not character or not ped or ped == 0 or not entity or entity == 0 or not DoesEntityExist(ped) or not DoesEntityExist(entity)
		or (type(GetEntityHealth)=='function' and GetEntityHealth(ped)<=0)
		or GetEntityType(entity) ~= 2 or GetPlayerRoutingBucket(player) ~= GetEntityRoutingBucket(entity)
		or GetVehiclePedIsIn(ped, false) ~= entity then return done({ok=false,error='Транспорт недоступний.'}) end
	if unsupported[GetVehicleType(entity)] then return done({ok=false,error='У цьому транспорті немає паска безпеки.'}) end
	local vehicle = Vehicle.resolve(entity)
	if not vehicle then return done({ok=false,error='Транспорт недоступний.'}) end
	local state = sessions[player]
	if not state or state.connection ~= connection or state.characterId ~= character.id or state.entity ~= entity or state.networkId ~= data.networkId or state.model ~= GetEntityModel(entity) then
		state = {connection=connection,characterId=character.id,entity=entity,networkId=data.networkId,model=GetEntityModel(entity),fastened=false}
		sessions[player] = state
	end
	-- Reconcile after a lost response without inventing another action or message.
	if state.fastened ~= data.fastened then return done({ok=true,resync=true,fastened=state.fastened}) end
	if not Volia.Cooldowns.try(Vehicle.actionCooldownKey, Vehicle.actionCooldownMilliseconds, player) then
		return done({ok=true,cooldown=true,fastened=state.fastened})
	end
	state.fastened = not state.fastened
	Vehicle.publishCompleted(player, state.fastened and 'seatbeltOn' or 'seatbeltOff', character, vehicle)
	done({ok=true,fastened=state.fastened})
end)

AddEventHandler('playerDropped', function() Seatbelt.reset(source) end)
CreateThread(function()
	while true do
		for player, state in pairs(sessions) do
			local ped = GetPlayerPed(player)
			local screen = Volia.UI.Screens.get(player)
			if Connection.get(player) ~= state.connection or State.getSelectedCharacterId(player) ~= state.characterId
				or not screen or screen.id ~= 'game'
				or not DoesEntityExist(state.entity) or not ped or ped == 0 or not DoesEntityExist(ped)
				or (type(GetEntityHealth)=='function' and GetEntityHealth(ped)<=0)
				or NetworkGetEntityFromNetworkId(state.networkId) ~= state.entity or GetEntityModel(state.entity) ~= state.model
				or GetPlayerRoutingBucket(player) ~= GetEntityRoutingBucket(state.entity)
				or GetVehiclePedIsIn(ped, false) ~= state.entity then sessions[player] = nil end
		end
		Wait(next(sessions) and 250 or 1000)
	end
end)
