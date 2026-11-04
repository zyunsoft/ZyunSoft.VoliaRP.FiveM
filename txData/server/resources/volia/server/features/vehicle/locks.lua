local Vehicle = Volia.Vehicle
local Connection = Volia.ServiceClient.Server.PlayerConnection
local State = Volia.Player.State
local busy, reservations = {}, {}
local Locks = {}
Vehicle.Locks = Locks
function Locks.isBusy(entity) return busy[entity] == true or reservations[entity] ~= nil end
-- Opaque server-owned reservations serialize longer interactions with L toggles.
function Locks.reserve(entity)
 if Locks.isBusy(entity) then return nil end
 local reservation={};reservations[entity]=reservation
 return reservation,function()if reservations[entity]==reservation then reservations[entity]=nil end end
end

-- Server-only entry point. Features may supply a specific target and their own
-- policy after a future operation (for example a lockpick) has completed.
-- The NUI handler below never forwards client-supplied options.
function Locks.change(player, data, options, done)
	options = options or {}
	if type(options) ~= 'table' or type(done) ~= 'function'
		or (options.targetLocked ~= nil and type(options.targetLocked) ~= 'boolean')
		or (options.authorize ~= nil and type(options.authorize) ~= 'function')
		or (options.context ~= nil and type(options.context) ~= 'table') then
		if type(done) == 'function' then done({ok=false,error='Некоректні параметри замка.'}) end
		return
	end
	local character, connection = Volia.Player.Context.getPlaying(player)
	if Volia.Player.Actions and not Volia.Player.Actions.allows('vehicle',{player=player,character=character}) then
		return done({ok=false,cancelled=true})
	end
	if not character or type(data) ~= 'table' or type(data.networkId) ~= 'number'
		or data.networkId < 1 or data.networkId % 1 ~= 0 then return done({ok=false,error='Транспорт недоступний.'}) end
	local ped, entity = GetPlayerPed(player), NetworkGetEntityFromNetworkId(data.networkId)
	if not ped or ped == 0 or not entity or entity == 0 or not DoesEntityExist(ped) or not DoesEntityExist(entity)
		or (type(GetEntityHealth)=='function' and GetEntityHealth(ped)<=0)
		or GetEntityType(entity) ~= 2 or GetPlayerRoutingBucket(player) ~= GetEntityRoutingBucket(entity) then
		return done({ok=false,error='Транспорт недоступний.'})
	end
	local occupied = GetVehiclePedIsIn(ped, false)
	if occupied ~= 0 and (occupied ~= entity or GetPedInVehicleSeat(entity, -1) ~= ped) then
		return done({ok=false,error='Керувати замками з салону може лише водій.'})
	end
	local a,b=GetEntityCoords(ped),GetEntityCoords(entity)
	if (a.x-b.x)^2+(a.y-b.y)^2+(a.z-b.z)^2 > 64 then return done({ok=false,error='Транспорт надто далеко.'}) end
	if busy[entity] or (reservations[entity] and reservations[entity]~=options.reservation)
		or (options.reservation and reservations[entity]~=options.reservation) then return done({ok=false,error='Попередня дія із замком ще триває.'}) end
	local vehicle = Vehicle.resolve(entity)
	if not vehicle then return done({ok=false,error='Транспорт недоступний.'}) end
	if Vehicle.ManeuversServer and Vehicle.ManeuversServer.isBusy(entity) then return done({ok=false,error='З транспортом уже виконують іншу дію.'}) end
	if not Volia.Cooldowns.try(Vehicle.actionCooldownKey, Vehicle.actionCooldownMilliseconds, player) then return done({ok=true,allowed=false,cooldown=true}) end
	local readOk, status = pcall(GetVehicleDoorLockStatus, entity)
	if not readOk or type(status) ~= 'number' then return done({ok=false,error='Не вдалося перевірити стан замків.'}) end
	local locked = status >= 2
	if data.expectedLocked~=nil and (type(data.expectedLocked)~='boolean' or data.expectedLocked~=locked)then
		return done({ok=false,cancelled=true,error='Стан замків змінився. Повторіть дію.'})
	end
	local target = options.targetLocked
	if target == nil then target = not locked end
	if target == locked then return done({ok=true,unchanged=true,locked=locked}) end
	local context = {}
	for key,value in pairs(options.context or {}) do context[key] = value end
	context.locked, context.currentLocked = target, locked
	local allowed
	if options.authorize then
		local ok, decision = pcall(options.authorize, character, vehicle, context)
		if not ok then return done({ok=false,error='Не вдалося перевірити доступ до замка.'}) end
		allowed = decision == true
	else allowed = Vehicle.checkPolicy('toggleLocks', character, vehicle, context) end
	if Vehicle.prepareRoleplay then Vehicle.prepareRoleplay(player) end
	local details = {character=character,vehicle=vehicle,targetLocked=target}
	if not allowed then
		return done({ok=true,allowed=false}, details)
	end
	local model = GetEntityModel(entity)
	busy[entity] = true
	local applied = Vehicle.State.setLocks(entity, target and 2 or 1)
	if not applied then busy[entity]=nil; return done({ok=false,error='Не вдалося змінити стан замків.'}) end
	local started = GetGameTimer()
	local function check()
		if Volia.Player.Actions and not Volia.Player.Actions.allows('vehicle',{player=player,character=character}) then
			busy[entity]=nil; return done({ok=false,cancelled=true})
		end
		local active = Connection.get(player)
		local currentScreen = Volia.UI.Screens.get(player)
		if not active or active ~= connection or not currentScreen or currentScreen.id ~= 'game'
			or State.getSelectedCharacterId(player) ~= character.id or not DoesEntityExist(entity)
			or NetworkGetEntityFromNetworkId(data.networkId) ~= entity or GetEntityModel(entity) ~= model
			or GetPlayerPed(player) ~= ped or not DoesEntityExist(ped)
			or (type(GetEntityHealth)=='function' and GetEntityHealth(ped)<=0)
			or GetPlayerRoutingBucket(player) ~= GetEntityRoutingBucket(entity) then
			busy[entity]=nil; return done({ok=false,error='Контекст транспорту змінився.'})
		end
		local currentSeat = GetVehiclePedIsIn(ped, false)
		local a,b = GetEntityCoords(ped),GetEntityCoords(entity)
		if (currentSeat ~= 0 and (currentSeat ~= entity or GetPedInVehicleSeat(entity,-1) ~= ped))
			or (a.x-b.x)^2+(a.y-b.y)^2+(a.z-b.z)^2 > 64 then
			busy[entity]=nil; return done({ok=false,error='Контекст транспорту змінився.'})
		end
		local readOk, status = pcall(GetVehicleDoorLockStatus, entity)
		if not readOk or type(status) ~= 'number' then
			busy[entity]=nil; return done({ok=false,error='Не вдалося перевірити стан замків.'})
		end
		local actual = status >= 2
		if actual == target then
			Vehicle.State.set(entity,'lockStatus',status)
			busy[entity]=nil
			return done({ok=true,allowed=true,locked=target}, details)
		end
		if Volia.Clock.elapsed(started) >= 2000 then
			busy[entity]=nil; return done({ok=false,unconfirmed=true,error='Не вдалося підтвердити стан замків.'},details)
		end
		SetTimeout(100, check)
	end
	check()
end

Volia.UI.Requests.register('vehicle-locks-toggle', function(player, data, done)
	Locks.change(player, data, nil, function(result, details)
		if details and ((result.ok and type(result.allowed) == 'boolean') or result.unconfirmed) then
			Vehicle.publishAttempt(player, 'toggleLocks', details.character, details.vehicle, result.allowed==true, details.targetLocked,nil,{unconfirmed=result.unconfirmed})
		end
		done(result)
	end)
end)
