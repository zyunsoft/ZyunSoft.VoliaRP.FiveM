local Runtime=dofile('tests/lua/runtime.lua')
local r=Runtime.new();local e=r.env
r.load('shared/player/hud-panel.lua')
local P=e.Volia.Player.HudPanel
local config={enabled=false,source={kind='web',url=''},layout={},viewport={}}
for _,group in ipairs({'layout','viewport'}) do
 for key,range in pairs(e.Volia.UI.Contracts.hudPanel[group]) do config[group][key]=range.default end
end
local _,valid=P.validate(config);assert(valid)
config.enabled=true;_,valid=P.validate(config);assert(not valid)
config.source.url='https://example.org/guide';_,valid=P.validate(config);assert(valid)
for _,url in ipairs({'javascript:alert(1)','data:text/html,x','file:///tmp/x','http://example.org','https://user:pass@example.org','https://cfx-nui-volia/a','https://x\\y','https://x\ny'}) do
 config.source.url=url;_,valid=P.validate(config);assert(not valid,url)
end
config.source.url='https://example.org';config.layout.width=101;_,valid=P.validate(config);assert(not valid)
config.layout.width=35;config.viewport.zoom=0/0;_,valid=P.validate(config);assert(not valid)
config.viewport.zoom=100
local screen,input=true,true
e.Volia.Player.Settings={get=function()return config end}
e.Volia.UI.isScreenActive=function(id)return screen and id=='game'end
e.Volia.UI.isGameplayInputAvailable=function()return input end
e.Volia.UI.bindingKey=function(command)assert(command=='volia_hud_panel');return 'Caps Lock'end
local messages={};e.Volia.UI.send=function(value)messages[#messages+1]=value end
r.load('client/features/player/hud-panel.lua')
r.emit('volia:ui:ready',0);assert(messages[#messages].payload.visible)
r.emit('volia:hud-panel:toggle',0);assert(not messages[#messages].payload.visible)
r.emit('volia:hud-panel:toggle',0);assert(messages[#messages].payload.visible)
local count=#messages
input=false;r.emit('volia:hud-panel:toggle',0);assert(#messages==count)
input=true;screen=false;r.emit('volia:hud-panel:toggle',0);assert(#messages==count)
screen=true;config.enabled=false;r.emit('volia:hud-panel:toggle',0);assert(#messages==count)
r.emit('volia:player:character:loading',0);assert(messages[#messages].payload.visible)
local binding
for _,value in ipairs(e.Volia.UI.Contracts.keyBindings)do if value.command=='volia_hud_panel'then binding=value end end
assert(binding and binding.key=='CAPITAL')
print('PASS: HUD panel validation, shared settings bounds, Caps Lock toggle and input/lifecycle ownership')

config.enabled=true
r.emit('volia:hud-panel:toggle',0);assert(not messages[#messages].payload.visible)
r.emit('volia:user-settings:saved',0,'hudReferencePanel',config);assert(messages[#messages].payload.visible)
r.emit('volia:hud-panel:toggle',0);assert(not messages[#messages].payload.visible)
r.emit('volia:user-settings:saved',0,'compassEnabled',true);assert(not messages[#messages].payload.visible)
