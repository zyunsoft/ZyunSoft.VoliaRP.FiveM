local Runtime = dofile('tests/lua/runtime.lua')
local r = Runtime.new()
local e = r.env
local target, released
local inVehicle, entering, focused = false, false, false
local exists = { [1] = true, [10] = true, [20] = true }
local positions = { [1]={x=0,y=0,z=0}, [10]={x=4.5,y=0,z=0}, [20]={x=2,y=0,z=0} }
local vehicleNetworkId = 100
local vehicleRotated = false
e.GetVehicleClass=function()return 0 end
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
e.NetworkGetNetworkIdFromEntity = function() return vehicleNetworkId end
e.GetEntityCoords = function(entity) return positions[entity] end
e.GetEntityModel = function() return 7 end
e.GetModelDimensions = function() return {x=-2,y=-1,z=-1}, {x=2,y=1,z=1} end
e.GetOffsetFromEntityGivenWorldCoords = function(entity, x, y, z)
	local pos = positions[entity]
	local dx, dy = x-pos.x, y-pos.y
	return vehicleRotated and {x=dy,y=-dx,z=z-pos.z} or {x=dx,y=dy,z=z-pos.z}
end
e.GetControlInstructionalButton = function(_, control) assert(control == 51); return 't_K' end
e.IsDisabledControlJustPressed = function() return false end
e.IsDisabledControlJustReleased = function(_, control) return released and control == 51 end
e.Volia.Player.Spawn = { isSpawning = function() return false end }
e.Volia.Targeting = { getTarget = function() return target end }
r.load('client/core/ui/page-scope.lua')
r.load('client/core/ui/screens.lua')
r.load('client/core/ui/control-labels.lua')
r.load('client/core/context-menu/registry.lua')
r.load('shared/player/vehicle.lua');r.load('shared/player/vehicle-presentation.lua')
r.load('client/features/vehicle/seats.lua')
r.load('client/features/vehicle/presentation.lua');r.load('client/features/context-menu/targets.lua')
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
local function canAct(menuId)
	local result
	r.callbacks['context-menu-validate']({menuId=menuId}, function(value) result=value end)
	return result.ok and result.allowed
end
tap()
assert(#messages('ui:context-menu') == 0, 'No aimed target means no menu')
target = { providerId='vehicle', entity=10, distance=2 }
e.Volia.Vehicle.Maneuvers={options=function(entity) assert(entity==10);return {networkId=100,push=true,flip=false} end}
tap()
local menus = messages('ui:context-menu')
local initialOptions = messages('ui:vehicle-maneuver-options')
assert(#initialOptions==1 and initialOptions[1].push, 'Vehicle actions are sent before the menu opens')
assert(#menus == 1 and menus[1].menuId == 'target-vehicle', 'A single short press opens the vehicle menu')
assert(menus[1].toggleKey == 'K' and menus[1].context.networkId == 100 and menus[1].validateBeforeAction, 'Native rebind, validation and target identity reach NUI')
assert(menus[1].activateKey == 'K', 'Context Action remains activation even when it also opens the menu')
interaction('target-vehicle')
target = nil -- The scanner clears its result when the menu takes focus.
r.advance(1000)
assert(focused and #messages('ui:overlay-close') == 0, 'Releasing the key and losing scanner focus must not close the menu')
assert(canAct('target-vehicle'), 'Vehicle body is in range even when its center is farther than three meters')
positions[10] = {x=0,y=4.5,z=0}; vehicleRotated = true
assert(canAct('target-vehicle'), 'Range follows the orientation and long side of the vehicle')
positions[10] = {x=4.5,y=0,z=0}; vehicleRotated = false
positions[1].x = -0.6
assert(not canAct('target-vehicle'), 'The local player moving away also blocks actions')
positions[1].x = 0
positions[10].x = 5.1
assert(not canAct('target-vehicle'), 'A moving vehicle blocks actions immediately before the overlay guard runs')
r.advance(1)
assert(#messages('ui:overlay-close') == 1, 'A distant vehicle closes the menu')
interaction(nil)
positions[10].x = 4.5
target = { providerId='vehicle', entity=10, distance=2 }
tap(); interaction('target-vehicle'); target = nil; r.advance(50)
vehicleNetworkId = 101
assert(not canAct('target-vehicle'), 'Reusing the entity handle for a different network vehicle is rejected')
r.advance(1)
assert(#messages('ui:overlay-close') == 2)
interaction(nil)
vehicleNetworkId = 100
target = { providerId='vehicle', entity=10, distance=2 }
tap(); interaction('target-vehicle'); target = nil; r.advance(50)
tap()
assert(#messages('ui:context-menu') == 3, 'Focused NUI owns subsequent input')
exists[10] = false
r.advance(1)
assert(#messages('ui:overlay-close') == 3, 'A despawned target invalidates the open menu')
interaction(nil)
exists[10] = true
target = { providerId='player', entity=20, playerServerId=42, distance=1.5 }
tap()
menus = messages('ui:context-menu')
assert(#menus == 4 and menus[4].menuId == 'target-player' and menus[4].context.playerServerId == 42, 'Another player has a separate menu')
interaction('target-player')
target = nil
r.advance(100)
assert(#messages('ui:overlay-close') == 3 and canAct('target-player'), 'Player menu remains open after a tap too')
positions[20].x = 3.01
assert(not canAct('target-player'), 'A player moving away blocks actions immediately')
r.advance(1)
assert(#messages('ui:overlay-close') == 4, 'A distant player closes the menu')
interaction(nil)
positions[20].x = 2
target = { providerId='player', entity=20, playerServerId=42, distance=1.5 }
tap(); interaction('target-player'); target = nil; r.advance(50)
inVehicle = true
r.advance(1)
assert(#messages('ui:overlay-close') == 5, 'Vehicle entry closes the target menu')
interaction(nil)
target = { providerId='vehicle', entity=10, distance=2 }
tap()
assert(#messages('ui:context-menu') == 5, 'Context Action remains available to the engine inside a vehicle')
inVehicle, entering = false, true
tap()
assert(#messages('ui:context-menu') == 5, 'No target menu during vehicle entry')
entering = false
positions[10].x = 5.1
target.distance = 4
tap()
assert(#messages('ui:context-menu') == 5, 'Out-of-range targets are rejected')
positions[10].x=4.5;target.distance=2
e.IsDisabledControlPressed=function() return false end
e.Volia.UI.consumeGameplayControl(51,500)
tap();assert(#messages('ui:context-menu')==5,'The completed minigame press cannot reopen the target menu')
r.advance(501);tap();assert(#messages('ui:context-menu')==6,'The target menu works again after the control is released')
interaction(nil)
io.write('PASS: target menu short press, native rebind, latched lifetime, separate contexts and invalidation\n')

positions[10].x=4.5;target.distance=2
local seatsFree=true
e.GetVehicleModelNumberOfSeats=function() return 4 end
e.IsVehicleSeatFree=function() return seatsFree end
local entered=0
e.Volia.Vehicle.Entry={requestSeat=function(entity,seat,callback) entered=entered+1;callback({ok=true}) end}
r.emit('volia:context-menu:target:vehicle-seats:open',0,10)
local seatMenu=messages('ui:context-menu')
assert(seatMenu[#seatMenu].menuId=='target-vehicle-seats' and #seatMenu[#seatMenu].context.availableSeats==4, 'Seat menu contains all free seats')
for index,label in ipairs({'Водійське місце','Переднє пасажирське місце','Заднє ліве місце','Заднє праве місце'}) do
	assert(seatMenu[#seatMenu].context.availableSeats[index].label==label)
end
assert(seatMenu[#seatMenu].activateKey=='K', 'Seat selection shares the native Context Action activation')
interaction('target-vehicle-seats');target=nil
local result
r.callbacks['vehicle-enter-seat']({seat=0,networkId=100},function(v) result=v end)
assert(result.ok and entered==1, 'A valid selected seat uses the common entry handler')
positions[10].x=6
r.callbacks['vehicle-enter-seat']({seat=0,networkId=100},function(v) result=v end)
assert(not result.ok and entered==1, 'Direct seat callbacks also enforce the central menu distance rule')
r.advance(1);interaction(nil)
positions[10].x=4.5;target={providerId='vehicle',entity=10,distance=2};seatsFree=false
local before=#messages('ui:context-menu')
r.emit('volia:context-menu:target:vehicle-seats:open',0,10)
assert(#messages('ui:context-menu')==before and #messages('ui:notification')>0, 'No available seats shows a toast instead of an empty menu')
assert(not e.Volia.ContextMenus.isTargetInRange(99,3,'entity'), 'Native false represented as zero must reject a missing target')
print('PASS: seat menu, central action validation, moving target and no-seat toast')
