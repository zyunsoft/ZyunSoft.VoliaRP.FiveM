local Runtime = dofile('tests/lua/runtime.lua')
local r = Runtime.new()
local e = r.env
local ped, gameplay, loaded, vehicle, dead, armed = 1, true, true, false, false, false
local taskActive, flag, starts, clears, removed = false, false, 0, 0, 0
local pitch, heading, camera = 0, 0, 0
local signals = {}
e.Volia.UI = { isGameplayInputAvailable = function() return gameplay end }
e.PlayerPedId = function() return ped end
e.PlayerId = function() return 0 end
e.DoesEntityExist = function(value) return value == 1 or value == 2 end
e.IsPauseMenuActive = function() return false end
e.IsEntityDead = function() return dead end
e.IsPedRagdoll = function() return false end
e.IsPedFalling = function() return false end
e.IsPedInAnyVehicle = function() return vehicle end
e.IsPedArmed = function() return armed end
e.IsPlayerFreeAiming = function() return false end
e.IsPlayerSwitchInProgress = function() return false end
e.RequestAnimDict = function(value) assert(value == 'anim@mp_point') end
e.HasAnimDictLoaded = function() return loaded end
e.RemoveAnimDict = function() removed = removed + 1 end
e.GetPedConfigFlag = function() return flag end
e.SetPedConfigFlag = function(_, id, value) assert(id == 36); flag = value end
e.TaskMoveNetworkByName = function(value, name)
	assert(value == ped and name == 'task_mp_pointing')
	starts = starts + 1
	taskActive = true
end
e.IsTaskMoveNetworkActive = function() return taskActive end
e.RequestTaskMoveNetworkStateTransition = function(_, value) assert(value == 'Stop'); taskActive = false end
e.ClearPedSecondaryTask = function() clears = clears + 1 end
e.GetGameplayCamRelativePitch = function() return pitch end
e.GetGameplayCamRelativeHeading = function() return heading end
e.GetFollowPedCamViewMode = function() return camera end
e.SetTaskMoveNetworkSignalFloat = function(_, name, value) signals[name] = value end
e.SetTaskMoveNetworkSignalBool = e.SetTaskMoveNetworkSignalFloat
e.IsPedHuman = function() return true end
for _, name in ipairs({'IsPedClimbing','IsEntityInWater','IsPedInMeleeCombat','IsPedGettingIntoAVehicle'}) do e[name] = function() return false end end
r.load('client/core/animations/service.lua')
r.load('client/features/player/pointing.lua')
local function toggle() r.emit('volia:player:pointing:toggle', 0); r.advance(1) end
toggle()
assert(starts == 1 and taskActive and flag)
assert(signals.Pitch == 70 / 112 and signals.Heading == 0.5)
pitch, heading, camera = 100, -300, 4
r.advance(1)
assert(signals.Pitch == 1 and signals.Heading == 1 and signals.isFirstPerson)
toggle()
assert(not taskActive and not flag and clears == 1, 'Second press stops pointing and restores flags')
loaded = false
toggle()
local previousStarts = starts
toggle()
loaded = true
r.advance(5)
assert(starts == previousStarts and not taskActive and not flag, 'Toggle cancels pending animation load')
loaded = false
toggle()
r.advance(5001)
loaded = true
r.advance(10)
assert(starts == previousStarts, 'Animation load timeout cannot start a delayed gesture')
toggle()
gameplay = false
r.advance(1)
assert(not taskActive and not flag, 'Menu focus stops pointing')
toggle()
assert(not taskActive and starts == previousStarts + 1, 'Menu focus prevents starting')
gameplay, vehicle = true, true
toggle()
assert(not taskActive, 'Pointing does not start in vehicles')
vehicle, armed = false, true
toggle()
assert(not taskActive, 'Pointing requires free hands')
armed = false
toggle()
dead = true
r.advance(1)
assert(not taskActive and not flag, 'Death stops pointing')
dead = false
toggle()
ped = 2
r.advance(1)
assert(not taskActive and not flag, 'Changing ped releases the previous gesture')
taskActive = true
local beforeConflict = starts
toggle()
assert(starts == beforeConflict and taskActive, 'Pointing must not replace an existing move-network task')
taskActive = false
loaded = false
toggle()
taskActive = true
loaded = true
r.advance(1)
assert(starts == beforeConflict and taskActive, 'A task started during dictionary loading retains ownership')
taskActive = false
flag = true
toggle()
local stanceActive = true
e.Volia.Player.Stance = {isActive=function() return stanceActive end}
r.emit('volia:player:stance:changed', 0, 'prone')
assert(not taskActive and flag, 'A stance transition releases pointing through its shared lifecycle event')
local startsBeforeStance = starts
toggle()
assert(starts == startsBeforeStance, 'Pointing cannot start while a locomotion stance owns the ped')
stanceActive = false
toggle()
r.emit('onClientResourceStop', 0, 'other')
assert(taskActive)
r.emit('onClientResourceStop', 0, 'volia')
assert(not taskActive and flag, 'Resource stop restores pre-existing flag value')
assert(removed > 0)
io.write('PASS: pointing toggle, camera signals, load cancellation, timeout, focus, vehicles, weapons, death and cleanup\n')
