local Runtime=dofile('tests/lua/runtime.lua')
local r=Runtime.new();local e=r.env
r.load('shared/core/cooldowns.lua')
r.load('shared/player/settings.lua')
r.load('shared/player/hud-panel.lua')
e.json={null={},object=function()return {}end}
local handlers,requests={},{}
local connections={
 [1]={userId='account',settings={compassEnabled=true}},
 [2]={userId='account',settings={compassEnabled=true}},
 [3]={userId='other',settings={compassEnabled=true}},
}
e.Volia.UI={Contracts=e.Volia.UI.Contracts,Requests={register=function(name,fn)handlers[name]=fn end}}
e.Volia.ServiceClient={Core={Client={execute=function(request,done)requests[#requests+1]={request=request,done=done}end}},Server={PlayerConnection={get=function(player)return connections[tonumber(player)]end,UpdatedEvent='connection-updated'}}}
e.GetPlayerName=function(player)return connections[tonumber(player)]and 'player'end
e.GetPlayers=function()return {'1','2','3'}end
r.load('server/features/player/user-settings.lua')
local result
handlers['user-setting-update'](1,{settingName='compassEnabled',value=false},function(value)result=value end)
assert(not result)
requests[1].done({compassEnabled=false})
assert(result.ok and not connections[1].settings.compassEnabled and not connections[2].settings.compassEnabled)
assert(connections[3].settings.compassEnabled,'Other accounts are unaffected')
assert(#r.sent==2,'Both sessions receive a fresh public snapshot')
handlers['user-setting-update'](1,{settingName='compassEnabled',value=true},function(value)result=value end)
connections[1]={userId='replacement',settings={compassEnabled=false}}
requests[2].done({compassEnabled=true})
assert(not result.ok and connections[2].settings.compassEnabled,'A completed save reaches the account even when its initiating session changes')
assert(not connections[1].settings.compassEnabled,'A replacement account cannot receive the old save')
local ok
e.Volia.Player.Settings.writeTwoFactor(2,'account',{enabled=true},nil,function(value)ok=value end)
requests[3].done({twoFactor={enabled=true}})
assert(ok and connections[2].settings.twoFactor.enabled)
local snapshot=r.sent[#r.sent].args[1]
assert(snapshot.twoFactor==nil,'Private security settings stay out of public snapshots')
local before=#r.sent
for _=1,20 do r.emit(e.Volia.Player.Settings.RequestEvent,2)end
assert(#r.sent==before+3,'Snapshot bootstrap permits startup bursts and blocks reply amplification')
r.advance(1000);r.emit(e.Volia.Player.Settings.RequestEvent,2)
assert(#r.sent==before+4,'The shared rate limit refills without a separate feature timer')
print('PASS: account-wide preferences, disconnected writers, isolated accounts and shared private-setting publication')
for _, style in ipairs({'rectangular', 'dial'}) do
 handlers['user-setting-update'](2,{settingName='speedometerStyle',value=style},function(value)result=value end)
 requests[#requests].done({speedometerStyle=style})
 assert(result.ok and connections[2].settings.speedometerStyle==style,'Speedometer style persists to the account')
end
local requestCount=#requests
for _, invalid in ipairs({'unknown', true, 42}) do
 handlers['user-setting-update'](2,{settingName='speedometerStyle',value=invalid},function(value)result=value end)
 assert(not result.ok and #requests==requestCount,'Unknown styles cannot reach persistence')
end

local panel={enabled=true,source={kind='web',url='https://example.org/guide'},layout={},viewport={}}
-- The service persists the complete nested value, including the mouse-selected scroll position.
local contracts=dofile(os.getenv('VOLIA_TEST_CONTRACT'))
for _,group in ipairs({'layout','viewport'}) do
 for key,range in pairs(contracts.hudPanel[group]) do panel[group][key]=range.default end
end
panel.viewport.offsetY=500
handlers['user-setting-update'](2,{settingName='hudReferencePanel',value=panel},function(value)result=value end)
requests[#requests].done({hudReferencePanel=panel})
assert(result.ok and connections[2].settings.hudReferencePanel.viewport.offsetY==500)
assert(r.sent[#r.sent].args[1].hudReferencePanel.source.url==panel.source.url)
requestCount=#requests
panel.viewport.zoom=0
handlers['user-setting-update'](2,{settingName='hudReferencePanel',value=panel},function(value)result=value end)
assert(not result.ok and #requests==requestCount)
