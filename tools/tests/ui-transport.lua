local contracts = assert(loadfile(assert(os.getenv('VOLIA_TEST_CONTRACT'), 'Use node tools/tests/run-lua.mjs')))()
local sent, callbacks = {}, {}
local environment = setmetatable({
	Volia = { UI = { Contracts = contracts } },
	json = {
		object = function()
			return setmetatable({}, { __jsontype = 'object' })
		end,
	},
	SendNUIMessage = function(message)
		sent[#sent + 1] = message
	end,
	RegisterNUICallback = function(name, callback)
		callbacks[name] = callback
	end,
	RegisterNetEvent = function() end,
	AddEventHandler = function() end,
	SetTimeout = function() end,
	ClearTimeout = function() end,
	GetCloudTimeAsInt = os.time,
	GetGameTimer = function()
		return 0
	end,
}, { __index = _G })

assert(loadfile('txData/server/resources/volia/shared/core/clock.lua', 't', environment))()
assert(loadfile('txData/server/resources/volia/client/core/ui/transport.lua', 't', environment))()
local emptyScreenData = {}
environment.Volia.UI.send({ type = 'ui:screen', payload = { id = 'game', data = emptyScreenData } })
assert(#sent == 1 and sent[1].payload.data ~= emptyScreenData)
assert(getmetatable(sent[1].payload.data).__jsontype == 'object', 'Empty screen data must serialize as a JSON object')
assert(getmetatable(emptyScreenData) == nil, 'The original screen data must not be mutated')

local populatedScreenData = { characters = {} }
environment.Volia.UI.send({ type = 'ui:screen', payload = { id = 'character-selection', data = populatedScreenData } })
assert(sent[2].payload.data == populatedScreenData and getmetatable(populatedScreenData) == nil)

local emptyMessageMetadata = {}
environment.Volia.UI.send({ type = 'chat:message', payload = { message = { metadata = emptyMessageMetadata } } })
assert(getmetatable(sent[3].payload.message.metadata).__jsontype == 'object', 'Chat message metadata must serialize as a JSON object')
assert(getmetatable(emptyMessageMetadata) == nil, 'Chat message normalization must not mutate its source table')

local emptyAcknowledgementMetadata = {}
environment.Volia.UI.send({
	type = 'ui:operation-result',
	payload = { id = 'ack-event', name = 'chat-send', result = { ok = true, message = { metadata = emptyAcknowledgementMetadata } } },
})
assert(
	getmetatable(sent[4].payload.result.message.metadata).__jsontype == 'object',
	'Chat operation results must serialize message metadata as a JSON object'
)
assert(getmetatable(emptyAcknowledgementMetadata) == nil, 'Acknowledgement normalization must not mutate its source table')

environment.Volia.UI.callback('chat-send', function(_, finish)
	finish({ ok = true, message = { metadata = {} } })
end)
local acknowledgement
callbacks['chat-send']({ __operation = { id = 'ack-callback', createdAt = os.time() * 1000 } }, function(result)
	acknowledgement = result
end)
assert(getmetatable(acknowledgement.message.metadata).__jsontype == 'object', 'Chat callback results must retain object metadata')
assert(getmetatable(sent[5].payload.result.message.metadata).__jsontype == 'object', 'Published chat acknowledgements must retain object metadata')

print('PASS: порожні дані екрана та метадані чату передаються як JSON-об’єкти')

local allowed=false
environment.Volia.Player={Actions={allows=function()return allowed end}}
local function packet()return{__operation={id='policy-denial',createdAt=os.time()*1000}}end
local denied
callbacks['chat-send'](packet(),function(result)denied=result end)
assert(denied.ok==false and not denied.pending,'Policy denials must finish their operation')
allowed=true
local replay
callbacks['chat-send'](packet(),function(result)replay=result end)
assert(replay==denied,'A denied action must replay the same terminal result after the policy changes')
print('PASS: action policy denials are terminal, cached and cannot turn into a later replayed action')
