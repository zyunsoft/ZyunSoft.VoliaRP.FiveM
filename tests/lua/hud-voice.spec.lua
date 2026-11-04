local Runtime = dofile('tests/lua/runtime.lua')
local runtime = Runtime.new()
local env = runtime.env
env.NetworkIsSessionStarted=function() return true end
local voiceIsActive = false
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
 isScreenActive=function() return true end,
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

runtime.load('shared/player/voice.lua')
runtime.load('client/features/player/hud.lua')
runtime.load('client/features/player/voice-status.lua')
runtime.advance(1)

local function voiceSnapshot(muted)
	runtime.emit(env.Volia.Voice.Events.Snapshot, 65535, {
		enabled = true, connected = true, canTransmit = not muted, canReceive = true, muted = muted, deaf = false,
		routes = { { id = 'proximity', kind = 'proximity', label = 'Голос поруч', connected = true,
			canTransmit = not muted, canReceive = true, muted = muted, deaf = false, reasons = {} } },
	})
end
voiceSnapshot(false)

local function latestVoiceState()
	for index = #runtime.sent, 1, -1 do
		local message = runtime.sent[index]
		if message.type == 'ui:hud' then
			return message.payload.voiceActive
		end
	end
	return nil
end

voiceIsActive = true
runtime.advance(150)
voiceSnapshot(true)
assert(latestVoiceState() == false, 'Мут не дозволяє показувати передавання навіть при активному мікрофоні')
assert(env.Volia.Voice.getState().talking and env.Volia.Voice.getState().muted)
runtime.emit(env.Volia.Voice.Events.Snapshot, 0, { enabled = true, routes = {} })
assert(env.Volia.Voice.getState().muted, 'Локальна подія не підміняє серверні обмеження')
voiceSnapshot(false)
assert(latestVoiceState() == true, 'Зняття мута відновлює фактичний індикатор')
voiceIsActive = false
runtime.advance(150)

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

local layout = {
	left = 0.02, top = 0.5, right = 0.3, bottom = 0.98,
	width = 0.28, height = 0.48, mode = 'expanded', visible = false,
}
env.TriggerEvent('volia:map:radar-layout', layout)
local forwarded = runtime.sent[#runtime.sent].payload.radarLayout
assert(forwarded.visible == false and forwarded.mode == 'expanded', 'Приховування радара доходить до NUI')
assert(forwarded.left == layout.left and forwarded.right == layout.right and forwarded.bottom == layout.bottom,
	'HUD передає центральну геометрію без власного перерахунку')
layout.visible = true
env.TriggerEvent('volia:map:radar-layout', layout)
assert(runtime.sent[#runtime.sent].payload.radarLayout.visible, 'Повернення радара показує його компоненти')

print('Успішно: стан мікрофона та центральна геометрія радара передаються до HUD')

local function readyRequests()
 local count=0
 for _,message in ipairs(runtime.sent) do
  if message.event==env.Volia.Voice.Events.Request and message.args[1] and message.args[1].ready then count=count+1 end
 end
 return count
end
assert(readyRequests()==1,'A gameplay session only sends one readiness handshake')
runtime.emit('volia:ui:screen:applied',0,{id='character-selection'})
env.Volia.UI.isScreenActive=function() return false end
runtime.advance(300)
local before=readyRequests()
env.Volia.UI.isScreenActive=function() return true end
runtime.advance(300)
assert(readyRequests()==before+1,'Returning to gameplay requests a fresh voice connection')
print('PASS: voice readiness and screen lifecycle')

local diagnosticResult
local inputPressed=false
env.GetGameBuildNumber=function()return 3788 end
env.Volia.ContextMenus={close=function()end}
env.IsControlPressed=function()return inputPressed end
env.IsDisabledControlPressed=function()return false end
env.IsControlEnabled=function()return true end
local encode=env.json.encode
env.json.encode=function(value)if value.samples then diagnosticResult=value end;return encode(value)end
runtime.emit('volia:operator:voice-inspect',0)
runtime.advance(10001)
assert(diagnosticResult==nil,'Local events cannot start operator diagnostics')
runtime.emit('volia:operator:voice-inspect',65535)
inputPressed=true;voiceIsActive=false
runtime.advance(10100)
assert(diagnosticResult and diagnosticResult.inputSamples>0 and diagnosticResult.talkingSamples==0,
 'Diagnostics distinguish pressed input from a native that does not report talking')
assert(not env.Volia.Voice.getState().transmitting,'Diagnostics never fake microphone transmission')
