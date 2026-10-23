local Runtime = dofile('tests/lua/runtime.lua')
local runtime = Runtime.new()
local env = runtime.env
local voiceIsActive = false
local commands = {}
env.RegisterCommand = function(name, callback)
	commands[name] = callback
end

env.Volia.World = {
	Weather = { StateKey = 'weather' },
	Time = { getCurrentDateTime = function() return nil end },
	OnlineCount = { StateKey = 'online' },
	AirAlert = {
		getSelectedLocationName = function() return nil end,
		getSelectedAlertType = function() return nil end,
	},
}
env.Volia.UI = {
	send = function(message)
		runtime.sent[#runtime.sent + 1] = message
	end,
}
env.GlobalState = {}
env.json = {
	encode = function(payload)
		return table.concat({ tostring(payload.voiceActive), tostring(payload.time) }, ':')
	end,
}
env.GetClockHours = function() return 12 end
env.GetClockMinutes = function() return 34 end
env.PlayerId = function() return 17 end
env.GetPlayerServerId = function(playerId)
	assert(playerId == 17)
	return 3
end
env.NetworkIsPlayerTalking = function(playerId)
	assert(playerId == 17)
	return voiceIsActive
end
env.AddStateBagChangeHandler = function() end

runtime.load('client/features/player/hud.lua')
runtime.load('client/features/player/voice-status.lua')
runtime.advance(1)

local function latestVoiceState()
	for index = #runtime.sent, 1, -1 do
		local message = runtime.sent[index]
		if message.type == 'ui:hud' then
			return message.payload.voiceActive
		end
	end
	return nil
end

assert(latestVoiceState() == false, 'Голос має починатися як неактивний')
voiceIsActive = true
runtime.advance(150)
assert(latestVoiceState() == true, 'HUD має показати активний мікрофон після початку передачі')
voiceIsActive = false
runtime.advance(150)
assert(latestVoiceState() == false, 'HUD має прибрати активний стан після завершення передачі')

for _, sample in ipairs({
	{ raw = 1, expected = true },
	{ raw = 0, expected = false },
	{ raw = true, expected = true },
	{ raw = false, expected = false },
}) do
	voiceIsActive = sample.raw
	runtime.advance(150)
	assert(latestVoiceState() == sample.expected, 'Числовий і логічний BOOL мають однаково керувати HUD')
end

env.NetworkIsLocalTalking = function() return true end
env.IsControlPressed = function(_, control)
	assert(control == 249)
	return true
end
commands.volia_voice_debug()
commands.volia_voice_debug()
voiceIsActive = 1
runtime.advance(10200)
local logs = table.concat(runtime.logs, '\n')
assert(logs:find('Діагностика голосу вже триває.', 1, true))
assert(logs:find('NetworkIsPlayerTalking: number:1=', 1, true))
assert(logs:find('NetworkIsLocalTalking: boolean:true=', 1, true))
assert(logs:find('Стан для HUD: boolean:true=', 1, true))
local completedLogCount = #runtime.logs
runtime.advance(2000)
assert(#runtime.logs == completedLogCount, 'Діагностика має завершуватися самостійно')

print('PASS: стан голосового чату надходить у HUD зі зміною передачі мікрофона')
