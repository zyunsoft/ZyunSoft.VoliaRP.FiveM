local State, Native=Volia.Vehicle.State,Volia.Vehicle.State.Native
local entries, stopped, nonce={},false,0
local Sync,Cache,Registry=State.Sync,State.Cache,Volia.Vehicle.Registry
local Queue=Sync.Queue
local activeApplications=0
local loading=false
local doorSubscription
local observe
local function yes(value)return value==true or value==1 end
function State.isReady(entity)
	local entry=entries[entity]
	return entry~=nil and entry.ready==true and not entry.applying and entry.owner==PlayerId()
end
local function valid(entry)
	return not stopped and not loading and entries[entry.entity]==entry and yes(DoesEntityExist(entry.entity))
		and GetEntityModel(entry.entity)==entry.model and NetworkGetNetworkIdFromEntity(entry.entity)==entry.networkId
		and NetworkGetEntityOwner(entry.entity)==entry.owner
		and Cache.identity(entry.entity)==entry.identity
end
local function values(entity)return Cache.values(entity)end
local function capture(entry,appearance)
	local result={condition=Native.condition(entry.entity),fuel=Native.fuel(entry.entity),equipment=Native.equipment(entry.entity)}
	if result.condition then result.condition.repairRevision=(entry.applied.condition or {}).repairRevision end
	if appearance then result.appearance=Native.appearance(entry.entity)end
	return result
end
local function acknowledged(entry)
 if not entry.pending then return true end
 for name,value in pairs(entry.pending.patch)do
  local current,ready=Cache.read(entry.entity,name)
  if not ready or not State.equal(value,current)then return false end
 end
 Queue.cancel(entry);entry.pending=nil;return true
end
local function enqueue(entry,pending,priority)
 Queue.enqueue(entry,'volia:vehicle:state:observe',{entry.networkId,entry.token,pending.patch},function()
  return valid(entry) and entry.pending==pending and entry.owner==PlayerId() and yes(NetworkHasControlOfEntity(entry.entity))
 end,function()if entry.pending==pending then pending.sent=GetGameTimer()end end,priority)
end
local function send(entry,patch,priority)
 local pending={patch=State.copy(patch)}
 entry.pending=pending;enqueue(entry,pending,priority)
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
       acknowledged(entry)
      end
      local data=not entry.pending and values(entry.entity)
      if data and State.equal(data,entry.applied)then observe(entry,false,true);return end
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
			local repair=data.condition and data.condition.repairRevision and data.condition.repairRevision~=(entry.applied.condition or {}).repairRevision
			local conditionChanged=data.condition and (appearanceChanged or not State.equal(data.condition,entry.applied.condition))
			if appearanceChanged and isOwner then Native.applyAppearance(entry.entity,data.appearance)end
			local restoreCondition=conditionChanged and isOwner and (baseline or not entry.initialized or repair or appearanceChanged)
			if restoreCondition then
				if not Native.applyCondition(entry.entity,data.condition,function()return valid(entry)end,repair)then return end
			end
			if not valid(entry) then return end
			for _,name in ipairs({'engineRunning','lockStatus','fuel','radio','equipment'})do
				if (isOwner or name=='radio') and (repair or not State.equal(data[name],entry.applied[name])) then
					Native.applySimple(entry.entity,name,data[name])
					TriggerEvent('volia:vehicle:state:applied',entry.entity,name,data[name])
				end
			end
			entry.applied=State.copy(data);entry.replica=data;entry.initialized=true
			if isOwner then
				if baseline or restoreCondition or appearanceChanged or not entry.observed then
					entry.observed=capture(entry,true);entry.sampled=GetGameTimer();entry.appearanceSampled=GetGameTimer()
				end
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
observe=function(entry,full,priority)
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
	if next(patch)then send(entry,patch,priority)end
end
local function process(record,occupied,target)
 local entity=record.entity
 local priority=occupied==entity or target==entity
 local model,networkId,owner=record.model,record.networkId,record.owner
 local identity=Cache.identity(entity);local entry=entries[entity]
 if not entry or entry.model~=model or entry.networkId~=networkId or entry.owner~=owner
  or (entry.identity~=identity and not (entry.identity==nil and entry.requested) and not (entry.baseline and entry.baseline.identity==identity))then
  if entry then Queue.cancel(entry)end
  entry={entity=entity,model=model,networkId=networkId,owner=owner,identity=identity,applied={}}
  entries[entity]=entry
 end
 if entry.identity==nil and entry.requested then entry.identity=identity end
 if priority and not entry.priority and not entry.ready then entry.requested=nil end
 entry.priority=priority
 if owner==PlayerId() and yes(NetworkHasControlOfEntity(entity))then
  if entry.baseline and entry.baseline.identity==identity then
   entry.identity=identity;entry.token=entry.baseline.token
   if apply(entry,entry.baseline.data,true)then entry.baseline=nil end
  elseif not entry.ready and not entry.applying then
   if not entry.requested or Volia.Clock.elapsed(entry.requested)>=Sync.config.retryMs then
    nonce=nonce%2147483646+1;entry.nonce=nonce;entry.requested=GetGameTimer()
    local request=nonce
    Queue.enqueue(entry,'volia:vehicle:state:begin',{networkId,request},function()
     return entries[entity]==entry and entry.nonce==request and not entry.ready and not entry.baseline and valid(entry)
      and entry.owner==PlayerId() and yes(NetworkHasControlOfEntity(entity))
    end,function()entry.requested=GetGameTimer()end,priority)
   end
  elseif not entry.applying and entry.pending then
   if not acknowledged(entry)and not entry.pending.sent and priority then enqueue(entry,entry.pending,true)
   elseif entry.pending and entry.pending.sent and Volia.Clock.elapsed(entry.pending.sent)>=Sync.config.retryMs then
    entry.pending.sent=nil;enqueue(entry,entry.pending)
   end
  elseif not entry.applying then
   local data=values(entity)
   if data then
    if data~=entry.replica and not State.equal(data,entry.applied)then apply(entry,data,false)
    else
     entry.replica=data
     local active=priority or record.speed>0.15
     local interval=active and Sync.config.activeMs or Sync.config.idleMs
     if active and not entry.active then entry.sampled=nil end
     entry.active=active
     if not entry.sampled or Volia.Clock.elapsed(entry.sampled)>=interval then
      local full=not entry.appearanceSampled or Volia.Clock.elapsed(entry.appearanceSampled)>=Sync.config.appearanceMs
      entry.sampled=GetGameTimer();if full then entry.appearanceSampled=GetGameTimer()end
      observe(entry,full)
     end
    end
   end
  end
 elseif not entry.applying then
  local data=values(entity);if data and data~=entry.replica then
   if not State.equal(data,entry.applied)then apply(entry,data,false)else entry.replica=data end
  end
 end
end
CreateThread(function()
 while not stopped do
  if not loading and Volia.UI.isScreenActive('game')then
   local work,started=0,GetGameTimer()
   local target=Volia.Targeting and Volia.Targeting.getTarget();target=target and target.entity
   local occupied=type(GetVehiclePedIsIn)=='function' and GetVehiclePedIsIn(PlayerPedId(),false) or 0
   for _,record in ipairs(Registry.list())do
    if stopped or loading or not Volia.UI.isScreenActive('game')then break end
    local ok,err=xpcall(function()process(record,occupied,target)end,debug.traceback)
    if not ok and not record.failed then record.failed=true;Volia.Logger.error('Vehicle state sampling failed: '..tostring(err))
    elseif ok then record.failed=nil end
    work=work+1
    if work>=Sync.config.frameItems or Volia.Clock.elapsed(started)>=Sync.config.frameBudgetMs then
     Wait(0);work=0;started=GetGameTimer()
    end
   end
  end
  Wait(Sync.config.workerMs)
 end
end)
Registry.onRemoved('state',function(entity)
 local entry=entries[entity];if entry then Queue.cancel(entry);entries[entity]=nil end
end)
-- The typed damage event wakes parked vehicles; fallback polling covers missing notifications.
AddEventHandler('entityDamaged',function(entity)
 local entry=entries[entity];if entry then entry.sampled=nil end
end)
AddEventHandler('volia:player:character:loading',function()loading=true;entries={};Queue.clear()end)
AddEventHandler('volia:player:character:spawned',function()loading=false end)
AddEventHandler('onClientResourceStop',function(resource)
 if resource~=GetCurrentResourceName()then return end
 stopped=true;entries={};Queue.clear()
 if doorSubscription then RemoveStateBagChangeHandler(doorSubscription)end
end)
