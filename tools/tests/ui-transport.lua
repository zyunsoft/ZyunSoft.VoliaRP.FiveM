local contracts = assert(loadfile(assert(os.getenv('VOLIA_TEST_CONTRACT'), 'Use node tools/tests/run-lua.mjs')))()
local sent, callbacks, netEvents = {}, {}, {}
local environment
environment = setmetatable({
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
	RegisterNetEvent = function(name,handler)netEvents[name]=handler end,
	TriggerServerEvent = function(name,id)
		assert(name==contracts.transport.clockRequestEvent)
		environment.source=65535
		netEvents[contracts.transport.clockResultEvent](id,{ok=true,epochMs=os.time()*1000.0})
	end,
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
callbacks['ui-operation-clock']({},function(result)assert(result.ok)end)
local emptyScreenData = {}
environment.Volia.UI.send({ type = 'ui:screen', payload = { id = 'game', data = emptyScreenData } })
assert(#sent == 1 and sent[1].payload.data ~= emptyScreenData)
assert(getmetatable(sent[1].payload.data).__jsontype == 'object', 'Empty screen data must serialize as a JSON object')
assert(getmetatable(emptyScreenData) == nil, 'The original screen data must not be mutated')

local populatedScreenData = { characters = {} }
environment.Volia.UI.send({ type = 'ui:screen', payload = { id = 'character-selection', data = populatedScreenData } })
assert(sent[2].payload.data == populatedScreenData and getmetatable(populatedScreenData) == nil)

environment.Volia.UI.callback('chat-send', function(_, finish)
	finish({ ok = true, message = { metadata = {} } })
end)
local acknowledgement
callbacks['chat-send']({ __operation = { id = 'ack-callback', createdAt = os.time() * 1000.0 } }, function(result)
	acknowledgement = result
end)
assert(acknowledgement.ok, 'A registered operation completes with its actual result')
assert(sent[3].payload.result == acknowledgement, 'Immediate and published results share the same terminal operation outcome')

print('PASS: empty screen objects and domain-independent operation result delivery')

local allowed=false
environment.Volia.Player={Actions={allows=function()return allowed end}}
local function packet()return{__operation={id='policy-denial',createdAt=os.time()*1000.0}}end
local denied
callbacks['chat-send'](packet(),function(result)denied=result end)
assert(denied.ok==false and not denied.pending,'Policy denials must finish their operation')
allowed=true
local replay
callbacks['chat-send'](packet(),function(result)replay=result end)
assert(replay==denied,'A denied action must replay the same terminal result after the policy changes')
print('PASS: action policy denials are terminal, cached and cannot turn into a later replayed action')

allowed=false
local maintained=0
environment.Volia.UI.callback('ui-interaction-state',function(_,finish)maintained=maintained+1;finish({ok=true})end,{lifecycle=true})
local maintenance
callbacks['ui-interaction-state']({},function(result)maintenance=result end)
assert(maintained==1 and maintenance.ok,'Core focus lifecycle is delivered even under a deny-all actor policy')
assert(not pcall(environment.Volia.UI.callback,'vehicle-repair-start',function()end,{lifecycle=true}),'Domain callbacks cannot claim UI lifecycle status')
local domainCalls=0
environment.Volia.UI.callback('vehicle-repair-start',function(_,finish)domainCalls=domainCalls+1;finish({ok=true})end)
callbacks['vehicle-repair-start']({},function(result)assert(not result.ok)end)
assert(domainCalls==0,'Local gameplay callbacks still require action permission')
print('PASS: core lifecycle bypass, strict UI ownership and blocked domain callbacks')
