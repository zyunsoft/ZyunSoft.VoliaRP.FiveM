local State = Volia.Vehicle.State
local leases, sequence = {}, 0
local epoch = ('%s:%s:%s'):format(os.time(),GetGameTimer(),math.random(1,2147483646))
local function identity()
	sequence=sequence+1;return epoch..':'..sequence
end
local identityKey='volia:vehicle:identity'
local function exists(entity)
	return type(entity)=='number' and entity~=0 and DoesEntityExist(entity) and GetEntityType(entity)==2
end
local function readNative(name,...)
	local fn=_ENV[name];if type(fn)~='function' then return nil end
	local ok,value=pcall(fn,...);if ok then return value end
end
local function vector(value) return value and {x=value.x,y=value.y,z=value.z} or nil end

local function publish(entity,name,value)
	local bag=Entity(entity).state;local key=State.key(name);local parts=State.fields[name].parts
	local previous=bag[key]
	if not parts or value==nil then
		if not State.equal(previous,value)then bag:set(key,State.copy(value),true)end
		if parts then
			for index in ipairs(parts)do local partKey=State.partKey(name,index);if bag[partKey]~=nil then bag:set(partKey,nil,true)end end
		end
		return
	end
	local header={transport=1,versions={}}
	for index,data in ipairs(State.split(name,value))do
		local partKey=State.partKey(name,index);local old=bag[partKey]
		local revision=type(old)=='table' and State.integer(old.revision,1,2147483647) and old.revision or 0
		if revision==0 or not State.equal(old.data,data)then
			revision=revision%2147483647+1
			bag:set(partKey,{revision=revision,data=data},true)
		end
		header.versions[index]=revision
	end
	-- Publish the commit marker last. Readers wait when any part is delayed.
	if not State.equal(previous,header)then bag:set(key,header,true)end
end

-- All authoritative writes go through this API, including feature-owned sections.
function State.set(entity,name,value,reason)
	if not exists(entity) or not State.valid(name,value) then return false end
	local previous=State.get(entity,name)
	if State.equal(previous,value) then publish(entity,name,value);return true end
	if reason~='physics' and reason~='restore' and (name=='condition' or name=='appearance' or name=='fuel' or name=='equipment') then
		leases[entity]=nil
		Entity(entity).state:set(identityKey,identity(),true)
	end
	publish(entity,name,value)
	if State.fields[name].persistent then
		TriggerEvent('volia:vehicle:state:changed',entity,name,State.copy(value),reason or 'feature')
	end
	return true
end
function State.ensureIdentity(entity)
	local value=Entity(entity).state[identityKey]
	if type(value)~='string' then value=identity();Entity(entity).state:set(identityKey,value,true) end
	return value
end
function State.sampleServer(entity,seedOnly)
	if not exists(entity) then return end
	local engine=readNative('GetIsVehicleEngineRunning',entity)
	if engine==0 or engine==1 then engine=engine==1 end
	if type(engine)=='boolean' and (not seedOnly or State.get(entity,'engineRunning')==nil) and not (Volia.Vehicle.Engine and Volia.Vehicle.Engine.isBusy(entity)) then
		State.set(entity,'engineRunning',engine,'physics')
	end
	local locks=readNative('GetVehicleDoorLockStatus',entity)
	if State.valid('lockStatus',locks) and locks~=nil and (not seedOnly or State.get(entity,'lockStatus')==nil) then State.set(entity,'lockStatus',locks,'physics') end
end

-- Stable, versioned service boundary. No network IDs or interaction leases in DTOs.
local function snapshot(entity)
	if not exists(entity) then return nil end
	local values={}
	for name,field in pairs(State.fields) do if field.persistent then values[name]=State.copy(State.get(entity,name)) end end
	local position,rotation=vector(readNative('GetEntityCoords',entity)),vector(readNative('GetEntityRotation',entity,2))
	local bucket=readNative('GetEntityRoutingBucket',entity)
	if position and rotation and bucket then values.placement={position=position,rotation=rotation,bucket=bucket} end
	if values.alarm and values.alarm.expiresAt<=os.time() then values.alarm=nil end
	return {version=State.version,model=GetEntityModel(entity),values=values}
end
function State.snapshot(entity)
	local value=snapshot(entity)
	if not value then return nil,'missing_entity' end
	if not value.values.condition or not value.values.appearance then return nil,'not_ready' end
	return value
end

-- The future service loads a DTO, spawns its model, then calls restore before
-- exposing that entity to players. Empty sections mean unavailable, not repaired.
function State.restore(entity,snapshot)
	if not exists(entity) or not State.validateSnapshot(snapshot,GetEntityModel(entity)) then return false end
	local values=State.copy(snapshot.values)
	if values.alarm and values.alarm.expiresAt<=os.time() then values.alarm=nil end
	leases[entity]=nil
	Entity(entity).state:set(identityKey,identity(),true)
	for name,field in pairs(State.fields) do
		local value;if field.persistent then value=values[name] end
		State.set(entity,name,value,'restore')
	end
	if values.lockStatus~=nil then SetVehicleDoorsLocked(entity,values.lockStatus) end
	if values.placement then
		local p,r=values.placement.position,values.placement.rotation
		SetEntityRoutingBucket(entity,values.placement.bucket)
		SetEntityCoords(entity,p.x,p.y,p.z,false,false,false,false)
		SetEntityRotation(entity,r.x,r.y,r.z,2,true)
	end
	return true
end
function State.setLocks(entity,status)
	if not exists(entity) or not State.valid('lockStatus',status) or status==nil then return false end
	local ok=pcall(SetVehicleDoorsLocked,entity,status)
	-- Confirmation remains feature-owned; a failed RPC is never saved as success.
	return ok
end

local function owner(player,networkId)
	if not State.integer(networkId,1,65535) then return nil end
	local character,connection=Volia.Player.Context.getPlaying(player)
	if not character then return nil end
	local entity=NetworkGetEntityFromNetworkId(networkId)
	if not exists(entity) or NetworkGetEntityOwner(entity)~=player
		or GetPlayerRoutingBucket(player)~=GetEntityRoutingBucket(entity) then return nil end
	return entity,character.id,connection
end
RegisterNetEvent('volia:vehicle:state:begin',function(networkId,nonce)
	local player=tonumber(source)
	if not player or not State.integer(nonce,1,2147483647) or not Volia.Cooldowns.take('vehicle:state:begin',16,8,player) then return end
	local entity,characterId,connection=owner(player,networkId);if not entity then return end
	State.ensureIdentity(entity)
	-- Surviving entities can still carry the old oversized sections after restart.
	for _,name in ipairs({'condition','appearance'})do
		local value=State.get(entity,name);if value~=nil then State.set(entity,name,value,'physics')end
	end
	State.sampleServer(entity,true)
	local lease={player=player,characterId=characterId,connection=connection,model=GetEntityModel(entity),identity=Entity(entity).state[identityKey],token=identity()}
	leases[entity]=lease
	TriggerClientEvent('volia:vehicle:state:baseline',player,networkId,nonce,lease.token,lease.identity,snapshot(entity))
end)
RegisterNetEvent('volia:vehicle:state:observe',function(networkId,token,patch)
	local player=tonumber(source)
	if not player or not Volia.Cooldowns.take('vehicle:state:observe',16,8,player) or type(patch)~='table' then return end
	local entity,characterId,connection=owner(player,networkId);local lease=entity and leases[entity]
	if not lease or lease.player~=player or lease.token~=token or lease.model~=GetEntityModel(entity)
		or lease.identity~=Entity(entity).state[identityKey] or lease.characterId~=characterId or lease.connection~=connection then return end
	-- Physics owners report observations; they cannot unlock, start, signal or move
	-- a vehicle by smuggling authoritative fields into this event.
	for name,value in pairs(patch) do
		if (name~='condition' and name~='appearance' and name~='fuel' and name~='equipment') or not State.valid(name,value) then return end
	end
	for name,value in pairs(patch) do State.set(entity,name,value,'physics') end
	State.sampleServer(entity)
end)
RegisterNetEvent('volia:vehicle:state:radio',function(networkId,station)
	local player=tonumber(source)
	if not player or station==nil or not State.valid('radio',station)
		or not State.integer(networkId,1,65535) or not Volia.Cooldowns.take('vehicle:radio',6,3,player)
		or not Volia.Player.Context.getPlaying(player) or not Volia.Player.Actions.allows('vehicle:radio',{player=player}) then return end
	local entity=NetworkGetEntityFromNetworkId(networkId);local ped=GetPlayerPed(player)
	if exists(entity) and ped~=0 and GetEntityHealth(ped)>0 and GetVehiclePedIsIn(ped,false)==entity
		and GetPlayerRoutingBucket(player)==GetEntityRoutingBucket(entity) then State.set(entity,'radio',station) end
end)
AddEventHandler('entityRemoved',function(entity) leases[entity]=nil end)
AddEventHandler('playerDropped',function()
	local player=tonumber(source)
	for entity,lease in pairs(leases) do if lease.player==player then leases[entity]=nil end end
end)
