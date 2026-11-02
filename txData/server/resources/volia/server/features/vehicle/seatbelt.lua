local Vehicle = Volia.Vehicle
local Connection = Volia.ServiceClient.Server.PlayerConnection
local State = Volia.Player.State
local sessions,exits = {},{}
local Seatbelt = {}
Vehicle.SeatbeltServer = Seatbelt
local unsupported = {bike=true,boat=true,heli=true,plane=true,train=true,submarine=true,trailer=true}

-- Ejection is owned by each occupant's client; avoid the competing native path.
SetConvarReplicated('game_enableFlyThroughWindscreen', 'false')

function Seatbelt.isFastened(player, vehicle)
 local state=sessions[player]
 return state~=nil and state.fastened==true and state.connection==Connection.get(player)
  and state.characterId==State.getSelectedCharacterId(player) and state.entity==vehicle
  and DoesEntityExist(vehicle) and state.model==GetEntityModel(vehicle)
  and NetworkGetEntityFromNetworkId(state.networkId)==vehicle and GetVehiclePedIsIn(GetPlayerPed(player),false)==vehicle
end
function Seatbelt.cancelExit(player)
 local attempt=exits[player];exits[player]=nil
 if not attempt then return end
 if attempt.connection==Connection.get(player) and attempt.character.id==State.getSelectedCharacterId(player)
  and GetPlayerPed(player)==attempt.ped and DoesEntityExist(attempt.entity) and GetEntityModel(attempt.entity)==attempt.model
  and NetworkGetEntityFromNetworkId(attempt.networkId)==attempt.entity and GetVehiclePedIsIn(attempt.ped,false)==attempt.entity
  and GetPlayerRoutingBucket(player)==attempt.bucket and GetEntityRoutingBucket(attempt.entity)==attempt.bucket then
  Vehicle.publishCancelled(player,'exit',attempt.character,attempt.vehicle,attempt.token)
 end
end
function Seatbelt.reset(player) sessions[player] = nil;exits[player]=nil end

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
	if Vehicle.prepareRoleplay then Vehicle.prepareRoleplay(player) end
	local target=not state.fastened
	local success=Vehicle.checkPolicy('seatbelt',character,vehicle,{fastened=target,currentFastened=state.fastened})
	if success then state.fastened=target end
	Vehicle.publishAttempt(player, target and 'seatbeltOn' or 'seatbeltOff', character, vehicle, success)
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

-- An exit TRY reports a verified result, never a random chance of defeating a belt.
Volia.UI.Requests.register('vehicle-exit-attempt', function(player, data, done, metadata)
 local connection, screen = Connection.get(player), Volia.UI.Screens.get(player)
 if not connection or not screen or screen.id~='game' or type(data)~='table'
  or type(data.networkId)~='number' or data.networkId<1 or data.networkId%1~=0 then return done({ok=false}) end
 local ped, entity = GetPlayerPed(player), NetworkGetEntityFromNetworkId(data.networkId)
 if ped==0 or entity==0 or not DoesEntityExist(ped) or not DoesEntityExist(entity)
  or GetVehiclePedIsIn(ped,false)~=entity or GetPlayerRoutingBucket(player)~=GetEntityRoutingBucket(entity)
  or (type(GetEntityHealth)=='function' and GetEntityHealth(ped)<=0) then return done({ok=false}) end
 local character
 for _,item in ipairs(connection.characters or {}) do
  if item.id==State.getSelectedCharacterId(player) and tonumber(item.status)==2 then character=item;break end
 end
 local vehicle=Vehicle.resolve(entity)
 if not character or not vehicle or exits[player]
  or not Volia.Cooldowns.try('vehicle:exit:attempt',3000,player) then return done({ok=false}) end
 if Vehicle.prepareRoleplay then Vehicle.prepareRoleplay(player) end
 local token=type(metadata)=='table' and metadata.id or nil
 if Seatbelt.isFastened(player,entity) then
  Vehicle.publishAttempt(player,'exit',character,vehicle,false,nil,token,{belt=true})
  return done({ok=true,exited=false})
 end
 local attempt={connection=connection,character=character,ped=ped,entity=entity,model=GetEntityModel(entity),networkId=data.networkId,
  bucket=GetPlayerRoutingBucket(player),vehicle=vehicle,token=token}
 exits[player]=attempt
 local model,bucket,started=GetEntityModel(entity),GetPlayerRoutingBucket(player),GetGameTimer()
 local function check()
  if exits[player]~=attempt then return done({ok=false}) end
  local active=Volia.UI.Screens.get(player)
  if Connection.get(player)~=connection or State.getSelectedCharacterId(player)~=character.id
   or GetPlayerPed(player)~=ped or not active or active.id~='game' or not DoesEntityExist(ped)
   or not DoesEntityExist(entity) or GetEntityModel(entity)~=model or NetworkGetEntityFromNetworkId(data.networkId)~=entity
   or GetPlayerRoutingBucket(player)~=bucket or GetEntityRoutingBucket(entity)~=bucket
   or (type(GetEntityHealth)=='function' and GetEntityHealth(ped)<=0) then
   exits[player]=nil;return done({ok=false})
  end
  local occupied=GetVehiclePedIsIn(ped,false)
  if occupied==entity and Volia.Clock.elapsed(started)<6000 then return SetTimeout(100,check) end
  exits[player]=nil
  -- Moving directly into another vehicle is not a completed exit onto the street.
  if occupied~=0 and occupied~=entity then return done({ok=false}) end
  local exited=occupied==0
  Vehicle.publishAttempt(player,'exit',character,vehicle,exited,nil,token)

  done({ok=true,exited=exited})
 end
 SetTimeout(100,check)
end)
AddEventHandler('playerDropped',function() exits[source]=nil end)
