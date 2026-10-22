local contracts = assert(loadfile(assert(os.getenv('VOLIA_TEST_CONTRACT'), 'Use node tools/tests/run-lua.mjs')))()
local sent = {}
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
	RegisterNUICallback = function() end,
	RegisterNetEvent = function() end,
	AddEventHandler = function() end,
	SetTimeout = function() end,
	ClearTimeout = function() end,
}, { __index = _G })

assert(loadfile('txData/server/resources/volia/client/core/ui/transport.lua', 't', environment))()
local emptyScreenData = {}
environment.Volia.UI.send({ type = 'ui:screen', payload = { id = 'game', data = emptyScreenData } })
assert(#sent == 1 and sent[1].payload.data ~= emptyScreenData)
assert(getmetatable(sent[1].payload.data).__jsontype == 'object', 'Empty screen data must serialize as a JSON object')
assert(getmetatable(emptyScreenData) == nil, 'The original screen data must not be mutated')

local populatedScreenData = { characters = {} }
environment.Volia.UI.send({ type = 'ui:screen', payload = { id = 'character-selection', data = populatedScreenData } })
assert(sent[2].payload.data == populatedScreenData and getmetatable(populatedScreenData) == nil)

print('PASS: empty screen data is tagged as a JSON object before NUI transport')
