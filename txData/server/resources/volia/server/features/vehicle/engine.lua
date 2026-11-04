local Vehicle = Volia.Vehicle
local Requests = Volia.UI.Requests
local Connection = Volia.ServiceClient.Server.PlayerConnection
local grants, reservations = {}, {}
AddEventHandler('volia:injuries:knocked',function(player)grants[player]=nil end)
local Engine = {}
Vehicle.Engine = Engine
function Engine.isBusy(entity)
 if reservations[entity] then return true end
 for _,grant in pairs(grants) do
  if grant.vehicle==entity and Volia.Clock.elapsed(grant.issued)<=10000 then return true end
 end
 return false
end
function Engine.reserve(entity)
 if Engine.isBusy(entity) then return nil end
 local token={};reservations[entity]=token
 return token,function()if reservations[entity]==token then reservations[entity]=nil end end
end
function Engine.cancel(player,token)
 local grant=grants[player]
 if grant and grant.token==token then grants[player]=nil end
end
local function engineState(entity)
	local value = GetIsVehicleEngineRunning(entity)
	if value == true or value == 1 then return true end
	if value == false or value == 0 then return false end
	return nil
end

local characterFor = Volia.Player.Context.getPlaying

local function resolveDriver(player, networkId)
	if Volia.Player.Actions and not Volia.Player.Actions.allows('vehicle',{player=player})then return nil end
	if type(networkId) ~= 'number' or networkId < 1 or networkId % 1 ~= 0 then return nil end
	local ped = GetPlayerPed(player)
	local entity = NetworkGetEntityFromNetworkId(networkId)
	if not ped or ped == 0 or not entity or entity == 0 or not DoesEntityExist(ped) or not DoesEntityExist(entity)
		or (type(GetEntityHealth)=='function' and GetEntityHealth(ped)<=0)
		or GetEntityType(entity) ~= 2 or GetPlayerRoutingBucket(player) ~= GetEntityRoutingBucket(entity)
		or GetVehiclePedIsIn(ped, false) ~= entity or GetPedInVehicleSeat(entity, -1) ~= ped then return nil end
	return Vehicle.resolve(entity)
end

-- Server-only extension point: a feature may provide an authorization policy and
-- its own result reporting. The client-facing handler never accepts options.
function Engine.request(player, data, metadata, options, done)
	options = options or {}
	if type(done) ~= 'function' then return end
	if type(metadata) ~= 'table' or type(metadata.id) ~= 'string' or #metadata.id < 1 or #metadata.id > 96
		or type(options) ~= 'table' or (options.authorize ~= nil and type(options.authorize) ~= 'function')
		or (options.report ~= nil and type(options.report) ~= 'function')
		or (options.context ~= nil and type(options.context) ~= 'table') then
		return done({ok=false, error='Некоректні параметри двигуна.'})
	end
	local character = characterFor(player)
	local vehicle = type(data) == 'table' and resolveDriver(player, data.networkId) or nil
	if not character or not vehicle or type(data.running) ~= 'boolean' then return done({ok=false, error='Транспорт або водій недоступний.'}) end
	if (reservations[vehicle.entity] and reservations[vehicle.entity]~=options.reservation)
		or (options.reservation and reservations[vehicle.entity]~=options.reservation) then
		return done({ok=false,error='З двигуном уже виконують іншу дію.'})
	end
	if Vehicle.prepareRoleplay then Vehicle.prepareRoleplay(player) end
	local previous = grants[player]
	if previous and Volia.Clock.elapsed(previous.issued) <= 10000 then
		return done({ok=false,error='Попередня дія з двигуном ще триває.'})
	end
	grants[player] = nil
	local current = engineState(vehicle.entity)
	if current == nil then return done({ok=false, error='Не вдалося перевірити стан двигуна.'}) end
	if current == data.running then return done({ok=false, error='Стан двигуна вже змінився.'}) end
	if not Volia.Cooldowns.try(Vehicle.actionCooldownKey, Vehicle.actionCooldownMilliseconds, player) then return done({ok=true, allowed=false, cooldown=true}) end
	local context = {}
	for key,value in pairs(options.context or {}) do context[key] = value end
	context.running, context.currentRunning = data.running, current
	local allowed = true
	if options.authorize then
		local ok, decision = pcall(options.authorize, character, vehicle, context)
		if not ok then return done({ok=false,error='Не вдалося перевірити доступ до двигуна.'}) end
		allowed = decision == true
	elseif data.running then allowed = Vehicle.checkPolicy('startEngine', character, vehicle, context) end
	if not allowed then
		if options.report then pcall(options.report, false, character, vehicle, data.running)
		elseif data.running then Vehicle.publishAttempt(player, 'startEngine', character, vehicle, false) end
		return done({ok=true, allowed=false})
	end
	grants[player] = {token=metadata.id, characterId=character.id, connection=Connection.get(player), vehicle=vehicle.entity, networkId=data.networkId,
		ped=GetPlayerPed(player),model=GetEntityModel(vehicle.entity), running=data.running, issued=GetGameTimer(), report=options.report}
	done({ok=true, allowed=true, token=metadata.id})
end

Requests.register('vehicle-engine-request', function(player, data, done, metadata)
	Engine.request(player, data, metadata, nil, done)
end)

Requests.register('vehicle-engine-confirm', function(player, data, done)
	local grant = grants[player]
	if type(data) ~= 'table' or not grant or data.token ~= grant.token or grant.confirming then return done({ok=false, error='Спроба запуску застаріла.'}) end
	grant.confirming = true
	local function finish(result)
		if grants[player] == grant then grants[player] = nil end
		done(result)
	end
	local started = GetGameTimer()
	local function check()
		local character = characterFor(player)
		local vehicle = resolveDriver(player, grant.networkId)
		if grants[player] ~= grant or GetPlayerPed(player)~=grant.ped or not character or character.id ~= grant.characterId or Connection.get(player) ~= grant.connection or not vehicle or vehicle.entity ~= grant.vehicle or GetEntityModel(vehicle.entity) ~= grant.model
			or Volia.Clock.elapsed(grant.issued) > 10000 then
			return finish({ok=false, error='Контекст транспорту змінився.'})
		end
		local current = engineState(vehicle.entity)
		if current == nil then return finish({ok=false, error='Не вдалося перевірити стан двигуна.'}) end
		if current == grant.running then
			if not grant.reported then Engine.report(player,grant,character,vehicle) end
			return finish({ok=true})
		end
		local timeout = grant.running and 5000 or 2000
		if Volia.Clock.elapsed(started) >= timeout then
			if not grant.reported then
				grant.reported=true
				if grant.report then pcall(grant.report,false,character,vehicle,grant.running,{unconfirmed=true})
				else Vehicle.publishAttempt(player,grant.running and 'startEngine' or 'stopEngine',character,vehicle,false,nil,grant.token,{unconfirmed=true}) end
			end
			return finish({ok=false, error='Не вдалося підтвердити стан двигуна.'})
		end
		SetTimeout(100, check)
	end
	check()
end)
AddEventHandler('playerDropped', function() grants[tonumber(source)] = nil end)

function Engine.report(player,grant,character,vehicle)
 if grant.reported then return end
 grant.reported=true
 Vehicle.State.set(vehicle.entity,'engineRunning',grant.running)
 if grant.running and Vehicle.Alarm then Vehicle.Alarm.stop(vehicle.entity) end
 if grant.report then pcall(grant.report,true,character,vehicle,grant.running)
 elseif grant.running then
  Vehicle.publishAttempt(player,'startEngine',character,vehicle,true,nil,grant.token)
 else Vehicle.publishCompleted(player,'stopEngine',character,vehicle,grant.token) end
end
function Engine.flush(player)
 local grant=grants[player]
 if not grant or grant.reported or not grant.confirming then return end
 local character,vehicle=characterFor(player),resolveDriver(player,grant.networkId)
 if character and character.id==grant.characterId and Connection.get(player)==grant.connection
  and GetPlayerPed(player)==grant.ped and vehicle and vehicle.entity==grant.vehicle and GetEntityModel(vehicle.entity)==grant.model
  and Volia.Clock.elapsed(grant.issued)<=10000 and engineState(vehicle.entity)==grant.running then
  Engine.report(player,grant,character,vehicle)
 end
end
