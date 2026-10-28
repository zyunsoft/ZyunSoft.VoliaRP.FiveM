local Vehicle = Volia.Vehicle
local Connection = Volia.ServiceClient.Server.PlayerConnection
local State = Volia.Player.State

Volia.UI.Requests.register('vehicle-enter-request', function(player, data, done)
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
		or GetEntityType(entity) ~= 2 or GetPlayerRoutingBucket(player) ~= GetEntityRoutingBucket(entity)
		or GetVehiclePedIsIn(ped, false) ~= 0 then
		return done({ok=false, error='Транспорт або місце недоступні.'})
	end
	local seatsOk, seatCount = pcall(function() return GetVehicleModelNumberOfSeats(GetEntityModel(entity)) end)
	if (seatsOk and (type(seatCount) ~= 'number' or seatCount < 1 or data.seat > math.min(15, math.floor(seatCount) - 2)))
		or GetPedInVehicleSeat(entity, data.seat) ~= 0 then
		return done({ok=false, error='Транспорт або місце недоступні.'})
	end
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
	Vehicle.publishAttempt(player, 'enter', character, vehicle, allowed)
	done({ok=true, allowed=allowed})
end)
