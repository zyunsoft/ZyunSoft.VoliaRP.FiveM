-- txAdmin owns authentication; features own actions. This registry only authorizes and dispatches.
Volia.Admin = Volia.Admin or {}
local Operator = { actions = {} }
Volia.Admin.Operator = Operator
local admins = {}
function Operator.allowed(player) return admins[tonumber(player)] == true end
function Operator.register(id, run, asynchronous)
	assert(type(id)=='string' and type(run)=='function' and not Operator.actions[id], 'Duplicate operator action')
	local entry={run=run,asynchronous=asynchronous==true}
	Operator.actions[id]=entry
	return function() if Operator.actions[id]==entry then Operator.actions[id]=nil end end
end
function Operator.notice(player, message)
	if Volia.Player.Chat and Volia.Player.Chat.notice then Volia.Player.Chat.notice(player,message,'Оператор',true) end
	Volia.Logger.debug('[Оператор] '..message)
end
local function publish(player) TriggerClientEvent('volia:operator:access',player,Operator.allowed(player)) end
-- Local server event, deliberately not registered as a network event.
AddEventHandler('txAdmin:events:adminAuth', function(data)
	if type(data)~='table' then return end
	local id=tonumber(data.netid)
	if id==-1 then
		for player in pairs(admins) do admins[player]=nil;publish(player) end
	elseif id and id>0 and id%1==0 then admins[id]=data.isAdmin==true or nil;publish(id) end
end)
AddEventHandler('playerDropped',function() admins[tonumber(source)]=nil end)
AddEventHandler('onResourceStart',function(resource)
	if resource==GetCurrentResourceName() then TriggerClientEvent('txcl:reAuth',-1) end
end)
Volia.UI.Requests.register('operator-state',function(player,_,done) done({ok=true,allowed=Operator.allowed(player)}) end)
Volia.UI.Requests.register('operator-action',function(player,data,done,operation)
	if not Operator.allowed(player) then return done({ok=false,error='Доступно лише операторам txAdmin.'}) end
	if not Volia.Cooldowns.try('operator:action',1000,player) then return done({ok=false,cooldown=true}) end
	local run=type(data.action)=='string' and Operator.actions[data.action]
	if not run then return done({ok=false,error='Дія оператора недоступна.'}) end
	run.run(player,data,done,operation)
	if not run.asynchronous then done({ok=true}) end
end)

Operator.register('appearance-inspect',function(player)
	TriggerClientEvent('volia:operator:appearance-inspect',player)
	Operator.notice(player,'Дані зовнішності виведено у F8.')
end)

Operator.register('voice-inspect',function(player)
	TriggerClientEvent('volia:operator:voice-inspect',player)
	Operator.notice(player,'Перевірка голосу: протягом 10 секунд утримуйте кнопку голосового чату. Результат буде у F8.')
end)

Operator.register('vehicle-inspect',function(player)
	TriggerClientEvent('volia:operator:vehicle-inspect',player)
end)
