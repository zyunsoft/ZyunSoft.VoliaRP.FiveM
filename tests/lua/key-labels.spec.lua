local Runtime=dofile('tests/lua/runtime.lua');local r=Runtime.new();local e=r.env
local label='t_K';local command
local noop=function()end
e.RegisterCommand,e.RegisterKeyMapping=noop,noop
e.GetHashKey=function(value)command=value;return 123 end
e.GetControlInstructionalButton=function()return label end
e.Volia.UI={isGameplayInputAvailable=function()return false end,isScreenActive=function()return false end}
r.load('client/core/ui/key-bindings.lua')
assert(e.Volia.UI.bindingKey('volia_confirmation_accept')=='K' and command=='+volia_confirmation_accept','Hold mapping uses registered +command hash')
label='t_L';assert(e.Volia.UI.bindingKey('volia_confirmation_accept')=='L','Remapped key replaces default hint')
label='b_173';assert(e.Volia.UI.bindingKey('volia_context_favorite')=='F4')
label='b_1004';assert(e.Volia.UI.controlKey(177,'Backspace')=='⌫')
label='b_2000';assert(e.Volia.UI.controlKey(51,'E')=='Space')
print('PASS: current native/custom key labels, hold command hash and special keys')
