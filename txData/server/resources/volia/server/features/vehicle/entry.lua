local Vehicle = Volia.Vehicle
local Connection = Volia.ServiceClient.Server.PlayerConnection
local State = Volia.Player.State
local grants = {}
AddEventHandler('volia:injuries:knocked',function(player)grants[player]=nil end)
Vehicle.EntryServer = {}
function Vehicle.EntryServer.isSeatPending(vehicle,seat)
 for player,grant in pairs(grants) do
  if grant.entity==vehicle and grant.seat==seat and Connection.get(player)==grant.connection
   and State.getSelectedCharacterId(player)==grant.characterId and GetPlayerPed(player)==grant.ped
   and GetEntityModel(vehicle)==grant.model then return true end
 end
 return false
end

Volia.UI.Requests.register('vehicle-enter-request', function(player, data, done, metadata)
	local connection = Connection.get(player)
	local screen = Volia.UI.Screens.get(player)
	if not connection or not screen or screen.id ~= 'game' or type(data) ~= 'table'
		or type(data.networkId) ~= 'number' or data.networkId < 1 or data.networkId % 1 ~= 0
		or type(data.seat) ~= 'number' or data.seat % 1 ~= 0 or data.seat < -1 or data.seat > 15 then
		return done({ok=false, error='Посадка недоступна.'})
	end
	local selected = State.getSelectedCharacterId(player)
	local character
	for _, item in ipairs(connection.characters or {}) do
		if item.id == selected and tonumber(item.status) == 2 then character = item; break end
	end
	local ped = GetPlayerPed(player)
	local entity = NetworkGetEntityFromNetworkId(data.networkId)
	if not character or not ped or ped == 0 or not entity or entity == 0 or not DoesEntityExist(ped) or not DoesEntityExist(entity)
		or (type(GetEntityHealth)=='function' and GetEntityHealth(ped)<=0)
		or GetEntityType(entity) ~= 2 or GetPlayerRoutingBucket(player) ~= GetEntityRoutingBucket(entity)
		or GetVehiclePedIsIn(ped, false) ~= 0 then
		return done({ok=false, error='Транспорт або місце недоступні.'})
	end
	local seatsOk, seatCount = pcall(function() return GetVehicleModelNumberOfSeats(GetEntityModel(entity)) end)
	if (seatsOk and (type(seatCount) ~= 'number' or seatCount < 1 or data.seat > math.min(15, math.floor(seatCount) - 2)))
		or GetPedInVehicleSeat(entity, data.seat) ~= 0 then
		return done({ok=false, error='Транспорт або місце недоступні.'})
	end
	if Vehicle.SeatTransfers and not Vehicle.SeatTransfers.canEnter(entity,data.seat) then return done({ok=false,error='Місце зарезервоване для пересадки.'}) end
	local from, to = GetEntityCoords(ped), GetEntityCoords(entity)
	local distance = (from.x-to.x)^2 + (from.y-to.y)^2 + (from.z-to.z)^2
	if distance > 64 then return done({ok=false, error='Транспорт надто далеко.'}) end
	local vehicle = Vehicle.resolve(entity)
	if not vehicle then return done({ok=false, error='Транспорт недоступний.'}) end
	if Vehicle.ManeuversServer and not Vehicle.ManeuversServer.canEnter(entity) then return done({ok=false,error='З транспортом уже виконують іншу дію.'}) end
	if Vehicle.SeatbeltServer then Vehicle.SeatbeltServer.reset(player) end
	if not Volia.Cooldowns.try(Vehicle.actionCooldownKey, Vehicle.actionCooldownMilliseconds, player) then return done({ok=true, allowed=false, cooldown=true}) end
	local status = GetVehicleDoorLockStatus(entity)
	if type(status) ~= 'number' then return done({ok=false, error='Не вдалося перевірити замки.'}) end
	local allowed = Vehicle.checkPolicy('enter', character, vehicle, {seat=data.seat,locked=status >= 2})
	if allowed and Vehicle.ManeuversServer then Vehicle.ManeuversServer.onEntryAllowed(entity,data.seat) end
	if not allowed then
		Vehicle.publishAttempt(player, 'enter', character, vehicle, false, nil, metadata.id, {seat=data.seat,locked=status>=2})
		return done({ok=true, allowed=false})
	end
	local grant = {token=metadata.id, connection=connection, characterId=character.id,
		ped=ped, entity=entity, networkId=data.networkId, model=GetEntityModel(entity), seat=data.seat}
	grants[player]=grant
	SetTimeout(15000,function() if grants[player]==grant then grants[player]=nil end end)
	done({ok=true, allowed=true, token=grant.token})
end)

-- Authorization is not seating: only the server-observed seat confirms a successful attempt.
Volia.UI.Requests.register('vehicle-enter-confirm', function(player,data,done)
	local grant=grants[player]
	if type(data)~='table' or not grant or data.token~=grant.token or type(data.seated)~='boolean' or grant.confirming then
		return done({ok=false,error='Спроба посадки застаріла.'})
	end
	grant.confirming=true
	local started=GetGameTimer()
	local function finish(result)
		if grants[player]==grant then grants[player]=nil end
		done(result)
	end
	local function check()
		local connection=Connection.get(player)
		local screen=Volia.UI.Screens.get(player)
		local ped=GetPlayerPed(player)
		if grants[player]~=grant or connection~=grant.connection or State.getSelectedCharacterId(player)~=grant.characterId
			or not screen or screen.id~='game' or ped~=grant.ped or not DoesEntityExist(ped) or not DoesEntityExist(grant.entity)
			or (type(GetEntityHealth)=='function' and GetEntityHealth(ped)<=0)
			or NetworkGetEntityFromNetworkId(grant.networkId)~=grant.entity or GetEntityModel(grant.entity)~=grant.model
			or GetPlayerRoutingBucket(player)~=GetEntityRoutingBucket(grant.entity) then
			return finish({ok=false,error='Контекст посадки змінився.'})
		end
		if grant.reported then return finish({ok=true,seated=true,reported=true}) end
		local seated=GetVehiclePedIsIn(ped,false)==grant.entity and GetPedInVehicleSeat(grant.entity,grant.seat)==ped
		if not seated and data.seated then
			if Volia.Clock.elapsed(started) < 1000 then SetTimeout(100,check);return end
			local vehicle=Vehicle.resolve(grant.entity)
			local character
			for _,item in ipairs(connection.characters or {})do if item.id==grant.characterId and tonumber(item.status)==2 then character=item;break end end
			if character and vehicle then Vehicle.publishAttempt(player,'enter',character,vehicle,false,nil,grant.token,{seat=grant.seat,unconfirmed=true}) end
			return finish({ok=false,error='Не вдалося підтвердити посадку.'})
		end
		local vehicle=Vehicle.resolve(grant.entity)
		local character
		for _,item in ipairs(connection.characters or {}) do
			if item.id==grant.characterId and tonumber(item.status)==2 then character=item;break end
		end
		if not vehicle or not character then return finish({ok=false,error='Посадка недоступна.'}) end
		local reported=Vehicle.publishAttempt(player,'enter',character,vehicle,seated,nil,grant.token,{seat=grant.seat})
		finish({ok=true,seated=seated,reported=reported==true})
	end
	check()
end)
AddEventHandler('playerDropped',function() grants[source]=nil end)

function Vehicle.EntryServer.flush(player)
 local grant=grants[player]
 if not grant or grant.reported then return end
 local screen=Volia.UI.Screens.get(player)
 local ped=GetPlayerPed(player)
 if Connection.get(player)~=grant.connection or State.getSelectedCharacterId(player)~=grant.characterId
  or not screen or screen.id~='game' or ped~=grant.ped or not DoesEntityExist(ped)
  or not DoesEntityExist(grant.entity) or GetEntityModel(grant.entity)~=grant.model
  or NetworkGetEntityFromNetworkId(grant.networkId)~=grant.entity
  or GetPlayerRoutingBucket(player)~=GetEntityRoutingBucket(grant.entity)
  or (type(GetEntityHealth)=='function' and GetEntityHealth(ped)<=0)
  or GetVehiclePedIsIn(ped,false)~=grant.entity or GetPedInVehicleSeat(grant.entity,grant.seat)~=ped then return end
 local character
 for _,item in ipairs(grant.connection.characters or {})do if item.id==grant.characterId and tonumber(item.status)==2 then character=item;break end end
 local vehicle=Vehicle.resolve(grant.entity)
 if character and vehicle then grant.reported=Vehicle.publishAttempt(player,'enter',character,vehicle,true,nil,grant.token,{seat=grant.seat})==true end
end
