local UI = Volia.UI
local prompt, outgoing, held, started, armed = nil, {}, false, nil, true
local revision, pending, holdRevision = 0, false, 0
local function elapsed(time) return Volia.Clock.elapsed(time) end
local function state()
	local value
	if prompt then
		value={id=prompt.id,title=prompt.title,message=prompt.message,durationMs=prompt.durationMs,
			remainingMs=math.max(0,prompt.remainingMs-elapsed(prompt.received)),holdMs=prompt.holdMs,
			hold=started and math.min(1,elapsed(started)/prompt.holdMs) or 0,
			acceptKey=UI.bindingKey('volia_confirmation_accept'),declineKey=UI.bindingKey('volia_confirmation_decline')}
	end
	return {prompt=value,outgoing=#outgoing,cancelKey=UI.bindingKey('volia_confirmation_cancel')}
end
local function publish() UI.send({type='ui:confirmation-request',payload=state()}) end
local function release()
	holdRevision=holdRevision+1
	started=nil;pending=false
	if prompt then UI.requestServer('confirmation-hold',{id=prompt.id,held=false},function() end) end
end
local function receive(value)
	if type(value)~='table' then return end
	revision=revision+1
	local next=value.prompt
	if type(next)=='table' and type(next.id)=='string' and type(next.remainingMs)=='number' and type(next.holdMs)=='number' and next.holdMs>0 then
		if prompt and prompt.id==next.id then
			prompt.remainingMs=math.min(prompt.remainingMs-elapsed(prompt.received),next.remainingMs)
			prompt.received=GetGameTimer()
		else
			prompt=next;prompt.received=GetGameTimer();started=nil;pending=false;armed=not held
		end
	else prompt=nil;started=nil;pending=false;armed=not held end
	outgoing=type(value.outgoing)=='table' and value.outgoing or {}
	publish()
end
RegisterNetEvent('volia:confirmations:state',function(value) if source==65535 then receive(value) end end)
AddEventHandler('volia:confirmations:pressed',function()
	if held then return end
	held=true
	if not prompt or not armed or pending or not UI.isGameplayInputAvailable() then return end
	local id=prompt.id
	holdRevision=holdRevision+1
	local version=holdRevision
	pending=true
	UI.requestServer('confirmation-hold',{id=id,held=true},function(result)
		if not prompt or prompt.id~=id or version~=holdRevision then return end
		pending=false
		if result and result.ok and held and UI.isGameplayInputAvailable() then started=GetGameTimer()
		else release() end
	end)
end)
AddEventHandler('volia:confirmations:released',function() held=false;release();armed=true end)
local function answer(accepted)
	if not prompt or pending or not UI.isGameplayInputAvailable() then return end
	local id=prompt.id;pending=true;started=nil
	UI.requestServer('confirmation-answer',{id=id,accepted=accepted},function(result)
		if not prompt or prompt.id~=id then return end
		pending=false
		if not result or not result.ok then
			release()
			UI.send({type='ui:notification',payload={type='error',title='Запит',message=result and result.error or 'Не вдалося відповісти на запит.'}})
		end
	end)
end
AddEventHandler('volia:confirmations:decline',function() answer(false) end)
AddEventHandler('volia:confirmations:cancel',function()
	if #outgoing<1 or not UI.isGameplayInputAvailable() then return end
	UI.requestServer('confirmation-cancel',{id=outgoing[1].id},function() end)
end)
Volia.UI.callback('confirmation-state',function(_,done)
	local version=revision
	UI.requestServer('confirmation-snapshot',{},function(result)
		if version==revision and result and result.ok then receive(result.state) end
		done({ok=true,state=state()})
	end)
end)
CreateThread(function()
	while true do
		if prompt then
			if not UI.isGameplayInputAvailable() and started then release();armed=false end
			if prompt.remainingMs-elapsed(prompt.received)<=0 then prompt=nil;started=nil;pending=false;publish()
			elseif started and elapsed(started)>=prompt.holdMs then answer(true)
			else publish() end
		end
		Wait(prompt and 50 or 250)
	end
end)

AddEventHandler('volia:ui:ready',function() release();armed=not held end)
AddEventHandler('volia:player:character:loading', function()
	release()
	revision = revision + 1
	prompt, outgoing, held, armed = nil, {}, false, true
	publish()
end)
