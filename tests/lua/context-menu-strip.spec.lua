local Runtime=dofile('tests/lua/runtime.lua');local r=Runtime.new();local e=r.env
local open=true;local session='vehicle-10';local pressed={};local disabled={};local consumed={};local leased=false
local ui={isScreenActive=function()return true end,isGameplayInputAvailable=function()return open end,
 bindingKey=function()return 'F4' end,registerOverlayGuard=function()end,
 acquireGameplayControls=function(owner,controls)
  assert(owner=='context-menu');leased=true
  for _,control in ipairs(controls)do disabled[control]=true end
  return function()leased=false end
 end,consumeGameplayControls=function(controls)for _,control in ipairs(controls)do consumed[control]=true end end,consumePausePress=function()consumed.pause=true end}
e.Volia.UI=ui
e.IsPauseMenuActive=function()return false end
e.GetControlInstructionalButton=function(_,control)return 't_'..control end
e.DisableControlAction=function(_,control)disabled[control]=true end
e.IsDisabledControlJustPressed=function(_,control)local value=pressed[control];pressed[control]=nil;return value end
r.load('client/core/ui/control-labels.lua')
r.load('client/core/context-menu/registry.lua')
local m=e.Volia.ContextMenus
local dispose=m.register('strip',{presentation='strip',control=244,sessionKey=function()return session end,canOpen=function()return open end,context=function()return {networkId=10}end})
m.toggle('strip');assert(leased and m.canAct('strip') and disabled[24] and disabled[25] and disabled[114] and disabled[331] and not disabled[86] and not disabled[51],'Mouse actions claimed, horn and Context Action free')
r.advance(1)
assert(not disabled[71] and not disabled[72] and not disabled[1] and not disabled[2],'Driving and camera controls remain free')
pressed[24]=true;r.advance(1)
assert(r.sent[#r.sent].type=='ui:context-menu-input' and r.sent[#r.sent].payload.action=='activate')
for slot,control in ipairs({157,158,160,164,165})do
 assert(disabled[control]);pressed={[control]=true};r.advance(1)
 assert(r.sent[#r.sent].payload.action=='select' and r.sent[#r.sent].payload.index==slot)
end
pressed={}
local result;r.callbacks['context-menu-validate']({menuId='strip'},function(value)result=value end);assert(result.allowed)
session='vehicle-20';assert(not m.canAct('strip'),'A changed vehicle invalidates the original session immediately');r.advance(250)
assert(not leased and consumed[24] and consumed[25] and not consumed[51] and not consumed[86],'Close consumes mouse clicks only')
m.toggle('strip');pressed[200]=true;r.advance(1)
assert(not leased and consumed.pause,'Escape cannot open pause after closing menu')
m.toggle('strip');open=false;r.advance(100)
assert(not leased,'Focus owner closes strip and releases leases')
print('PASS: strip input claims, movement/camera, activation, bound session, Escape and focus cleanup')

open=true;m.toggle('strip');assert(leased)
dispose();assert(not leased and not m.canAct('strip'),'Disposal releases active input immediately')
m.register('broken',{presentation='strip',canOpen=function()return true end,sessionKey=function()error('session failure')end})
m.toggle('broken');assert(not leased and not m.canAct('broken'),'Broken session callback cannot leak input ownership')
