local Vehicle = Volia.Vehicle
local Connection = Volia.ServiceClient.Server.PlayerConnection
local State = Volia.Player.State
local sessions, vehicles, serial = {}, {}, 0
Vehicle.ManeuversServer = {}
function Vehicle.ManeuversServer.isBusy(entity) return vehicles[entity] ~= nil end
function Vehicle.setManeuverPolicy(policy)
	assert(type(policy)=='function', 'Invalid maneuver policy')
	Vehicle.maneuverPolicy = policy
end
-- Pushing evaluates its outcome once per attempt. Flipping is deterministic
-- after the minigame; permission and physical placement checks still apply.
local outcomePolicy=function() return math.random(1,2)==1 end
function Vehicle.setManeuverOutcomePolicy(policy)
	assert(type(policy)=='function','Invalid maneuver outcome policy')
	outcomePolicy=policy
end
local function allowsOutcome(action, context)
	local ok,allowed=pcall(outcomePolicy,action,context.character,context.vehicle)
	return ok and allowed==true
end
local duration = {flip=30000, push=10000}
local function elapsed(now, before) return Volia.Clock.elapsed(before,now) end
local function exists(entity) return entity and entity ~= 0 and DoesEntityExist(entity) end
local function close(session)
	if Vehicle.ManeuversServer.reportEnd then Vehicle.ManeuversServer.reportEnd(session) end
	if sessions[session.player] == session then sessions[session.player] = nil end
	if vehicles[session.entity] == session then vehicles[session.entity] = nil end
	if type(Entity)=='function' and exists(session.entity) and NetworkGetEntityFromNetworkId(session.networkId)==session.entity then
		pcall(function()
			local state=Entity(session.entity).state
			local current=state['volia:vehicle:maneuver']
			if type(current)=='table' and current.id==session.id then state:set('volia:vehicle:maneuver',nil,true) end
		end)
	end
end
AddEventHandler('volia:injuries:knocked',function(player)
 local session=sessions[player]
 if session then close(session);TriggerClientEvent('volia:vehicle:maneuver:cancel',player,session.id)end
end)
function Vehicle.ManeuversServer.canEnter(entity)
	local session=vehicles[entity]
	return not session or session.action=='push'
end
-- Entry and seat transfers do not terminate pushing. The driver's running
-- engine plus accelerator signal ends the lease instead.
function Vehicle.ManeuversServer.onEntryAllowed() end
-- State bags outlive a resource restart, whereas these sessions do not.
-- Remove only this feature's stale markers once at startup.
if type(GetAllVehicles)=='function' and type(Entity)=='function' then
	for _, entity in ipairs(GetAllVehicles()) do
		if exists(entity) then
			pcall(function()
				local state=Entity(entity).state
				if state['volia:vehicle:maneuver'] ~= nil then state:set('volia:vehicle:maneuver',nil,true) end
			end)
		end
	end
end
AddEventHandler('onResourceStop',function(resource)
	if resource~=GetCurrentResourceName() then return end
	local pending={}
	for _, session in pairs(sessions) do pending[#pending+1]=session end
	for _, session in ipairs(pending) do close(session) end
end)
local function playerCharacter(player)
	local connection, screen = Connection.get(player), Volia.UI.Screens.get(player)
	if not connection or not screen or screen.id ~= 'game' then return nil end
	local id = State.getSelectedCharacterId(player)
	for _, character in ipairs(connection.characters or {}) do
		if character.id == id and tonumber(character.status)==2 then return character, connection end
	end
end
local function upright(entity)
	local ok, rotation = pcall(GetEntityRotation, entity, 2)
	if not ok or not rotation or type(rotation.x)~='number' or type(rotation.y)~='number' or type(rotation.z)~='number' then return nil end
	return math.cos(math.rad(rotation.x))*math.cos(math.rad(rotation.y)), rotation
end
local function speed(entity)
	local ok, velocity = pcall(GetEntityVelocity, entity)
	if not ok or not velocity or type(velocity.x)~='number' or type(velocity.y)~='number' or type(velocity.z)~='number' then return nil end
	return math.sqrt(velocity.x^2+velocity.y^2+velocity.z^2), velocity
end
local function validate(player, networkId, action, original)
	local character, connection = playerCharacter(player)
	local ped, entity = GetPlayerPed(player), NetworkGetEntityFromNetworkId(networkId)
	if not character or not exists(ped) or not exists(entity) or GetEntityType(entity)~=2
		or GetEntityRoutingBucket(entity)~=GetPlayerRoutingBucket(player) or GetVehiclePedIsIn(ped,false)~=0 then return nil end
	if original and (original.ped~=ped or original.connection~=connection or original.characterId~=character.id or original.entity~=entity
		or original.model~=GetEntityModel(entity)) then return nil end
	if type(GetEntityHealth)=='function' and GetEntityHealth(ped)<=0 then return nil end
	local a,b = GetEntityCoords(ped),GetEntityCoords(entity)
	if action=='flip' and original and original.stage=='committing' and original.placementOrigin then
		local origin=original.placementOrigin
		if not b or (b.x-origin.x)^2+(b.y-origin.y)^2>(Vehicle.flipPlacementSearchRadius+0.1)^2
			or math.abs(b.z-origin.z)>Vehicle.flipPlacementMaximumHeightDifference+0.1 then return nil end
		b=origin
	end
	if not a or not b or (a.x-b.x)^2+(a.y-b.y)^2+(a.z-b.z)^2>64 then return nil end
	local value, rotation = upright(entity)
	local velocity, motion = speed(entity)
	if action=='push' and not original and Vehicle.SeatTransfers and not Vehicle.SeatTransfers.canEnter(entity,-1) then return nil end
	local driver=GetPedInVehicleSeat(entity,-1)
	local maxSpeed=action=='push' and original and original.stage=='pushing' and Vehicle.pushSprintSpeed+1.2 or 1.5
	-- A verified elevated placement naturally falls faster than the stationary
	-- interaction limit. Allow settling, while still rejecting horizontal motion.
	if action=='flip' and original and original.stage=='committing' and motion then
		if motion.x^2+motion.y^2>1.5^2 then return nil end
		maxSpeed=12.0
	end
	if not value or not velocity or velocity>maxSpeed or driver==nil then return nil end
	local ok, vehicleType = pcall(GetVehicleType, entity)
	if not ok or type(vehicleType)~='string' then return nil end
	-- The server validates replicated orientation. Upright automobiles additionally
	-- require the owner's wheel-contact check before any physical placement.
	if action=='flip' and (not original or original.stage=='waiting')
		and not Vehicle.needsFlip(value,false,nil) and vehicleType~='automobile' then return nil end
	if action=='push' and (vehicleType~='automobile' or value<0.75) then return nil end
	local vehicle = Vehicle.resolve(entity)
	if not vehicle then return nil end
	if Vehicle.maneuverPolicy then
		local accepted, allowed = pcall(Vehicle.maneuverPolicy, action, character, vehicle)
		if not accepted or allowed ~= true then return nil end
	end
	return {entity=entity,character=character,connection=connection,vehicle=vehicle,rotation=rotation}
end

-- Only an active, server-validated push can supply damage attribution.
function Vehicle.ManeuversServer.getPusher(entity)
 local session=vehicles[entity]
 if not session or session.action~='push' or session.stage~='pushing'
  or elapsed(GetGameTimer(),session.lastSeen)>duration.push then return end
 local context=validate(session.player,session.networkId,'push',session)
 if context then return session.player,context.character end
end

function Vehicle.ManeuversServer.reportEnd(session)
 if not session.narrated or session.reported or session.pushReported then return end
 session.reported=true
 local context=validate(session.player,session.networkId,session.action,session)
 if context then Vehicle.publishCancelled(session.player,session.action,context.character,context.vehicle,session.id) end
end

Volia.UI.Requests.register('vehicle-maneuver-begin', function(player, data, done)
	if type(data)~='table' or (data.action~='flip' and data.action~='push') or type(data.networkId)~='number'
		or data.networkId<1 or data.networkId%1~=0 then return done({ok=false,error='Некоректна дія з транспортом.'}) end
	if sessions[player] then return done({ok=false,error='Інша дія з транспортом ще триває.'}) end
	local context = validate(player,data.networkId,data.action)
	if not context then return done({ok=false,error='Транспорт або дія більше недоступні.'}) end
	if vehicles[context.entity] or (Vehicle.Locks and Vehicle.Locks.isBusy and Vehicle.Locks.isBusy(context.entity)) then
		return done({ok=false,error='Інший гравець уже взаємодіє з транспортом.'})
	end
	if not Volia.Cooldowns.try(Vehicle.actionCooldownKey,Vehicle.actionCooldownMilliseconds,player) then return done({ok=true,cooldown=true}) end
	serial=serial+1
	local session={id=('maneuver:%s:%s'):format(GetGameTimer(),serial),player=player,entity=context.entity,
		model=GetEntityModel(context.entity),networkId=data.networkId,action=data.action,characterId=context.character.id,
		ped=GetPlayerPed(player),connection=context.connection,created=GetGameTimer(),stage='started'}
	session.lastSeen=session.created
	sessions[player],vehicles[context.entity]=session,session
	if data.action=='flip' then
		if Vehicle.prepareRoleplay then Vehicle.prepareRoleplay(player) end
		Vehicle.publishCompleted(player,'flipStart',context.character,context.vehicle,session.id)
		session.narrated=true
	end
	if type(Entity)=='function' then pcall(function() Entity(context.entity).state:set('volia:vehicle:maneuver',{id=session.id,player=player,action=data.action},true) end) end
	local function expire()
		if sessions[player]~=session then return end
		local from=data.action=='push' and session.lastSeen or session.created
		if elapsed(GetGameTimer(),from)>=duration[data.action] then close(session) else SetTimeout(2000,expire) end
	end
	SetTimeout(2000,expire)
	done({ok=true,sessionId=session.id})
end)

local function getSession(player,data,action)
	local session=sessions[player]
	if not session or type(data)~='table' or data.sessionId~=session.id or session.action~=action
		or elapsed(GetGameTimer(),action=='push' and session.lastSeen or session.created)>=duration[action] then return nil end
	return session
end
Volia.UI.Requests.register('vehicle-maneuver-push-ready', function(player,data,done)
	local session=getSession(player,data,'push')
	if not session or session.stage~='started' then return done({ok=false,error='Сесія штовхання завершена.'}) end
	local context=validate(player,session.networkId,'push',session)
	if not context then close(session);return done({ok=false,error='Умови штовхання змінилися.'}) end
	if Vehicle.prepareRoleplay then Vehicle.prepareRoleplay(player) end
	Vehicle.publishCompleted(player,'push',context.character,context.vehicle,session.id)
	session.narrated=true
	if not allowsOutcome('push',context) then
		session.reported=true
		local reported=Vehicle.publishAttempt(player,'push',context.character,context.vehicle,false,nil,session.id)
		close(session)
		if not reported then return done({ok=false,error='Не вдалося повідомити результат спроби.'}) end
		return done({ok=true,allowed=false})
	end
	session.stage='pushing'
	session.lastSeen=GetGameTimer()
	local origin=GetEntityCoords(session.entity)
	session.pushOrigin={x=origin.x,y=origin.y,z=origin.z}
	local function observeMovement()
		if sessions[player]~=session or session.stage~='pushing' or session.pushReported then return end
		local current=validate(player,session.networkId,'push',session)
		if not current then return close(session) end
		local position=GetEntityCoords(session.entity)
		if (position.x-origin.x)^2+(position.y-origin.y)^2>=0.25 then
			session.pushReported=true
			Vehicle.publishAttempt(player,'push',current.character,current.vehicle,true,nil,session.id)
		else SetTimeout(100,observeMovement) end
	end
	SetTimeout(100,observeMovement)
	done({ok=true})
end)
Volia.UI.Requests.register('vehicle-maneuver-check', function(player,data,done)
	local session=getSession(player,data,'push')
	if not session or session.stage~='pushing' then return done({ok=false,error='Сесія штовхання завершена.'}) end
	if not validate(player,session.networkId,'push',session) then close(session);return done({ok=false,error='Умови штовхання змінилися.'}) end
	session.lastSeen=GetGameTimer()
	done({ok=true})
end)
RegisterNetEvent('volia:vehicle:maneuver:placed',function(networkId,sessionId,success)
	if type(networkId)~='number' or networkId<1 or networkId%1~=0
		or type(sessionId)~='string' or type(success)~='boolean' then return end
	local entity=NetworkGetEntityFromNetworkId(networkId)
	local session=vehicles[entity]
	if not session or session.id~=sessionId or session.stage~='committing'
		or NetworkGetEntityOwner(entity)~=tonumber(source) or GetEntityModel(entity)~=session.model then return end
	if session.placed or session.placementFailed then return end
	if not validate(session.player,session.networkId,'flip',session) then session.placementFailed=true;return end
	if success then session.placed=true else session.placementFailed=true end
end)
Volia.UI.Requests.register('vehicle-maneuver-flip', function(player,data,done)
	local session=getSession(player,data,'flip')
	if not session or session.stage~='started' then return done({ok=false,error='Сесію перевертання не підтверджено.'}) end
	local initial=validate(player,session.networkId,'flip',session)
	if not initial then return done({ok=false,error='Умови перевертання змінилися.'}) end
	if Vehicle.prepareRoleplay then Vehicle.prepareRoleplay(player) end
	session.stage='waiting'
	local function commit()
	if sessions[player]~=session or not getSession(player,data,'flip') then
		if sessions[player]==session then close(session) end
		return done({ok=false,error='Сесію перевертання скасовано.'})
	end
	local context=validate(player,session.networkId,'flip',session)
	if not context then close(session);return done({ok=false,error='Умови перевертання змінилися.'}) end
	if type(NetworkGetEntityOwner)=='function' and NetworkGetEntityOwner(session.entity)==-1 then close(session);return done({ok=false,error='Транспорт не синхронізований.'}) end
	local before=upright(session.entity)
	local origin=GetEntityCoords(session.entity)
	session.placementOrigin={x=origin.x,y=origin.y,z=origin.z}
	session.stage='committing'
	local function place()
		local owner=NetworkGetEntityOwner(session.entity)
		if type(owner)~='number' or owner<0 then return end
		TriggerClientEvent('volia:vehicle:maneuver:place-on-ground',owner,session.networkId,session.model,session.id,session.placementOrigin)
	end
	local ok=pcall(place)
	if not ok then close(session);return done({ok=false,error='Не вдалося перевернути транспорт.'}) end
	local started=GetGameTimer()
	local lastAttempt=started
	local function confirm()
		if sessions[player]~=session then return done({ok=false,error='Сесію перевертання скасовано.'}) end
		local character, connection = playerCharacter(player)
		if not character or connection~=session.connection or character.id~=session.characterId
			or not exists(session.entity) or NetworkGetEntityFromNetworkId(session.networkId)~=session.entity
			or GetEntityModel(session.entity)~=session.model
			or GetEntityRoutingBucket(session.entity)~=GetPlayerRoutingBucket(player) then
			close(session);return done({ok=false,error='Контекст транспорту змінився.'})
		end
		if not validate(player,session.networkId,'flip',session) then close(session);return done({ok=false,error='Умови перевертання змінилися.'}) end
		if session.placementFailed then
			session.reported=true
			Vehicle.publishAttempt(player,'flip',character,Vehicle.resolve(session.entity),false,nil,session.id)
			close(session);return done({ok=false,error='Недостатньо вільного місця для перевертання.'})
		end
		local value=upright(session.entity)
		if session.placed and elapsed(GetGameTimer(),started)>=300 and value and value>=Vehicle.flipUprightThreshold
			and (not before or before>=Vehicle.flipUprightThreshold or value>before+0.0001) then
			local vehicle=Vehicle.resolve(session.entity)
			local position=GetEntityCoords(session.entity)
			local origin=session.placementOrigin
			local relocated=origin and(position.x-origin.x)^2+(position.y-origin.y)^2>0.25 or false
			session.reported=true
			close(session)
			if vehicle then
				Vehicle.publishCompleted(player,'flip',character,vehicle,session.id)
			end
			return done({ok=true,relocated=relocated})
		end
		if elapsed(GetGameTimer(),started)>=Vehicle.flipPlacementTimeoutMilliseconds then
			session.reported=true
			Vehicle.publishAttempt(player,'flip',character,Vehicle.resolve(session.entity),false,nil,session.id,{unconfirmed=true})
			close(session);return done({ok=false,error='Не вдалося підтвердити перевертання.'})
		end
		-- Server RPC delivery can overlap an ownership transfer. Retry only while
		-- the same authorized session is alive, with a bounded deadline.
		if not session.placed and elapsed(GetGameTimer(),lastAttempt)>=750 then
			if not validate(player,session.networkId,'flip',session) then
				close(session);return done({ok=false,error='Умови перевертання змінилися.'})
			end
			lastAttempt=GetGameTimer()
			pcall(place)
		end
		SetTimeout(100,confirm)
	end
	confirm()
	end
	local remaining=math.max(0,3000-elapsed(GetGameTimer(),session.created))
	if remaining>0 then SetTimeout(remaining,commit) else commit() end
end)
Volia.UI.Requests.register('vehicle-maneuver-end', function(player,data,done)
	local session=sessions[player]
	if session and type(data)=='table' and data.sessionId==session.id then close(session) end
	done({ok=true})
end)
AddEventHandler('playerDropped',function() local session=sessions[source];if session then close(session) end end)

RegisterNetEvent('volia:vehicle:maneuver:push-input',function(id,input)
 local player=tonumber(source)
 local session=sessions[player]
 if not session or session.id~=id or session.action~='push' or session.stage~='pushing' or type(input)~='table'
  or (input.direction~=-1 and input.direction~=0 and input.direction~=1)
  or (input.steering~=-1 and input.steering~=0 and input.steering~=1)
  or type(input.sprinting)~='boolean' or type(input.reverse)~='boolean' then return end
 if session.lastInput and Volia.Clock.elapsed(session.lastInput)<50 then return end
 if not validate(player,session.networkId,'push',session) then return end
 local owner=NetworkGetEntityOwner(session.entity)
 if type(owner)~='number' or owner<1 or owner==player then return end
 session.lastInput=GetGameTimer()
 TriggerClientEvent('volia:vehicle:maneuver:push-owner-input',owner,{id=session.id,player=player,networkId=session.networkId,
  model=session.model,direction=input.direction,steering=input.steering,sprinting=input.sprinting,reverse=input.reverse})
end)
RegisterNetEvent('volia:vehicle:maneuver:driver-takeover',function(networkId,id)
 if type(networkId)~='number' or networkId<1 or networkId%1~=0 or type(id)~='string' then return end
 local entity=NetworkGetEntityFromNetworkId(networkId)
 local session=vehicles[entity]
 local player=tonumber(source)
 if not session or session.id~=id or session.action~='push' or not player
  or not GetPlayerPed(player) or GetPlayerPed(player)==0 or not DoesEntityExist(GetPlayerPed(player))
  or GetPedInVehicleSeat(entity,-1)~=GetPlayerPed(player) or Connection.get(player)==nil
  or GetPlayerRoutingBucket(player)~=GetEntityRoutingBucket(entity)
  or not DoesEntityExist(entity) or GetEntityModel(entity)~=session.model then return end
 local running=GetIsVehicleEngineRunning(entity)
 if running~=true and running~=1 then return end
 close(session)
 TriggerClientEvent('volia:vehicle:maneuver:cancel',session.player,session.id)
end)

RegisterNetEvent('volia:vehicle:maneuver:driver-handbrake',function(networkId,id,held)
 if type(networkId)~='number' or networkId<1 or networkId%1~=0 or type(id)~='string' or type(held)~='boolean' then return end
 local entity=NetworkGetEntityFromNetworkId(networkId)
 local session=vehicles[entity]
 local player=tonumber(source)
 local ped=player and GetPlayerPed(player)
 if not session or session.id~=id or session.action~='push' or not ped or ped==0
  or not DoesEntityExist(ped) or not DoesEntityExist(entity) or GetEntityModel(entity)~=session.model
  or GetPedInVehicleSeat(entity,-1)~=ped or Connection.get(player)==nil
  or GetPlayerRoutingBucket(player)~=GetEntityRoutingBucket(entity) then return end
 local previous=session.driverBrake
 if previous and previous.player==player and previous.held==held then return end
 session.driverBrake={player=player,held=held}
 local marker=Entity(entity).state['volia:vehicle:maneuver']
 if type(marker)=='table' and marker.id==session.id then
  Entity(entity).state:set('volia:vehicle:maneuver',{id=session.id,player=session.player,action='push',handbrakeDriver=session.driverBrake},true)
 end
end)
