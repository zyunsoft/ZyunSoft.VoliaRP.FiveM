-- Domain features register trusted handlers; the core owns delivery and consent only.
local Requests = {}
Volia.ConfirmationRequests = Requests
local Connection = Volia.ServiceClient.Server.PlayerConnection
local State = Volia.Player.State
local config = Volia.UI.Contracts.confirmations
local types, pending, incoming = {}, {}, {}
local sequence, stopped = 0, false
local function elapsed(from) return (GetGameTimer()-from)%4294967296 end
local function actor(player)
	local connection=Connection.get(player)
	local id=State.getSelectedCharacterId(player)
	local screen=Volia.UI.Screens.get(player)
	local ped=GetPlayerPed(player)
	if not connection or not id or not screen or screen.id~='game' or not ped or ped==0
		or not DoesEntityExist(ped) or GetEntityHealth(ped)<=0 then return nil end
	return {player=player,connection=connection,characterId=id,ped=ped,bucket=GetPlayerRoutingBucket(player)}
end
local function current(value)
	local next=actor(value.player)
	return next and next.connection==value.connection and next.characterId==value.characterId and next.ped==value.ped and next.bucket==value.bucket
end
local function snapshot(player)
	local request=incoming[player]
	if request and not current(request.recipient) then request=nil end
	local outgoing={}
	for id,item in pairs(pending) do
		if item.initiator.player==player and current(item.initiator) then outgoing[#outgoing+1]={id=id,type=item.kind,operationId=item.operationId} end
	end
	table.sort(outgoing,function(a,b) return a.id<b.id end)
	local prompt
	if request then
		local remaining=math.max(0,config.timeoutMs-elapsed(request.started))
		prompt={id=request.id,type=request.kind,title=request.title,message=request.message,
			remainingMs=remaining,durationMs=config.timeoutMs,holdMs=config.holdMs,
			expiresAt=os.time()*1000+remaining}
	end
	return {prompt=prompt,outgoing=outgoing}
end
local function publish(player)
	local ok,failure=pcall(TriggerClientEvent,'volia:confirmations:state',player,snapshot(player))
	if not ok then Volia.Logger.error('Confirmation delivery failed: '..tostring(failure)) end
end
local function valid(request)
	if Volia.Player.Actions and (not Volia.Player.Actions.allows('confirmation',{player=request.initiator.player}) or not Volia.Player.Actions.allows('confirmation',{player=request.recipient.player}))then return false end
	if not current(request.initiator) or not current(request.recipient) then return false end
	local definition=types[request.kind]
	if not definition then return false end
	local ok,result=pcall(definition.validate,request)
	return ok and result==true
end
local function finish(request,result)
	if pending[request.id]~=request then return false end
	pending[request.id]=nil
	if incoming[request.recipient.player]==request then incoming[request.recipient.player]=nil end
	-- An old session must not deliver state to a reused source.
	if Connection.get(request.recipient.player)==request.recipient.connection then publish(request.recipient.player) end
	if Connection.get(request.initiator.player)==request.initiator.connection then publish(request.initiator.player) end
	local definition=types[request.kind]
	if definition then
		local ok,failure=pcall(definition.complete,request,result)
		if not ok then Volia.Logger.error(('Confirmation completion failed: %s'):format(tostring(failure))) end
	end
	return true
end
function Requests.register(kind,definition)
	assert(type(kind)=='string' and kind:match('^[%w_.:-]+$') and not types[kind], 'Duplicate confirmation type')
	assert(type(definition)=='table' and type(definition.validate)=='function' and type(definition.complete)=='function')
	types[kind]=definition
	return function()
		if types[kind]~=definition then return end
		local selected={}
		for _,request in pairs(pending) do if request.kind==kind then selected[#selected+1]=request end end
		for _,request in ipairs(selected) do finish(request,'cancelled') end
		types[kind]=nil
	end
end
function Requests.create(kind,options)
	if stopped or not types[kind] or type(options)~='table' then return nil,'Запит недоступний.' end
	local sender,recipient=actor(options.initiator),actor(options.recipient)
	if not sender or not recipient or sender.player==recipient.player then return nil,'Персонаж недоступний.' end
	if incoming[recipient.player] then return nil,'У цього гравця вже є активний запит. Спробуйте пізніше.' end
	if type(options.operationId)~='string' or #options.operationId<1 or #options.operationId>96 or type(options.title)~='string' or #options.title<1 or #options.title>240
		or type(options.message)~='string' or #options.message<1 or #options.message>1200 then return nil,'Некоректний запит.' end
	local request={kind=kind,initiator=sender,recipient=recipient,operationId=options.operationId,
		title=options.title,message=options.message,data=options.data,started=GetGameTimer()}
	if not valid(request) then return nil,'Контекст запиту змінився.' end
	-- No yielding between the final busy check and reservation.
	if incoming[recipient.player] then return nil,'У цього гравця вже є активний запит. Спробуйте пізніше.' end
	if not Volia.Cooldowns.try('confirmations:request',config.requestCooldownMs,sender.player) then
		return nil,'Зачекайте перед наступним запитом.'
	end
	sequence=sequence+1
	request.id=('confirm:%d:%d:%d'):format(os.time(),GetGameTimer(),sequence)
	pending[request.id],incoming[recipient.player]=request,request
	publish(recipient.player);publish(sender.player)
	return request.id
end
function Requests.cancel(id)
	return pending[id] and finish(pending[id],'cancelled') or false
end
Volia.UI.Requests.register('confirmation-snapshot',function(player,_,done) done({ok=true,state=snapshot(player)}) end)
Volia.UI.Requests.register('confirmation-hold',function(player,data,done)
	local request=incoming[player]
	if type(data)~='table' or not request or data.id~=request.id or not valid(request) then return done({ok=false,error='Запит застарів.'}) end
	if elapsed(request.started)>=config.timeoutMs then finish(request,'expired');return done({ok=false,error='Час запиту вичерпано.'}) end
	if data.held==false then request.holdStarted=nil
	elseif data.held==true then
		if not request.holdStarted then
			if not Volia.Cooldowns.try('confirmations:hold',100,player) then return done({ok=false,error='Зачекайте перед повтором.'}) end
			request.holdStarted=GetGameTimer()
		end
	else return done({ok=false,error='Некоректна відповідь.'}) end
	done({ok=true})
end)
Volia.UI.Requests.register('confirmation-answer',function(player,data,done)
	local request=incoming[player]
	if type(data)~='table' or not request or data.id~=request.id or type(data.accepted)~='boolean' then return done({ok=false,error='Запит застарів.'}) end
	if elapsed(request.started)>=config.timeoutMs then finish(request,'expired');return done({ok=false,error='Час запиту вичерпано.'}) end
	if not valid(request) then finish(request,'cancelled');return done({ok=false,error='Контекст запиту змінився.'}) end
	if data.accepted and (not request.holdStarted or elapsed(request.holdStarted)<config.holdMs) then
		return done({ok=false,error='Утримуйте дію підтвердження.'})
	end
	finish(request,data.accepted and 'accepted' or 'declined')
	done({ok=true})
end)
Volia.UI.Requests.register('confirmation-cancel',function(player,data,done)
	local request=type(data)=='table' and pending[data.id]
	if not request or request.initiator.player~=player or not current(request.initiator) then return done({ok=false,error='Запит застарів.'}) end
	finish(request,'cancelled');done({ok=true})
end)
CreateThread(function()
	while not stopped do
		local selected={}
		for _,request in pairs(pending) do selected[#selected+1]=request end
		for _,request in ipairs(selected) do
			if elapsed(request.started)>=config.timeoutMs then finish(request,'expired')
			elseif not valid(request) then finish(request,'cancelled') end
		end
		Wait(next(pending) and 250 or 1000)
	end
end)
AddEventHandler('playerDropped',function()
	local selected={}
	for _,request in pairs(pending) do
		if request.initiator.player==source or request.recipient.player==source then selected[#selected+1]=request end
	end
	for _,request in ipairs(selected) do finish(request,'cancelled') end
end)
AddEventHandler('onResourceStop',function(resource)
	if resource~=GetCurrentResourceName() then return end
	stopped=true
	local selected={};for _,request in pairs(pending) do selected[#selected+1]=request end
	for _,request in ipairs(selected) do finish(request,'cancelled') end
end)

AddEventHandler('volia:injuries:knocked',function(player)
 local selected={}
 for _,request in pairs(pending)do if request.initiator.player==player or request.recipient.player==player then selected[#selected+1]=request end end
 for _,request in ipairs(selected)do finish(request,'cancelled')end
end)
