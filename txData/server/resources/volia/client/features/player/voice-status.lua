local lastVoiceStatus
local diagnostic
local diagnosticDurationMs = 10000

local function capture(name, value)
	local counts = diagnostic.counts[name] or {}
	diagnostic.counts[name] = counts
	local key = type(value) .. ':' .. tostring(value)
	counts[key] = (counts[key] or 0) + 1
end

local function captureNative(name, callback)
	local success, value = pcall(callback)
	if success then
		capture(name, value)
	else
		capture(name, 'помилка: ' .. tostring(value))
	end
end

local function reportDiagnostic()
	Volia.Logger.info(('Діагностика голосу: PlayerId=%s, serverId=%s, вимірювань=%s.'):format(
		tostring(PlayerId()), tostring(GetPlayerServerId(PlayerId())), tostring(diagnostic.samples)
	))
	for _, name in ipairs({ 'NetworkIsPlayerTalking', 'NetworkIsLocalTalking', 'Клавіша передачі голосу', 'Стан для HUD' }) do
		local entries = {}
		for value, count in pairs(diagnostic.counts[name] or {}) do
			entries[#entries + 1] = ('%s=%s'):format(value, count)
		end
		table.sort(entries)
		Volia.Logger.info(name .. ': ' .. table.concat(entries, ', '))
	end
	diagnostic = nil
end

RegisterCommand('volia_voice_debug', function()
	if diagnostic ~= nil then
		return Volia.Logger.warn('Діагностика голосу вже триває.')
	end
	diagnostic = { startedAt = GetGameTimer(), samples = 0, counts = {} }
	Volia.Logger.info('Діагностика голосу: закрийте консоль і говоріть 10 секунд, утримуючи клавішу передачі голосу, якщо вона потрібна. Потім відкрийте F8 для результату.')
end, false)

CreateThread(function()
	while true do
		local rawVoiceStatus = NetworkIsPlayerTalking(PlayerId())
		-- Enhanced може повертати числовий BOOL; у Lua число 0 також істинне.
		local isVoiceActive = rawVoiceStatus == true or rawVoiceStatus == 1
		if isVoiceActive ~= lastVoiceStatus then
			lastVoiceStatus = isVoiceActive
			TriggerEvent('volia:voice:status-changed', isVoiceActive)
		end

		if diagnostic ~= nil then
			diagnostic.samples = diagnostic.samples + 1
			capture('NetworkIsPlayerTalking', rawVoiceStatus)
			capture('Стан для HUD', lastVoiceStatus)
			captureNative('NetworkIsLocalTalking', NetworkIsLocalTalking)
			captureNative('Клавіша передачі голосу', function()
				return IsControlPressed(0, 249) or IsDisabledControlPressed(0, 249)
			end)
			if GetGameTimer() - diagnostic.startedAt >= diagnosticDurationMs then
				reportDiagnostic()
			end
		end

		Wait(150)
	end
end)
