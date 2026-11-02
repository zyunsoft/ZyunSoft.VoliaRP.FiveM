-- Серверна частина NUI-транспорту. Функція володіє операцією і викликає done лише
-- після визначення результату. Опитування та повторні запити приєднуються до тієї самої операції.
local UI = Volia.UI
local policy = UI.Contracts.transport
local Requests = {}
UI.Requests = Requests
local handlers, sessions, lifecycles = {}, {}, {}

-- timeoutMs bounds the wait, not the side effect. By default, unknown outcomes
-- remain serialized. cancel(context) may return true only after the feature has
-- invalidated its workers and can guarantee that no later mutation will run.
-- Async workers may use metadata.isActive() as their cancellation fence.
function Requests.register(name, handler, options)
	assert(UI.Contracts.operations[name] and UI.Contracts.operations[name].target ~= 'client' and not handlers[name], 'Невідома або повторна операція UI: ' .. name)
	options=options or {}
	assert(type(options)=='table' and (options.timeoutMs==nil or (type(options.timeoutMs)=='number' and options.timeoutMs>=1 and options.timeoutMs<=2147483647 and options.timeoutMs%1==0)), 'Invalid UI operation timeout')
	assert(options.cancel==nil or type(options.cancel)=='function','Invalid UI cancellation policy')
	handlers[name] = handler
	lifecycles[name]=options
end

-- Read-only bootstrap: operation timestamps use the same authority as expiry.
RegisterNetEvent(policy.clockRequestEvent, function(id)
 local player = source
 if type(id) ~= 'string' or #id == 0 or #id > 96 then return end
 if not Volia.ServiceClient.Server.PlayerConnection.get(player) then
  return TriggerClientEvent(policy.clockResultEvent, player, id, {ok=false})
 end
 if not Volia.Cooldowns.take('ui:clock', 3, 1, player) then return end
 TriggerClientEvent(policy.clockResultEvent, player, id, {ok=true, epochMs=os.time()*1000})
end)

RegisterNetEvent(policy.requestEvent, function(packet)
	local player = source
	local connection = Volia.ServiceClient.Server.PlayerConnection.get(player)
	if type(packet) ~= 'table' or type(packet.id) ~= 'string' or #packet.id < 1 or #packet.id > 96 then return end
	local function reply(result)
		TriggerClientEvent(policy.resultEvent, player, packet.id, result)
	end
	if not connection then return reply({ok=false,error='Ігрова сесія ще не готова. Повторіть дію.'}) end
	local definition = UI.Contracts.operations[packet.name]
	if not definition or not handlers[packet.name] then return reply({ok=false, error='Невідома серверна дія.'}) end
	local encodedOk, encoded = pcall(json.encode, packet.data)
	if type(packet.data) ~= 'table' or not encodedOk or #encoded > (definition.maximumPayloadBytes or policy.maximumPayloadBytes) then
		return reply({ok=false, error='Некоректний запит.'})
	end
	local now = GetGameTimer()
	local session = sessions[player]
	if not session or session.userId ~= connection.userId then
		session = {userId=connection.userId, operations={}, groups={}}
		sessions[player] = session
		Volia.Cooldowns.clearRate('ui:requests',player)
	end
	if not Volia.Cooldowns.take('ui:requests',20,10,player) then return reply({pending=true}) end
	local hashOk, fingerprint=pcall(function() return exports[GetCurrentResourceName()]:fingerprintUiRequest(encoded) end)
	if not hashOk then return reply({ok=false,error='Некоректна структура запиту.'}) end
	local existing = session.operations[packet.id]
	if existing then
		if existing.name ~= packet.name or existing.fingerprint ~= fingerprint then
			return reply({ok=false, error='Ідентифікатор дії вже використано для іншого запиту.'})
		end
		return reply(existing.result or existing.progress or {pending=true})
	end
	local epoch = os.time()*1000
	if type(packet.createdAt) ~= 'number' or packet.createdAt ~= packet.createdAt or math.abs(epoch-packet.createdAt) > policy.retentionMs then
		return reply({ok=false, unknown=true, error='Термін отримання результату минув; сервер уже не може безпечно визначити підсумок. Перевірте стан дії перед повтором.'})
	end
	local count, pending = 0, 0
	for id, operation in pairs(session.operations) do
		if operation.finishedAt and Volia.Clock.elapsed(operation.finishedAt,now) > policy.retentionMs then
			session.operations[id] = nil
		else
			count=count+1
			if not operation.result then pending=pending+1 end
		end
	end
	if count >= policy.maximumRequests or pending >= policy.maximumPending then
		return reply({ok=false, error='Забагато запитів. Зачекайте та повторіть дію.'})
	end
	if definition.group and session.groups[definition.group] then
		return reply({ok=false, error='Попередня дія ще виконується. Дочекайтеся її завершення.'})
	end
	if Volia.Player and Volia.Player.Actions and not Volia.Player.Actions.allows('operation:'..packet.name,{player=player}) then return reply({ok=false,error='Ця дія зараз недоступна.'}) end
	local operation = {name=packet.name, fingerprint=fingerprint,startedAt=now}
	session.operations[packet.id] = operation
	if definition.group then session.groups[definition.group] = operation end
	local function done(result)
		if operation.result then return end
		assert(type(result)=='table' and type(result.ok)=='boolean', 'Операція UI має повертати фактичний результат')
		operation.result, operation.finishedAt = result, GetGameTimer()
		operation.progress=nil
		if operation.timeout then ClearTimeout(operation.timeout);operation.timeout=nil end
		if definition.group and session.groups[definition.group] == operation then session.groups[definition.group] = nil end
		if sessions[player] == session then reply(result) end
	end
	local lifecycle=lifecycles[packet.name]
	local context={id=packet.id,player=player,data=packet.data}
	function context.isActive() return not operation.result and sessions[player]==session and Volia.ServiceClient.Server.PlayerConnection.get(player)==connection end
	operation.timeout=SetTimeout(lifecycle.timeoutMs or policy.operationWaitMs,function()
		operation.timeout=nil
		if not context.isActive() then return end
		-- Only the owning feature can prove that cancellation prevents all later effects.
		if lifecycle.cancel then
			local ok,cancelled=pcall(lifecycle.cancel,context)
			if operation.result then return end
			if ok and cancelled==true then return done({ok=false,cancelled=true,error='Час виконання дії вичерпано.'}) end
			if not ok then Volia.Logger.error(('Помилка скасування дії %s: %s'):format(packet.name,tostring(cancelled))) end
		end
		-- Uncertain writes keep their ID and serialization lock until the actual outcome.
		operation.progress={ok=false,pending=true,unknown=true,error='Результат дії ще не підтверджено. Повторна перевірка стосується тієї самої дії.'}
		Volia.Logger.warn(('Очікується фактичний результат UI-дії %s.'):format(packet.name))
		reply(operation.progress)
	end)
	local ok, failure = xpcall(function() handlers[packet.name](player, packet.data, done, context) end, debug.traceback)
	if not ok then
		Volia.Logger.error(('Помилка серверної дії %s: %s'):format(packet.name, tostring(failure)))
		done({ok=false, error='Не вдалося виконати дію.'})
	end
	if not operation.result then reply(operation.progress or {pending=true}) end
end)

AddEventHandler('playerDropped', function()
	local session=sessions[source]
	for _,operation in pairs(session and session.operations or {}) do if operation.timeout then ClearTimeout(operation.timeout) end end
	sessions[source] = nil
end)
