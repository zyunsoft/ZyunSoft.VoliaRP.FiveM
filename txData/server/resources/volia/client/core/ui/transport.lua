local UI = Volia.UI
local contracts = UI.Contracts
local callbacks, messages = {}, {}
for _, name in ipairs(contracts.callbacks) do
	callbacks[name] = true
end
for _, name in ipairs(contracts.messages) do
	messages[name] = true
end
local registered = {}

function UI.send(message)
	assert(type(message) == 'table' and messages[message.type], 'Невідоме повідомлення NUI')
	if
		message.type == 'ui:screen'
		and type(message.payload) == 'table'
		and type(message.payload.data) == 'table'
		and next(message.payload.data) == nil
		and type(json.object) == 'function'
	then
		-- Інакше FiveM серіалізує порожню таблицю Lua як масив JSON.
		message.payload.data = json.object()
	end
	SendNUIMessage(message)
end

local policy = contracts.transport
local operations, requests = {}, {}
local sequence = 0
local clock, clockRequest
local function operationEpoch()
 return clock and clock.epoch + Volia.Clock.elapsed(clock.tick) or nil
end
local function finishClock(result)
 local request = clockRequest
 if not request then return end
 clockRequest = nil
 if request.timer then ClearTimeout(request.timer) end
 for _, callback in ipairs(request.callbacks) do
  local ok,failure=xpcall(function()callback(result)end,debug.traceback)
  if not ok then Volia.Logger.error('Помилка отримувача часу UI: '..tostring(failure)) end
 end
end
local function withServerClock(callback)
 if clock and Volia.Clock.elapsed(clock.tick) < 30000 then
  return callback({ok=true, epochMs=operationEpoch()})
 end
 if clockRequest then clockRequest.callbacks[#clockRequest.callbacks+1]=callback;return end
 sequence=sequence+1
 local request={id=('clock:%s:%s'):format(GetGameTimer(),sequence),tick=GetGameTimer(),callbacks={callback}}
 clockRequest=request
 request.timer=SetTimeout(policy.callbackTimeoutMs,function()
  if clockRequest==request then finishClock({ok=false,error='Не вдалося синхронізувати час дій із сервером.'}) end
 end)
 TriggerServerEvent(policy.clockRequestEvent,request.id)
end
RegisterNetEvent(policy.clockResultEvent,function(id,result)
 if source~=65535 or not clockRequest or clockRequest.id~=id or type(result)~='table' then return end
 if result.ok==true and type(result.epochMs)=='number' and result.epochMs==result.epochMs
  and result.epochMs>0 and result.epochMs<9007199254740991 then
  clock={epoch=result.epochMs+Volia.Clock.elapsed(clockRequest.tick)/2,tick=GetGameTimer()}
  finishClock({ok=true,epochMs=operationEpoch()})
 else finishClock({ok=false,error='Ігрова сесія ще не готова. Повторіть дію.'}) end
end)

local function publishResult(id, name, result)
	UI.send({ type = 'ui:operation-result', payload = { id = id, name = name, result = result } })
end
local function trim(entries)
	local count = 0
	for id, entry in pairs(entries) do
		if entry.finishedAt and Volia.Clock.elapsed(entry.finishedAt) > policy.retentionMs then
			entries[id] = nil
		else
			count = count + 1
		end
	end
	return count < policy.maximumRequests
end

-- Усі команди клієнта до сервера, зокрема внутрішні команди функцій, використовують цей маршрут.
-- Завершення строку очікування UI не скасовує команду й не змінює її ідентифікатор повторного запиту.
function UI.requestServer(name, data, callback, metadata)
	local definition = contracts.operations[name]
	assert(definition and definition.target ~= 'client', 'Невідома серверна операція: ' .. name)
	if not metadata then
		sequence = sequence + 1
		metadata = { id = ('lua:%s:%s'):format(GetGameTimer(), sequence), createdAt = nil }
	end
	local id = metadata.id
	local request = requests[id]
	if request then
		if request.result then
			return callback(request.result)
		end
		request.callbacks[#request.callbacks + 1] = callback
		return
	end
	if not trim(requests) then
		return callback({ ok = false, error = 'Забагато незавершених запитів.' })
	end
	request = { name = name, data = data, callbacks = { callback } }
	requests[id] = request
	local function send()
		if request.result then
			return
		end
		local packet = { id = id, createdAt = metadata.createdAt, name = name, data = data }
		if definition.latent then
			TriggerLatentServerEvent(policy.requestEvent, 8 * 1024 * 1024, packet)
		else
			TriggerServerEvent(policy.requestEvent, packet)
		end
		request.timer = SetTimeout(policy.retryIntervalMs, send)
	end
	withServerClock(function(result)
		if not result.ok then
			requests[id]=nil
			for _, waiting in ipairs(request.callbacks) do waiting(result) end
			return
		end
		metadata.createdAt=metadata.createdAt or result.epochMs
		send()
	end)
end
RegisterNetEvent(policy.resultEvent, function(id, result)
	local request = requests[id]
	if not request or request.result or type(result) ~= 'table' or type(result.ok) ~= 'boolean' then
		return
	end
	if result.pending==true then
		if not request.progress then
			request.progress=result
			local operation=operations[id]
			if operation then operation.progress=result;publishResult(id,operation.name,result) end
		end
		return
	end
	request.progress=nil
	request.result, request.finishedAt = result, GetGameTimer()
	request.data = nil
	if request.timer then
		ClearTimeout(request.timer)
	end
	local callbacks = request.callbacks
	request.callbacks = {}
	for _, callback in ipairs(callbacks) do
		local ok, failure = xpcall(function()
			callback(result)
		end, debug.traceback)
		if not ok then
			Volia.Logger.error(('Помилка отримувача %s: %s'):format(request.name, tostring(failure)))
		end
	end
end)

local function equal(a, b)
	if a == b then
		return true
	end
	if type(a) ~= 'table' or type(b) ~= 'table' then
		return false
	end
	for k, v in pairs(a) do
		if not equal(v, b[k]) then
			return false
		end
	end
	for k, v in pairs(b) do
		if not equal(a[k], v) then
			return false
		end
	end
	return true
end
-- Core UI lifecycle keeps focus, page recovery and acknowledgements working under any actor policy.
-- Domain callbacks retain the action gate, including callbacks without server operations.
function UI.callback(name, handler, options)
	local lifecycle = type(options) == 'table' and options.lifecycle == true
	assert(not lifecycle or (name:match('^ui%-') and not contracts.operations[name]), 'Only core UI lifecycle callbacks may bypass actor policy')
	assert(callbacks[name] and not registered[name], 'Невідомий або повторний зворотний виклик NUI: ' .. tostring(name))
	registered[name] = true
	RegisterNUICallback(name, function(data, callback)
		local definition = contracts.operations[name]
		local page = type(data) == 'table' and data.__page or nil
		if type(data) == 'table' then
			data.__page = nil
		end
		local metadata = type(data) == 'table' and data.__operation or nil
		local operation
		if definition then
			if
				type(metadata) ~= 'table'
				or type(metadata.id) ~= 'string'
				or #metadata.id < 1
				or #metadata.id > 96
				or type(metadata.createdAt) ~= 'number'
			then
				return callback({ ok = false, error = 'Некоректний ідентифікатор дії.' })
			end
			data.__operation = nil
			operation = operations[metadata.id]
			if operation then
				if operation.name ~= name or not equal(operation.data, data) then
					return callback({ ok = false, error = 'Некоректна повторна дія.' })
				end
				return callback(operation.result or operation.progress or { pending = true })
			end
			if page and (not UI.isScreenContextCurrent or not UI.isScreenContextCurrent(page)) then
				return callback({ ok = false, cancelled = true })
			end
			if not operationEpoch() then return callback({ok=false,cancelled=true,error='Спочатку синхронізуйте час дії із сервером.'}) end
			if metadata.createdAt ~= metadata.createdAt or math.abs(operationEpoch() - metadata.createdAt) > policy.retentionMs then
				return callback({
					ok = false,
					unknown = true,
					error = 'Термін отримання результату минув; підсумок дії невідомий. Перевірте стан дії перед повтором.',
				})
			end
			if not trim(operations) then
				return callback({ ok = false, error = 'Забагато незавершених запитів.' })
			end
			operation = { name = name, data = data }
			operations[metadata.id] = operation
		end
		if not definition and page and (not UI.isScreenContextCurrent or not UI.isScreenContextCurrent(page)) then
			return callback({ ok = false, cancelled = true })
		end
		local completed, timeout = false, nil
		local function done(result)
			if completed then
				return
			end
			completed = true
			if timeout then
				ClearTimeout(timeout)
			end
			result = result or { ok = true }
			if operation then
				operation.result, operation.finishedAt = result, GetGameTimer()
				publishResult(metadata.id, name, result)
			else
				callback(result)
			end
		end
		if not operation then
			timeout = SetTimeout(policy.callbackTimeoutMs, function()
				timeout = nil
				done({ ok = false, error = 'Час очікування відповіді вичерпано.' })
			end)
		end
		local ok, failure = xpcall(function()
			if not lifecycle and Volia.Player and Volia.Player.Actions and not Volia.Player.Actions.allows('operation:'..name) then done({ok=false,error='Ця дія зараз недоступна.'});return end
			handler(data, done, metadata)
		end, debug.traceback)
		if not ok then
			Volia.Logger.error(('Помилка зворотного виклику NUI %s: %s'):format(name, tostring(failure)))
			done({ ok = false, error = 'Не вдалося виконати дію.' })
		end
		if operation then
			callback(operation.result or { pending = true })
		end
	end)
end
function UI.serverCallback(name)
	UI.callback(name, function(data, done, metadata)
		UI.requestServer(name, data, done, metadata)
	end)
end

AddEventHandler('onClientResourceStop', function(resource)
	if resource ~= GetCurrentResourceName() then
		return
	end
	finishClock({ok=false,cancelled=true})
	for _, request in pairs(requests) do
		if request.timer then
			ClearTimeout(request.timer)
		end
		for _, callback in ipairs(request.callbacks) do
			callback({ ok = false, cancelled = true, error = 'Очікування припинено через зупинку ресурсу.' })
		end
	end
end)

-- Browser and GTA cloud clocks are not authoritative, particularly in dev clients.
Volia.UI.callback('ui-operation-clock', function(_, done)
	withServerClock(done)
end, {lifecycle=true})
