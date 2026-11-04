local Voice = Volia.Voice
local serverState = { enabled = false, connected = false, canTransmit = false, canReceive = false, muted = false, deaf = false, routes = {} }
local talking = false
local lastState
local readyRequested = false

local function same(first, second)
	if type(first) ~= type(second) then return false end
	if type(first) ~= 'table' then return first == second end
	for key, value in pairs(first) do if not same(value, second[key]) then return false end end
	for key in pairs(second) do if first[key] == nil then return false end end
	return true
end

function Voice.getState()
	local state = { talking = talking, transmitting = talking and serverState.canTransmit, routes = {} }
	for _, key in ipairs({ 'enabled', 'connected', 'canTransmit', 'canReceive', 'muted', 'deaf' }) do state[key] = serverState[key] end
	for _, route in ipairs(serverState.routes) do
		local copy = {}
		for key, value in pairs(route) do
			if key == 'reasons' then
				copy.reasons = {}
				for index, reason in ipairs(value) do copy.reasons[index] = reason end
			else copy[key] = value end
		end
		copy.transmitting = talking and route.canTransmit
		state.routes[#state.routes + 1] = copy
	end
	return state
end

local function emit()
	local state = Voice.getState()
	if same(state, lastState) then return end
	lastState = state
	TriggerEvent(Voice.Events.Changed, state)
end

RegisterNetEvent(Voice.Events.Snapshot, function(payload)
	if source ~= 65535 or type(payload) ~= 'table' or type(payload.routes) ~= 'table' then return end
	local normalized = { routes = {} }
	for _, key in ipairs({ 'enabled', 'connected', 'canTransmit', 'canReceive', 'muted', 'deaf' }) do
		if type(payload[key]) ~= 'boolean' then return end
		normalized[key] = payload[key]
	end
	for _, route in ipairs(payload.routes) do
		if type(route) ~= 'table' or type(route.id) ~= 'string' or type(route.kind) ~= 'string' or type(route.label) ~= 'string'
			or type(route.reasons) ~= 'table' then return end
		local copy = { id = route.id, kind = route.kind, label = route.label, reasons = {} }
		for _, key in ipairs({ 'connected', 'canTransmit', 'canReceive', 'muted', 'deaf' }) do
			if type(route[key]) ~= 'boolean' then return end
			copy[key] = route[key]
		end
		for _, reason in ipairs(route.reasons) do
			if type(reason) ~= 'string' then return end
			copy.reasons[#copy.reasons + 1] = reason
		end
		normalized.routes[#normalized.routes + 1] = copy
	end
	serverState = normalized
	emit()
end)

AddEventHandler('volia:ui:ready', function()
	if readyRequested then TriggerServerEvent(Voice.Events.Request) end
end)
AddEventHandler('volia:ui:screen:applied', function(screen)
	if not screen or screen.id ~= 'game' then readyRequested=false end
end)
CreateThread(function()
	while true do
		if not readyRequested and Volia.UI.isScreenActive('game') and (NetworkIsSessionStarted()==true or NetworkIsSessionStarted()==1) then
			readyRequested=true
			TriggerServerEvent(Voice.Events.Request, {ready=true})
		end
		local raw = NetworkIsPlayerTalking(PlayerId())
		talking = raw == true or raw == 1
		emit()
		Wait(Voice.Config.statusPollMilliseconds)
	end
end)

-- Operator-only sampling reads local input/state; it never changes voice permissions.
local diagnostic
RegisterNetEvent('volia:operator:voice-inspect', function()
	if source ~= 65535 or diagnostic or not Volia.UI.isScreenActive('game') then return end
	Volia.ContextMenus.close()
	local report = { build = GetGameBuildNumber(), samples = 0, inputSamples = 0,
		blockedInputSamples = 0, talkingSamples = 0, transmittingSamples = 0, initial = Voice.getState() }
	diagnostic = report
	CreateThread(function()
		local started = GetGameTimer()
		while diagnostic == report and GetGameTimer() - started < 10000 do
			if not Volia.UI.isScreenActive('game') then diagnostic = nil; return end
			local state = Voice.getState()
			local pressed = IsControlPressed(0, 249)
			local disabledPressed = IsDisabledControlPressed(0, 249)
			local controlEnabled = IsControlEnabled(0, 249)
			report.samples = report.samples + 1
			if pressed == true or pressed == 1 or disabledPressed == true or disabledPressed == 1 then
				report.inputSamples = report.inputSamples + 1
				if controlEnabled == false or controlEnabled == 0 then report.blockedInputSamples = report.blockedInputSamples + 1 end
			end
			if state.talking then report.talkingSamples = report.talkingSamples + 1 end
			if state.transmitting then report.transmittingSamples = report.transmittingSamples + 1 end
			Wait(Voice.Config.statusPollMilliseconds)
		end
		if diagnostic ~= report then return end
		diagnostic = nil
		report.final = Voice.getState()
		print('[Volia voice] '..json.encode(report))
		Volia.UI.send({type='ui:notification',payload={type='info',title='Оператор',message='Перевірку голосу завершено. Результат [Volia voice] у F8.'}})
	end)
end)
AddEventHandler('volia:player:character:loading', function() diagnostic = nil end)
