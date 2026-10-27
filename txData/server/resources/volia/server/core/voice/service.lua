local Voice = Volia.Voice
local Registry = Voice.Channels
local routes, sessions = {}, {}
local stopped = false
local routeSequence = 0

local function validName(value)
	return type(value) == 'string' and #value > 0 and #value <= 96 and value:match('^[%w_.:%-]+$') ~= nil
end

local function same(first, second)
	if type(first) ~= type(second) then return false end
	if type(first) ~= 'table' then return first == second end
	for key, value in pairs(first) do if not same(value, second[key]) then return false end end
	for key in pairs(second) do if first[key] == nil then return false end end
	return true
end

local function sessionFor(player)
	if stopped or type(player) ~= 'number' or player < 1 or player % 1 ~= 0 or GetPlayerName(player) == nil then return nil end
	if not sessions[player] then
		sessions[player] = { context = { enabled = false }, memberships = {}, restrictions = {}, timers = {} }
	end
	return sessions[player]
end

local function effects(session, kind)
	local muted, deaf, reasons = false, false, {}
	for _, restriction in pairs(session.restrictions) do
		if restriction.scope == 'all' or restriction.scope == kind then
			muted = muted or restriction.muted
			deaf = deaf or restriction.deaf
			reasons[#reasons + 1] = restriction.label
		end
	end
	table.sort(reasons)
	return muted, deaf, reasons
end

local function makeSnapshot(session)
	local snapshot = { enabled = session.context.enabled == true, connected = false, canTransmit = false, canReceive = false, routes = {} }
	local globalMuted, globalDeaf = effects(session, 'all')
	local ids = {}
	for id in pairs(session.memberships) do ids[#ids + 1] = id end
	table.sort(ids)
	for _, id in ipairs(ids) do
		local member = session.memberships[id]
		local muted, deaf, reasons = effects(session, member.kind)
		local connected = member.connected == true
		local transmit = connected and member.transmit and not muted
		local receive = connected and member.receive and not deaf
		snapshot.routes[#snapshot.routes + 1] = {
			id = id, kind = member.kind, label = member.label,
			connected = connected, canTransmit = transmit, canReceive = receive,
			muted = muted or not member.transmit, deaf = deaf or not member.receive, reasons = reasons,
		}
		snapshot.connected = snapshot.connected or connected
		snapshot.canTransmit = snapshot.canTransmit or transmit
		snapshot.canReceive = snapshot.canReceive or receive
	end
	snapshot.muted = globalMuted or (snapshot.connected and not snapshot.canTransmit)
	snapshot.deaf = globalDeaf or (snapshot.connected and not snapshot.canReceive)
	return snapshot
end

local function publish(player, session, force)
	local snapshot = makeSnapshot(session)
	if force or not same(snapshot, session.published) then
		session.published = snapshot
		TriggerClientEvent(Voice.Events.Snapshot, player, snapshot)
	end
end

local function retry(player, session)
	if session.retry then return end
	local token = {}
	session.retry = token
	token.timer = SetTimeout(Voice.Config.retryMilliseconds, function()
		if sessions[player] ~= session or session.retry ~= token or stopped then return end
		session.retry = nil
		Voice.refresh(player)
	end)
end

function Voice.refresh(player, reconnect)
	local session = sessionFor(player)
	if not session then return false end
	if session.retry then ClearTimeout(session.retry.timer); session.retry = nil end
	local desired = {}
	if session.context.enabled then
		for id, route in pairs(routes) do
			local context = { enabled = true, bucket = session.context.bucket, characterId = session.context.characterId }
			local ok, selection = pcall(route.resolve, player, context)
			if not ok then
				Volia.Logger.error(('Голос: маршрут %s: %s'):format(id, tostring(selection)))
				retry(player, session)
			elseif selection ~= nil then
				if type(selection) ~= 'table' or type(selection.key) ~= 'string' or #selection.key == 0 or #selection.key > 256
					or (selection.transmit ~= nil and type(selection.transmit) ~= 'boolean')
					or (selection.receive ~= nil and type(selection.receive) ~= 'boolean')
					or (selection.label ~= nil and (type(selection.label) ~= 'string' or #selection.label > 256)) then
					Volia.Logger.error(('Голос: некоректний вибір маршруту %s.'):format(id))
				else
					desired[id] = {
						key = id .. '#' .. route.sequence .. '/' .. selection.key, kind = route.kind, label = selection.label or route.label,
						transmit = selection.transmit ~= false, receive = selection.receive ~= false,
					}
				end
			end
		end
	end
	for id, member in pairs(session.memberships) do
		if not desired[id] or desired[id].key ~= member.key then
			if Registry.leave(member.key, player) then session.memberships[id] = nil
			else member.connected = false; desired[id] = nil; retry(player, session) end
		end
	end
	for id, selection in pairs(desired) do
		local muted, deaf = effects(session, selection.kind)
		selection.connected = Registry.join(selection.key, routes[id], player, muted or not selection.transmit, deaf or not selection.receive, reconnect)
		session.memberships[id] = selection
		if not selection.connected then retry(player, session) end
	end
	Registry.cleanup()
	publish(player, session)
	return true
end

function Voice.setContext(player, context)
	assert(type(context) == 'table' and type(context.enabled) == 'boolean', 'Некоректний контекст голосу')
	assert(not context.enabled or (type(context.bucket) == 'number' and context.bucket >= 0 and context.bucket % 1 == 0), 'Некоректний вимір голосу')
	local session = sessionFor(player)
	if not session then return false end
	session.context = { enabled = context.enabled, bucket = context.bucket, characterId = context.characterId }
	return Voice.refresh(player)
end

function Voice.registerRoute(id, definition)
	assert(validName(id) and not routes[id], 'Некоректний або повторний голосовий маршрут')
	assert(type(definition) == 'table' and validName(definition.kind) and definition.kind ~= 'all'
		and type(definition.resolve) == 'function' and (definition.mode == 0 or definition.mode == 1)
		and type(definition.label) == 'string' and #definition.label <= 256, 'Некоректне визначення голосового маршруту')
	assert(definition.mode ~= 1 or (type(definition.distance) == 'number' and definition.distance > 0 and definition.distance < math.huge), 'Некоректна дальність голосу')
	routeSequence = routeSequence + 1
	local route = { kind = definition.kind, mode = definition.mode, distance = definition.mode == 1 and definition.distance or 0,
		label = definition.label, resolve = definition.resolve, sequence = routeSequence }
	routes[id] = route
	for player in pairs(sessions) do Voice.refresh(player) end
	return function()
		if routes[id] ~= route then return end
		routes[id] = nil
		for player in pairs(sessions) do Voice.refresh(player) end
	end
end

-- Серверні фічі володіють власними namespaced причинами, наприклад moderation:mute.
function Voice.setRestriction(player, reason, options)
	assert(validName(reason) and type(options) == 'table', 'Некоректна причина обмеження голосу')
	local scope = options.scope or 'all'
	assert(validName(scope) and (options.muted == true or options.deaf == true), 'Обмеження має блокувати передачу або прийом')
	assert((options.muted == nil or type(options.muted) == 'boolean') and (options.deaf == nil or type(options.deaf) == 'boolean'), 'Некоректний стан обмеження')
	assert(options.durationMs == nil or (type(options.durationMs) == 'number' and options.durationMs > 0 and options.durationMs < math.huge), 'Некоректна тривалість обмеження')
	assert(options.label == nil or (type(options.label) == 'string' and #options.label <= 256), 'Некоректний опис обмеження')
	local session = sessionFor(player)
	if not session then return false end
	local restriction = { scope = scope, muted = options.muted == true, deaf = options.deaf == true, label = options.label or 'Голос обмежено' }
	session.restrictions[reason] = restriction
	if session.timers[reason] then ClearTimeout(session.timers[reason]); session.timers[reason] = nil end
	if options.durationMs then
		session.timers[reason] = SetTimeout(options.durationMs, function()
			if sessions[player] == session and session.restrictions[reason] == restriction then Voice.clearRestriction(player, reason) end
		end)
	end
	return Voice.refresh(player)
end

function Voice.clearRestriction(player, reason)
	local session = sessions[player]
	if not session or not session.restrictions[reason] then return false end
	session.restrictions[reason] = nil
	if session.timers[reason] then ClearTimeout(session.timers[reason]); session.timers[reason] = nil end
	return Voice.refresh(player)
end

function Voice.getState(player)
	local session = sessions[player]
	return makeSnapshot(session or { context = {}, memberships = {}, restrictions = {} })
end

function Voice.drop(player)
	local session = sessions[player]
	if not session then return end
	sessions[player] = nil
	if session.retry then ClearTimeout(session.retry.timer) end
	for _, timer in pairs(session.timers) do ClearTimeout(timer) end
	for _, member in pairs(session.memberships) do Registry.leave(member.key, player) end
end

function Voice.resync(player, reconnect)
	local session = sessionFor(player)
	if not session then return end
	if reconnect then Voice.refresh(player, true) end
	publish(player, session, true)
end
AddEventHandler('playerDropped', function() Voice.drop(source) end)
AddEventHandler('onResourceStop', function(resource)
	if resource ~= GetCurrentResourceName() then return end
	stopped = true
	for player in pairs(sessions) do Voice.drop(player) end
	Registry.stop()
end)
