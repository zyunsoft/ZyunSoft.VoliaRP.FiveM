local Vehicle, UI = Volia.Vehicle, Volia.UI
local Connection = Volia.ServiceClient.Server.PlayerConnection
local config = UI.Contracts.vehicleSeats
local operations, actors, reservations = {}, {}, {}
local sequence=0
local Transfers = {}
Vehicle.SeatTransfers = Transfers
local function elapsed(time) return Volia.Clock.elapsed(time) end
local character = Volia.Player.Context.getPlaying
local function actor(player,vehicle)
	local value,connection=character(player)
	local ped=GetPlayerPed(player)
	if not value or not ped or ped==0 or not DoesEntityExist(ped)
		or GetEntityHealth(ped)<=0 or GetVehiclePedIsIn(ped,false)~=vehicle
		or GetPlayerRoutingBucket(player)~=GetEntityRoutingBucket(vehicle) then return nil end
	return {player=player,ped=ped,character=value,connection=connection}
end
local function seatOf(vehicle,ped)
	for seat=-1,15 do if GetPedInVehicleSeat(vehicle,seat)==ped then return seat end end
end
local function current(op,a)
	if not DoesEntityExist(op.vehicle) then return false end
	local next=actor(a.player,op.vehicle)
	return next and next.connection==a.connection and next.character.id==a.character.id and next.ped==a.ped
end
local function valid(op,initial)
	if operations[op.id]~=op or not DoesEntityExist(op.vehicle)
		or GetEntityRoutingBucket(op.vehicle)~=op.bucket or NetworkGetEntityFromNetworkId(op.networkId)~=op.vehicle or GetEntityModel(op.vehicle)~=op.model then return false end
	for _,a in ipairs(op.actors) do
		if not current(op,a) or not Volia.Player.Actions.allows('vehicle:seat-transfer',{player=a.player,character=a.character})
			or (Vehicle.SeatbeltServer and Vehicle.SeatbeltServer.isFastened(a.player,op.vehicle)) then return false end
	end
	if op.expected then
		for _,a in ipairs(op.actors) do
			local seat=seatOf(op.vehicle,a.ped)
			local stage=op.stage
			if seat~=op.expected[a.ped] and not (stage and stage.actor==a and seat==stage.target) then return false end
		end
	end
	if initial then
		for _,a in ipairs(op.actors) do if seatOf(op.vehicle,a.ped)~=a.original then return false end end
	end
	return true
end
local function notify(op,message)
	for _,a in ipairs(op.actors) do
		if current(op,a) then
			Volia.Player.ActionFeedback.publish(a.player,a.character.id,op.id..':outcome',{
				type='warning',title='Пересадка',message=message,
			})
		end
	end
end
local function finish(op,message)
	if operations[op.id]~=op then return end
	local reportFailure=(op.request or op.narrated) and not op.reported
	local a=op.actors[1]
	local canReport=current(op,a) and GetEntityModel(op.vehicle)==op.model
		and NetworkGetEntityFromNetworkId(op.networkId)==op.vehicle and GetEntityRoutingBucket(op.vehicle)==op.bucket
	op.reported=true
	operations[op.id]=nil
	-- Release every reservation before delivering events or publishing chat.
	for _,a in ipairs(op.actors) do if actors[a.player]==op then actors[a.player]=nil end end
	for key,value in pairs(reservations[op.vehicle] or {}) do if value==op then reservations[op.vehicle][key]=nil end end
	if reservations[op.vehicle] and not next(reservations[op.vehicle]) then reservations[op.vehicle]=nil end
	for _,a in ipairs(op.actors) do
		if Connection.get(a.player)==a.connection then
			local ok,failure=pcall(TriggerClientEvent,'volia:vehicle:seat-transfer:end',a.player,{id=op.id})
			if not ok then Volia.Logger.error('Seat transfer delivery failed: '..tostring(failure)) end
		end
	end
	local ok,failure=pcall(function()
		if reportFailure and canReport then
			local a=op.actors[1]
			-- Both participants receive the factual outcome below through the shared feedback service.
			Vehicle.publishAttempt(a.player,op.actors[2] and 'seatSwap' or 'seatTransfer',a.character,Vehicle.resolve(op.vehicle),false,nil,op.id,{seat=op.target,cancelled=message==nil,feedback=false})
		end
		if message then notify(op,message) end
	end)
	if not ok then Volia.Logger.error('Seat transfer feedback failed: '..tostring(failure)) end
end
local function guarded(op,action)
	local ok,failure=xpcall(action,debug.traceback)
	if not ok then
		Volia.Logger.error('Seat transfer failed: '..tostring(failure))
		finish(op,'Не вдалося завершити пересадку.')
	end
	return ok
end
local function canMove(op)
	return GetEntitySpeed(op.vehicle)<=config.maximumTransferSpeed
		and (not Vehicle.ManeuversServer or Vehicle.ManeuversServer.canEnter(op.vehicle))
end
function Transfers.cancelActor(player)
	local op=actors[player]
	if op then finish(op) end
end
AddEventHandler('volia:injuries:knocked',function(player)Transfers.cancelActor(player)end)
function Transfers.isActorBusy(player) return actors[player]~=nil end
function Transfers.canEnter(vehicle,seat)
	return not (reservations[vehicle] and reservations[vehicle][seat]) and not (Vehicle.EntryServer and Vehicle.EntryServer.isSeatPending(vehicle,seat))
end
local function reserve(op,seats)
	local occupied=reservations[op.vehicle] or {}
	for _,seat in ipairs(seats) do if (occupied[seat] and occupied[seat]~=op) or (Vehicle.EntryServer and Vehicle.EntryServer.isSeatPending(op.vehicle,seat)) then return false end end
	for _,seat in ipairs(seats) do occupied[seat]=op end
	reservations[op.vehicle]=occupied
	return true
end
local function step(op,a,target)
	if not valid(op,false) or not canMove(op) or GetPedInVehicleSeat(op.vehicle,target)~=0 then return false end
	op.sequence=op.sequence+1
	local stage={actor=a,from=seatOf(op.vehicle,a.ped),target=target,sequence=op.sequence,started=GetGameTimer()}
	if stage.from==nil then return false end
	if Vehicle.ManeuversServer then Vehicle.ManeuversServer.onEntryAllowed(op.vehicle,target) end
	op.stage=stage
	TriggerClientEvent('volia:vehicle:seat-transfer:step',a.player,{id=op.id,sequence=stage.sequence,
		networkId=op.networkId,model=op.model,from=stage.from,target=target})
	while elapsed(stage.started)<config.stepTimeoutMs do
		if not valid(op,false) or not canMove(op) then return false end
		if seatOf(op.vehicle,a.ped)==target then op.expected[a.ped]=target;op.stage=nil;return true end
		local occupant=GetPedInVehicleSeat(op.vehicle,target)
		if occupant~=0 and occupant~=a.ped then return false end
		Wait(50)
	end
	op.stage=nil
	return false
end
local function execute(op)
	if not valid(op,true) then return finish(op,'Контекст пересадки змінився.') end
	if GetEntitySpeed(op.vehicle)>config.maximumTransferSpeed then return finish(op,'Для пересадки зменште швидкість транспорту.') end
	if Vehicle.ManeuversServer and not Vehicle.ManeuversServer.canEnter(op.vehicle) then return finish(op,'З транспортом уже виконують іншу дію.') end
	local a,b=op.actors[1],op.actors[2]
	local spare
	if b then
		for seat=-1,op.limit do
			if seat~=a.original and seat~=b.original and GetPedInVehicleSeat(op.vehicle,seat)==0 and Transfers.canEnter(op.vehicle,seat) then spare=seat;break end
		end
		if spare==nil then return finish(op,'Для безпечного обміну потрібне вільне проміжне місце.') end
	end
	if not reserve(op,b and {a.original,b.original,spare} or {a.original,op.target}) then return finish(op,'Місце вже зарезервоване іншою пересадкою.') end
	op.phase='executing'
	op.expected={}
	for _,person in ipairs(op.actors) do op.expected[person.ped]=person.original end
	op.executionStarted=GetGameTimer()
	SetTimeout(config.stepTimeoutMs*6+1000,function()
		if operations[op.id]==op then finish(op,'Час пересадки вичерпано.') end
	end)
	CreateThread(function()
	 guarded(op,function()
		local success
		if b then success=step(op,a,spare) and step(op,b,a.original) and step(op,a,b.original)
		else success=step(op,a,op.target) end
		if success and valid(op,false) then
			for _,person in ipairs(op.actors) do
				local target=person==a and op.target or a.original
				if seatOf(op.vehicle,person.ped)~=target then success=false end
			end
		else success=false end
		if not success then
			-- Return only into a genuinely vacant seat. Never displace a third party.
			if operations[op.id]==op and valid(op,false) then
				if b and seatOf(op.vehicle,b.ped)~=b.original and GetPedInVehicleSeat(op.vehicle,b.original)==0 then step(op,b,b.original) end
				if seatOf(op.vehicle,a.ped)~=a.original and GetPedInVehicleSeat(op.vehicle,a.original)==0 then step(op,a,a.original) end
			end
			return finish(op,'Не вдалося завершити пересадку. Місця перевірено повторно.')
		end
		local vehicle=Vehicle.resolve(op.vehicle)
		local reported
		op.reported=true
		if b then
			op.reported=true
			reported=Vehicle.publishAttempt(a.player,'seatSwap',a.character,vehicle,true,nil,op.id,{seat=op.target})
		else
			reported=Vehicle.publishCompleted(a.player,'seatTransfer',a.character,vehicle,op.id,{seat=seatOf(op.vehicle,a.ped)})
		end
		if reported then finish(op) else finish(op,'Пересадку завершено, але не вдалося опублікувати повідомлення в чаті.') end
	 end)
	end)
end
-- One shared timed phase per operation, after consent and before any seat moves.
local function beginTransfer(op)
 if not valid(op,true) then return finish(op,'Контекст пересадки змінився.') end
 if GetEntitySpeed(op.vehicle)>config.maximumTransferSpeed then return finish(op,'Для пересадки зменште швидкість транспорту.') end
 if not canMove(op) or not reserve(op,{op.actors[1].original,op.target}) then return finish(op,'Місце або транспорт уже зайняті іншою дією.') end
 for _,person in ipairs(op.actors) do if Vehicle.prepareRoleplay then Vehicle.prepareRoleplay(person.player) end end
 Vehicle.publishCompleted(op.actors[1].player,op.actors[2] and 'seatSwapStart' or 'seatTransferStart',op.actors[1].character,Vehicle.resolve(op.vehicle),op.id)
 op.narrated=true
 op.phase='progress';op.progressStarted=GetGameTimer();op.progressReady={}
 for _,person in ipairs(op.actors)do
  TriggerClientEvent('volia:vehicle:seat-transfer:progress',person.player,{id=op.id,networkId=op.networkId,model=op.model,from=person.original})
 end
 local function watch()
  if operations[op.id]~=op or op.phase~='progress' then return end
  guarded(op,function()
   if not valid(op,true) or not canMove(op)
    or (not op.actors[2] and GetPedInVehicleSeat(op.vehicle,op.target)~=0)then return finish(op,'Умови пересадки змінилися.') end
   if elapsed(op.progressStarted)>=config.progressTimeoutMs then return finish(op,'Час пересадки вичерпано.') end
   SetTimeout(100,watch)
  end)
 end
 SetTimeout(100,watch)
end
Volia.UI.Requests.register('vehicle-seat-transfer-progress',function(player,data,done)
 local op=type(data)=='table' and actors[player]
 if not op or data.id~=op.id or op.phase~='progress' or type(data.success)~='boolean' then return done({ok=false,cancelled=true})end
 local ok=guarded(op,function()
  if not data.success then finish(op);return done({ok=true,cancelled=true})end
  if elapsed(op.progressStarted)<config.progressDurationMs or elapsed(op.progressStarted)>=config.progressTimeoutMs
   or not valid(op,true) or not canMove(op)then finish(op);return done({ok=false,cancelled=true})end
  op.progressReady[player]=true
  local ready=true
  for _,person in ipairs(op.actors)do if not op.progressReady[person.player]then ready=false end end
  if ready then execute(op)end
  done({ok=true})
 end)
 if not ok then done({ok=false,cancelled=true})end
end)
Volia.ConfirmationRequests.register('vehicle.seat-swap',{
	validate=function(request)
		local op=request.data
		return type(op)=='table' and valid(op,true) and op.phase=='waiting'
	end,
	complete=function(request,result)
		local op=request.data
		if operations[op.id]~=op then return end
		if result=='accepted' then guarded(op,function() beginTransfer(op) end)
		else finish(op,result=='declined' and 'Обмін місцями відхилено.' or result=='expired' and 'Час очікування відповіді вичерпано.' or 'Обмін місцями скасовано.') end
	end,
})
Volia.UI.Requests.register('vehicle-seat-transfer-request',function(player,data,done,metadata)
	if type(data)~='table' or type(data.networkId)~='number' or data.networkId<1 or data.networkId%1~=0
		or type(data.seat)~='number' or data.seat%1~=0 or data.seat< -1 or data.seat>15 then return done({ok=false,error='Некоректне місце.'}) end
	local vehicle=NetworkGetEntityFromNetworkId(data.networkId)
	if not vehicle or vehicle==0 or not DoesEntityExist(vehicle) or GetEntityType(vehicle)~=2 then return done({ok=false,error='Транспорт недоступний.'}) end
	local a=actor(player,vehicle)
	if not a then return done({ok=false,error='Персонаж не перебуває в цьому транспорті.'}) end
	if actors[player] then return done({ok=false,error='Попередня пересадка ще триває.'}) end
	local ok,count=pcall(function() return GetVehicleModelNumberOfSeats(GetEntityModel(vehicle)) end)
	-- The GTA model-seat native is client-only on some artifacts. A bounded hint
	-- selects candidates; each client checks real seats and the server observes the result.
	if not ok then count=type(data.seatLimit)=='number' and data.seatLimit%1==0 and data.seatLimit>=-1 and data.seatLimit<=15 and data.seatLimit+2 or nil end
	if type(count)~='number' or count<1 or data.seat>math.min(15,count-2) then return done({ok=false,error='Цього місця немає у транспорті.'}) end
	a.original=seatOf(vehicle,a.ped)
	if a.original==nil or a.original==data.seat then return done({ok=false,error='Ви вже на цьому місці.'}) end
	if Vehicle.SeatbeltServer.isFastened(player,vehicle) then return done({ok=false,error='Спочатку відстебніть пасок безпеки.'}) end
	if not Volia.Cooldowns.try(Vehicle.actionCooldownKey,Vehicle.actionCooldownMilliseconds,player) then return done({ok=false,cooldown=true}) end
	local occupant=GetPedInVehicleSeat(vehicle,data.seat)
	local b
	if occupant~=0 then
		for _,id in ipairs(GetPlayers()) do
			local candidate=tonumber(id)
			if GetPlayerPed(candidate)==occupant then b=actor(candidate,vehicle);break end
		end
		if not b then return done({ok=false,error='Місце зайняте. NPC не можна висадити.'}) end
		if actors[b.player] then return done({ok=false,error='Цей гравець уже бере участь у пересадці.'}) end
		if Vehicle.SeatbeltServer.isFastened(b.player,vehicle) then return done({ok=false,error='Пасажир має спочатку відстебнути пасок безпеки.'}) end
		b.original=data.seat
	end
	sequence=sequence+1
	local op={id=('seat:%d:%d:%d'):format(player,GetGameTimer(),sequence),vehicle=vehicle,networkId=data.networkId,model=GetEntityModel(vehicle),bucket=GetEntityRoutingBucket(vehicle),limit=math.min(15,count-2),
		target=data.seat,actors=b and {a,b} or {a},phase=b and 'waiting' or 'executing',sequence=0}
	operations[op.id]=op;actors[player]=op;if b then actors[b.player]=op end
	local completed=false
	local safe=guarded(op,function()
	if b then
		local spare=false
		for seat=-1,op.limit do if GetPedInVehicleSeat(vehicle,seat)==0 and Transfers.canEnter(vehicle,seat) then spare=true;break end end
		if not spare then finish(op);return done({ok=false,error='Для безпечного обміну потрібне вільне проміжне місце.'}) end
		local name=Volia.Player.Chat.displayName(a.character.id,a.character.firstName,a.character.lastName,a.character.gender,b.character.id)
		local request,error=Volia.ConfirmationRequests.create('vehicle.seat-swap',{initiator=player,recipient=b.player,operationId=op.id,
			title='Обмін місцями',message=name..' пропонує помінятися місцями у транспорті.',data=op})
		if not request then finish(op);return done({ok=false,error=error}) end
		op.request=request
	else beginTransfer(op) end
	completed=true
	done({ok=true})
	end)
	if not safe and not completed then done({ok=false,error='Не вдалося розпочати пересадку.'}) end
end)
Volia.UI.Requests.register('vehicle-seat-transfer-step',function(player,data,done)
	local op=type(data)=='table' and operations[data.id]
	local stage=op and op.stage
	if not stage or stage.actor.player~=player or stage.sequence~=data.sequence or stage.issued
		or elapsed(stage.started)>=config.stepTimeoutMs or not valid(op,false) or not canMove(op)
		or seatOf(op.vehicle,stage.actor.ped)~=stage.from or GetPedInVehicleSeat(op.vehicle,stage.target)~=0 then
		return done({ok=false,error='Крок пересадки застарів.'})
	end
	stage.issued=true
	done({ok=true})
end)
AddEventHandler('onResourceStop',function(resource)
	if resource~=GetCurrentResourceName() then return end
	local selected={};for _,op in pairs(operations) do selected[#selected+1]=op end
	for _,op in ipairs(selected) do finish(op) end
end)
