-- Серверна частина NUI-транспорту. Функція володіє операцією і викликає done лише
-- після визначення результату. Опитування та повторні запити приєднуються до тієї самої операції.
local UI = Volia.UI
local policy = UI.Contracts.transport
local Requests = {}
UI.Requests = Requests
local handlers, sessions = {}, {}

function Requests.register(name, handler)
	assert(UI.Contracts.operations[name] and UI.Contracts.operations[name].target ~= 'client' and not handlers[name], 'Невідома або повторна операція UI: ' .. name)
	handlers[name] = handler
end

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
		session = {userId=connection.userId, operations={}, groups={}, tokens=20, updatedAt=now}
		sessions[player] = session
	end
	session.tokens = math.min(20, session.tokens + math.max(0, now-session.updatedAt)*0.01)
	session.updatedAt = now
	if session.tokens < 1 then return reply({pending=true}) end
	session.tokens = session.tokens-1
	local hashOk, fingerprint=pcall(function() return exports[GetCurrentResourceName()]:fingerprintUiRequest(encoded) end)
	if not hashOk then return reply({ok=false,error='Некоректна структура запиту.'}) end
	local existing = session.operations[packet.id]
	if existing then
		if existing.name ~= packet.name or existing.fingerprint ~= fingerprint then
			return reply({ok=false, error='Ідентифікатор дії вже використано для іншого запиту.'})
		end
		return reply(existing.result or {pending=true})
	end
	local epoch = os.time()*1000
	if type(packet.createdAt) ~= 'number' or packet.createdAt ~= packet.createdAt or math.abs(epoch-packet.createdAt) > policy.retentionMs then
		return reply({ok=false, unknown=true, error='Термін отримання результату минув; сервер уже не може безпечно визначити підсумок. Перевірте чат перед повтором.'})
	end
	local count, pending = 0, 0
	for id, operation in pairs(session.operations) do
		if operation.finishedAt and now-operation.finishedAt > policy.retentionMs then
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
	local operation = {name=packet.name, fingerprint=fingerprint}
	session.operations[packet.id] = operation
	if definition.group then session.groups[definition.group] = operation end
	local function done(result)
		if operation.result then return end
		assert(type(result)=='table' and type(result.ok)=='boolean', 'Операція UI має повертати фактичний результат')
		operation.result, operation.finishedAt = result, GetGameTimer()
		if definition.group and session.groups[definition.group] == operation then session.groups[definition.group] = nil end
		if sessions[player] == session then reply(result) end
	end
	local ok, failure = xpcall(function() handlers[packet.name](player, packet.data, done, {id=packet.id}) end, debug.traceback)
	if not ok then
		Volia.Logger.error(('Помилка серверної дії %s: %s'):format(packet.name, tostring(failure)))
		done({ok=false, error='Не вдалося виконати дію.'})
	end
	if not operation.result then reply({pending=true}) end
end)

AddEventHandler('playerDropped', function() sessions[source] = nil end)
