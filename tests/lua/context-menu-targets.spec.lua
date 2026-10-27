local Runtime = dofile('tests/lua/runtime.lua')
local r = Runtime.new()
local e = r.env
local target, released
local inVehicle, entering, focused = false, false, false
local exists = { [1] = true, [10] = true, [20] = true }
local noop = function() end
e.SetNuiFocus = function(value) focused = value end
e.DisplayRadar, e.SetFrontendActive, e.DisableFrontendThisFrame = noop, noop, noop
e.DisableAllControlActions, e.DisableControlAction = noop, noop
e.RegisterCommand, e.RegisterKeyMapping = noop, noop
e.IsPauseMenuActive, e.GetPauseMenuState = function() return 0 end, function() return 0 end
e.IsFrontendReadyForControl = function() return false end
e.PlayerPedId, e.PlayerId = function() return 1 end, function() return 0 end
e.DoesEntityExist = function(entity) return exists[entity] and 1 or 0 end
e.IsEntityDead, e.IsPlayerSwitchInProgress = function() return 0 end, function() return 0 end
e.IsPedInAnyVehicle = function() return inVehicle end
e.IsPedGettingIntoAVehicle = function() return entering end
e.IsEntityAVehicle = function(entity) return entity == 10 and 1 or 0 end
e.IsEntityAPed, e.IsPedAPlayer = function(entity) return entity == 20 end, function(entity) return entity == 20 end
e.NetworkGetPlayerIndexFromPed = function() return 2 end
e.NetworkIsPlayerActive = function() return 1 end
e.GetPlayerServerId = function() return 42 end
e.NetworkGetNetworkIdFromEntity = function() return 100 end
e.GetControlInstructionalButton = function(_, control) assert(control == 51); return 't_K' end
e.IsDisabledControlJustPressed = function() return false end
e.IsDisabledControlJustReleased = function(_, control) return released and control == 51 end
e.Volia.Player.Spawn = { isSpawning = function() return false end }
e.Volia.Targeting = { getTarget = function() return target end }
r.load('client/core/ui/page-scope.lua')
r.load('client/core/ui/screens.lua')
r.load('client/core/context-menu/registry.lua')
r.load('client/features/context-menu/targets.lua')
r.load('client/core/ui/key-bindings.lua')
r.callbacks['ui-ready']({version=e.Volia.UI.Contracts.version,sessionId='targets',screenIds={'game','character-selection','character-creation','photo-studio'}}, function(result) assert(result.ok) end)
r.emit('volia:ui:screen:changed', 0, {id='game',data={}}, 1)
r.advance(1)
local function messages(kind)
	local result = {}
	for _, message in ipairs(r.sent) do if message.type == kind then result[#result + 1] = message.payload end end
	return result
end
local function tap()
	-- One frame, including a target acquired since the previous input frame.
	released = true; r.advance(1); released = false; r.advance(1)
end
local function interaction(menuId)
	r.callbacks['ui-interaction-state']({sessionId='targets',focus=menuId~=nil,overlayId=menuId and 'context-menu',contextMenuId=menuId}, function(result) assert(result.ok) end)
end
tap()
assert(#messages('ui:context-menu') == 0, 'No aimed target means no menu')
target = { providerId='vehicle', entity=10, distance=2 }
tap()
local menus = messages('ui:context-menu')
assert(#menus == 1 and menus[1].menuId == 'target-vehicle', 'A single short press opens the vehicle menu')
assert(menus[1].toggleKey == 'K' and menus[1].context.networkId == 100, 'Native rebind and target identity reach NUI')
interaction('target-vehicle')
target = nil -- The scanner clears its result when the menu takes focus.
r.advance(1000)
assert(focused and #messages('ui:overlay-close') == 0, 'Releasing the key and losing scanner focus must not close the menu')
tap()
assert(#messages('ui:context-menu') == 1, 'Focused NUI owns subsequent input')
exists[10] = false
r.advance(1)
assert(#messages('ui:overlay-close') == 1, 'A despawned target invalidates the open menu')
interaction(nil)
exists[10] = true
target = { providerId='player', entity=20, playerServerId=42, distance=1.5 }
tap()
menus = messages('ui:context-menu')
assert(#menus == 2 and menus[2].menuId == 'target-player' and menus[2].context.playerServerId == 42, 'Another player has a separate menu')
interaction('target-player')
target = nil
r.advance(100)
assert(#messages('ui:overlay-close') == 1, 'Player menu remains open after a tap too')
inVehicle = true
r.advance(1)
assert(#messages('ui:overlay-close') == 2, 'Vehicle entry closes the target menu')
interaction(nil)
target = { providerId='vehicle', entity=10, distance=2 }
tap()
assert(#messages('ui:context-menu') == 2, 'Context Action remains available to the engine inside a vehicle')
inVehicle, entering = false, true
tap()
assert(#messages('ui:context-menu') == 2, 'No target menu during vehicle entry')
entering = false
target.distance = 4
tap()
assert(#messages('ui:context-menu') == 2, 'Out-of-range targets are rejected')
io.write('PASS: target menu short press, native rebind, latched lifetime, separate contexts and invalidation\n')
