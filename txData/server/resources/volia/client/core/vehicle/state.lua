local State, Native=Volia.Vehicle.State,Volia.Vehicle.State.Native
local entries, stopped, nonce={},false,0
local activeApplications=0
local doorSubscription
local observe
local identityKey='volia:vehicle:identity'
local function yes(value)return value==true or value==1 end
function State.isReady(entity)
	local entry=entries[entity]
	return entry~=nil and entry.ready==true and not entry.applying and entry.owner==PlayerId()
end
local function valid(entry)
	return not stopped and entries[entry.entity]==entry and yes(DoesEntityExist(entry.entity))
		and GetEntityModel(entry.entity)==entry.model and NetworkGetNetworkIdFromEntity(entry.entity)==entry.networkId
		and NetworkGetEntityOwner(entry.entity)==entry.owner
		and Entity(entry.entity).state[identityKey]==entry.identity
end
local function values(entity)
	local result={}
	for name,field in pairs(State.fields)do
		if field.persistent and name~='placement' or name=='doorMotion' then
			local value,ready=State.read(entity,name);if not ready then return nil end
			result[name]=value
		end
	end
	return result
end
local function capture(entry,appearance)
	local result={condition=Native.condition(entry.entity),fuel=Native.fuel(entry.entity),equipment=Native.equipment(entry.entity)}
	if appearance then result.appearance=Native.appearance(entry.entity)end
	return result
end
local function send(entry,patch)
	entry.pending={patch=State.copy(patch),sent=GetGameTimer()}
	TriggerServerEvent('volia:vehicle:state:observe',entry.networkId,entry.token,patch)
end
local function watchDoor(entry,command)
 if not command or entry.doorWatch==command.id then return end
 entry.doorWatch=command.id
 CreateThread(function()
  local ok,error=xpcall(function()
   local started=GetGameTimer()
   while valid(entry) and entry.doorWatch==command.id and Volia.UI.isScreenActive('game')
    and State.equal(command,State.get(entry.entity,'doorMotion'))
    and Volia.Clock.elapsed(started)<Volia.Vehicle.Doors.motionTimeoutMs do
    if State.isReady(entry.entity) and yes(NetworkHasControlOfEntity(entry.entity)) then
     local ratio=GetVehicleDoorAngleRatio(entry.entity,math.floor(command.index))
     if type(ratio)=='number' and ((command.open and ratio>=0.9) or (not command.open and ratio<=0.01))then
      -- Reuse the normal acknowledged snapshot path. Never overwrite an
      -- unacknowledged observation or a newer authoritative restore.
      if entry.pending then
       local confirmed=true
       for name,value in pairs(entry.pending.patch)do if not State.equal(value,State.get(entry.entity,name))then confirmed=false;break end end
       if confirmed then entry.pending=nil end
      end
      local data=not entry.pending and values(entry.entity)
      if data and State.equal(data,entry.applied)then observe(entry,false);return end
     end
    end
    Wait(100)
   end
  end,debug.traceback)
  if not ok then Volia.Logger.error('Vehicle door observation failed: '..tostring(error))end
 end)
end
local function apply(entry,data,baseline)
	if entry.applying or activeApplications>=2 then return false end
	entry.applying=true
	activeApplications=activeApplications+1
	CreateThread(function()
		local ok,error=xpcall(function()
			if not valid(entry) then return end
			local isOwner=entry.owner==PlayerId() and yes(NetworkHasControlOfEntity(entry.entity))
			local doorChanged=not State.equal(data.doorMotion,entry.applied.doorMotion)
			local appearanceChanged=data.appearance and not State.equal(data.appearance,entry.applied.appearance)
			local conditionChanged=data.condition and (appearanceChanged or not State.equal(data.condition,entry.applied.condition))
			if appearanceChanged and isOwner then Native.applyAppearance(entry.entity,data.appearance)end
			if conditionChanged then
				if not Native.applyCondition(entry.entity,data.condition,function()return valid(entry)end)then return end
			end
			if not valid(entry) then return end
			for _,name in ipairs({'engineRunning','lockStatus','fuel','radio','equipment'})do
				if (isOwner or name=='radio') and not State.equal(data[name],entry.applied[name]) then
					Native.applySimple(entry.entity,name,data[name])
					TriggerEvent('volia:vehicle:state:applied',entry.entity,name,data[name])
				end
			end
			entry.applied=State.copy(data)
			if isOwner then
				if baseline or conditionChanged or appearanceChanged or not entry.observed then entry.observed=capture(entry,true)end
				entry.ready=true
				-- New external entities have no stored physical sections yet.
				local initial={}
				for name,value in pairs(entry.observed)do if data[name]==nil then initial[name]=value;entry.applied[name]=State.copy(value)end end
				if baseline and next(initial)then send(entry,initial)end
				-- Capture the baseline before moving a door, so the observation loop
				-- records and confirms its actual result instead of swallowing it.
				-- Damage replay can yield. A cancelled/replaced command must not run
				-- after that wait, even though the vehicle still has the same identity.
				if doorChanged and State.equal(data.doorMotion,State.get(entry.entity,'doorMotion'))
					and (not data.doorMotion or not data.doorMotion.open or Volia.Vehicle.isUnlocked(entry.entity)) then
					Native.applySimple(entry.entity,'doorMotion',data.doorMotion)
					watchDoor(entry,data.doorMotion)
				end
			end
		end,debug.traceback)
		entry.applying=false
		activeApplications=activeApplications-1
		if not ok then
			entry.ready=false
			if not entry.warned then entry.warned=true;Volia.Logger.error('Vehicle state application failed: '..tostring(error))end
		end
	end)
	return true
end
-- Commands are interactive; do not wait for the one-second snapshot sampler.
-- Defer one tick because the bag callback can run before its value is readable.
if type(AddStateBagChangeHandler)=='function' then
	doorSubscription=AddStateBagChangeHandler(State.key('doorMotion'),nil,function(bag,_,command)
		local entity=GetEntityFromStateBagName(bag)
		local entry=entries[entity]
		if not entry then return end
		SetTimeout(0,function()
			if not valid(entry) or not State.isReady(entity) or not yes(NetworkHasControlOfEntity(entity))
				or not State.equal(command,State.get(entity,'doorMotion')) or State.equal(command,entry.applied.doorMotion)then return end
			if command and (not command.open or Volia.Vehicle.isUnlocked(entity))then
				Native.applySimple(entity,'doorMotion',command)
				watchDoor(entry,command)
			end
			entry.applied.doorMotion=State.copy(command)
		end)
	end)
end
RegisterNetEvent('volia:vehicle:state:baseline',function(networkId,request,token,identity,snapshot)
	if source~=65535 and source~='65535' then return end
	local entity=NetworkGetEntityFromNetworkId(networkId);local entry=entries[entity]
	if not entry or entry.nonce~=request or entry.owner~=PlayerId() or type(token)~='string' or type(identity)~='string'
		or not State.validateSnapshot(snapshot,entry.model) or not yes(NetworkHasControlOfEntity(entity))then return end
	-- The state bag can arrive after this event; defer until its identity arrives.
	entry.baseline={token=token,identity=identity,data=snapshot.values}
end)
observe=function(entry,full)
	local current=capture(entry,full);local patch={}
	for name,value in pairs(current)do
		if not State.equal(value,entry.observed[name])then
			local outgoing=State.copy(value)
			if name=='condition' and outgoing.deformation and entry.observed.condition and entry.applied.condition then
				-- Preserve the original saved dent at points untouched since replay.
				-- This prevents repeated respawns from accumulating approximation error.
				for i,sample in ipairs(outgoing.deformation)do
					local old=entry.observed.condition.deformation and entry.observed.condition.deformation[i]
					local saved=entry.applied.condition.deformation and entry.applied.condition.deformation[i]
					if old and saved and State.equal(sample,old)then outgoing.deformation[i]=State.copy(saved)end
				end
			end
			patch[name]=outgoing;entry.applied[name]=State.copy(outgoing)
		end
		entry.observed[name]=value
	end
	if next(patch)then send(entry,patch)
	elseif full then TriggerServerEvent('volia:vehicle:state:observe',entry.networkId,entry.token,{})end
end
CreateThread(function()
	local cycle=0
	while not stopped do
		cycle=cycle+1;local seen={}
		if Volia.UI.isScreenActive('game')then
			for _,entity in ipairs(GetGamePool('CVehicle'))do
				if yes(NetworkGetEntityIsNetworked(entity))then
					local ok,error=xpcall(function()
						seen[entity]=true
						local model,networkId,owner=GetEntityModel(entity),NetworkGetNetworkIdFromEntity(entity),NetworkGetEntityOwner(entity)
						local identity=Entity(entity).state[identityKey];local entry=entries[entity]
						if not entry or entry.model~=model or entry.networkId~=networkId or entry.owner~=owner
							or (entry.identity~=identity and not (entry.identity==nil and entry.requested) and not (entry.baseline and entry.baseline.identity==identity))then
							entry={entity=entity,model=model,networkId=networkId,owner=owner,identity=identity,applied={}}
							entries[entity]=entry
						end
						if entry.identity==nil and entry.requested then entry.identity=identity end
						if owner==PlayerId() and yes(NetworkHasControlOfEntity(entity))then
							if entry.baseline and entry.baseline.identity==identity then
								entry.identity=identity;entry.token=entry.baseline.token
								if apply(entry,entry.baseline.data,true)then entry.baseline=nil end
							elseif not entry.ready and not entry.applying then
								if not entry.requested or Volia.Clock.elapsed(entry.requested)>=3000 then
									nonce=nonce%2147483646+1;entry.nonce=nonce;entry.requested=GetGameTimer()
									TriggerServerEvent('volia:vehicle:state:begin',networkId,nonce)
								end
							elseif not entry.applying and entry.pending then
								local confirmed=true
								for name,value in pairs(entry.pending.patch)do if not State.equal(value,State.get(entity,name))then confirmed=false;break end end
								if confirmed then entry.pending=nil
								elseif Volia.Clock.elapsed(entry.pending.sent)>=3000 then
									entry.pending.sent=GetGameTimer();TriggerServerEvent('volia:vehicle:state:observe',entry.networkId,entry.token,entry.pending.patch)
								end
							elseif not entry.applying then
								local data=values(entity)
								if data then
									if not State.equal(data,entry.applied)then apply(entry,data,false)
									else observe(entry,cycle%5==0)end
								end
							end
						elseif not entry.applying then
							local data=values(entity);if data and not State.equal(data,entry.applied)then apply(entry,data,false)end
						end
					end,debug.traceback)
					if not ok then Volia.Logger.error('Vehicle state sampling failed: '..tostring(error))end
				end
				Wait(0)
			end
		end
		for entity in pairs(entries)do if not seen[entity]then entries[entity]=nil end end
		Wait(1000)
	end
end)
AddEventHandler('volia:player:character:loading',function() entries={} end)
AddEventHandler('onClientResourceStop',function(resource)
	if resource~=GetCurrentResourceName()then return end
	stopped=true;entries={}
	if doorSubscription then RemoveStateBagChangeHandler(doorSubscription)end
end)
