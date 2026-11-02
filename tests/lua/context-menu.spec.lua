local Runtime = dofile('tests/lua/runtime.lua')
local r = Runtime.new()
local e = r.env
local vehicle, dead, switching = 0, 0, 0
local focused, blocked = false, 0
local noop = function() end
e.SetNuiFocus = function(value) focused = value end
e.DisplayRadar, e.SetFrontendActive, e.DisableFrontendThisFrame = noop, noop, noop
e.DisableAllControlActions = function() blocked = blocked + 1 end
e.IsPauseMenuActive = function() return 0 end
e.GetPauseMenuState = function() return 0 end
e.IsFrontendReadyForControl = function() return false end
e.PlayerPedId = function() return 1 end
e.DoesEntityExist = function() return 1 end
e.IsEntityDead = function() return dead end
e.IsPedInAnyVehicle = function(_, entering) assert(entering == true); return vehicle end
e.IsPlayerSwitchInProgress = function() return switching end
e.GetControlInstructionalButton = function(_, control)
	assert(control == 244 or control == 51)
	return control == 244 and 't_K' or 't_J'
end
e.Volia.Player.Spawn = { isSpawning = function() return false end }
r.load('client/core/ui/page-scope.lua')
r.load('client/core/ui/screens.lua')
r.load('client/core/ui/control-labels.lua')
r.load('client/core/context-menu/registry.lua')
r.load('client/features/context-menu/personal.lua')
r.callbacks['ui-ready']({version=e.Volia.UI.Contracts.version,sessionId='menu',screenIds={'game','character-selection','character-creation','photo-studio'}}, function(result) assert(result.ok) end)
r.emit('volia:ui:screen:changed', 0, {id='game',data={}}, 1)
r.advance(1)
local function messages(kind)
	local result = {}
	for _, message in ipairs(r.sent) do if message.type == kind then result[#result + 1] = message end end
	return result
end
r.emit('volia:context-menu:personal:toggle', 0)
assert(#messages('ui:context-menu') == 1)
assert(messages('ui:context-menu')[1].payload.toggleKey == 'K', 'The UI close key follows the remapped native Interaction Menu binding')
assert(messages('ui:context-menu')[1].payload.activateKey == 'J', 'All context menus use the remapped native Context Action for activation')
vehicle = true
r.emit('volia:context-menu:personal:toggle', 0)
assert(#messages('ui:context-menu') == 1, 'All vehicle seats and vehicle types must prevent opening')
vehicle, dead = false, true
r.emit('volia:context-menu:personal:toggle', 0)
assert(#messages('ui:context-menu') == 1)
dead = false
local function interaction(overlay)
	r.callbacks['ui-interaction-state']({sessionId='menu',focus=overlay~=nil,overlayId=overlay,contextMenuId=overlay=='context-menu' and 'personal' or nil}, function(result) assert(result.ok) end)
end
interaction('chat-composer')
r.emit('volia:context-menu:personal:toggle', 0)
assert(#messages('ui:context-menu') == 1, 'Another focused surface prevents opening')
interaction('context-menu')
r.advance(50)
assert(focused and blocked > 0, 'Focus and game controls are owned by the central UI loop')
vehicle = true
r.advance(1)
assert(#messages('ui:overlay-close') == 1, 'Entering a vehicle closes the menu automatically')
r.advance(10)
assert(#messages('ui:overlay-close') == 1, 'An invalid context sends only one close request')
interaction(nil)
local blockedAtClose = blocked
r.advance(10)
assert(not focused and blocked == blockedAtClose, 'Closing releases only the overlay-owned focus and controls')
vehicle = false
r.emit('volia:context-menu:personal:toggle', 0)
assert(#messages('ui:context-menu') == 2)
interaction('context-menu')
switching = true
r.advance(50)
assert(#messages('ui:overlay-close') == 2, 'Changing character closes the menu')
interaction(nil)
r.emit('onClientResourceStop', 0, 'volia')
assert(not focused, 'Stopping the resource releases the cursor')
io.write('PASS: context menu on-foot gating, native rebind, central controls, focus, vehicle entry, character switch and lifecycle\n')

e.DisableControlAction=function()end
e.IsDisabledControlPressed=function()return true end
local first=assert(e.Volia.UI.acquireGameplayControls('test',{51,86}))
assert(e.Volia.UI.isGameplayControlConsumed(51) and not e.Volia.UI.isGameplayControlConsumed(51,'test'))
assert(not e.Volia.UI.acquireGameplayControls('other',{51}),'Overlapping control lease must fail')
first();local second=assert(e.Volia.UI.acquireGameplayControls('test',{51}));first()
assert(e.Volia.UI.isGameplayControlConsumed(51),'Old release cannot clear a newer lease')
second();e.Volia.UI.consumeGameplayControl(51,0,true);r.advance(2200)
assert(e.Volia.UI.isGameplayControlConsumed(51),'Held menu activation remains consumed beyond two seconds')
e.IsDisabledControlPressed=function()return false end;r.advance(2)
assert(not e.Volia.UI.isGameplayControlConsumed(51))
