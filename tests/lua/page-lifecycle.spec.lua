local Runtime = dofile('tests/lua/runtime.lua')
local r = Runtime.new()
local e = r.env
local focus, cursor, radar, invincible, frozen, camera = false, false, true, false, false, nil
local environment, cleanups, scopes = {}, 0, {}
local failFrame, failActivation = false, false
local paused, frontendReady, pauseState = false, false, 0
local noop = function() end
e.PlayerId = function()
	return 0
end
e.PlayerPedId = function()
	return 10
end
e.DoesEntityExist = function()
	return true
end
e.IsEntityVisible = function()
	return true
end
e.SetEntityVisible = noop
e.GetPlayerInvincible = function()
	return invincible
end
e.SetPlayerInvincible = function(_, value)
	invincible = value
end
e.SetNuiFocus = function(hasFocus, hasCursor)
	focus, cursor = hasFocus, hasCursor
end
e.DisplayRadar = function(value)
	radar = value
end
e.SetFrontendActive = noop
e.DisableFrontendThisFrame = noop
e.DisableAllControlActions = noop
e.IsPauseMenuActive = function()
	return paused
end
e.GetPauseMenuState = function()
	return pauseState
end
e.IsFrontendReadyForControl = function()
	return frontendReady
end
e.ShutdownLoadingScreen = noop
e.ShutdownLoadingScreenNui = noop
e.Volia.Player.Spawn = {
	isSpawning = function()
		return false
	end,
}
e.Volia.Presentation = {
	isActive = function(owner)
		return camera == owner
	end,
	start = function(owner)
		camera = owner
		return true
	end,
	update = function()
		frozen = true
		return true
	end,
	stop = function(owner)
		if camera == owner then
			camera = nil
			frozen = false
		end
	end,
}
e.Volia.World = {
	Time = {
		setPresentationOverride = function(id)
			environment[id] = true
		end,
		clearPresentationOverride = function(id)
			environment[id] = nil
		end,
	},
	Weather = { setPresentationOverride = noop, clearPresentationOverride = noop },
}
r.load('client/core/player/protection.lua')
r.load('client/core/ui/page-scope.lua')
r.load('client/core/ui/screens.lua')
local UI = e.Volia.UI
UI.registerScreen('character-creation', {
	presentation = { camera = {} },
	environment = { time = { 12, 0, 0 }, weather = 'EXTRASUNNY' },
	onState = function(_, scope)
		if scopes[#scopes] ~= scope then
			scope:own(function()
				cleanups = cleanups + 1
			end)
			scopes[#scopes + 1] = scope
		end
		if failActivation then
			error('injected activation failure')
		end
	end,
	onFrame = function()
		if failFrame then
			error('injected frame failure')
		end
	end,
	onClose = function()
		error('injected feature cleanup failure')
	end,
})
r.callbacks['ui-ready'](
	{
		version = UI.Contracts.version,
		sessionId = 'page-test',
		screenIds = { 'game', 'character-selection', 'character-creation', 'photo-studio' },
	},
	function(result)
		assert(result.ok)
	end
)
local revision = 0
local function open(id)
	revision = revision + 1
	r.emit('volia:ui:screen:changed', 0, { id = id, data = {} }, revision)
	r.advance(50)
end
open('character-creation')
assert(focus and cursor and not radar and invincible and frozen and camera == 'character-creation')
assert(environment['character-creation'])
local first = scopes[1]
open('character-creation')
assert(#scopes == 1 and cleanups == 0, 'State updates must retain activation and camera ownership')
open('game')
assert(not focus and not cursor and radar and not invincible and not frozen and not camera)
assert(not environment['character-creation'] and cleanups == 1)
local function lastPauseMessage()
	for index = #r.sent, 1, -1 do
		if r.sent[index].type == 'ui:pause-state' then return r.sent[index] end
	end
end
frontendReady, pauseState = true, 5
r.advance(100)
assert(not lastPauseMessage().active and UI.isGameplayInputAvailable(), 'Frontend startup alone must not hide the HUD or disable gameplay')
pauseState = 15
r.advance(50)
assert(not lastPauseMessage().active, 'Frontend readiness alone must not be treated as an open pause menu')
paused = 1
r.advance(50)
assert(lastPauseMessage().active and not UI.isGameplayInputAvailable(), 'An actual pause hides the UI and blocks gameplay, including numeric native BOOL')
local pauseMessage = lastPauseMessage()
r.advance(100)
assert(lastPauseMessage() == pauseMessage, 'An unchanged pause state must not resend NUI messages')
paused, pauseState = false, 30
r.advance(50)
assert(not lastPauseMessage().active and UI.isGameplayInputAvailable(), 'Closing the pause restores HUD visibility while the frontend is still shutting down')
frontendReady, pauseState = false, 0
r.emit('volia:ui:screen:changed', 0, { id = 'character-creation', data = {} }, revision - 1)
assert(not camera and not focus and not cursor, 'A delayed old server transition must not reopen a closed page or leave the cursor visible')
assert(not first:isCurrent() and not first:present({ camera = {} }), 'Late work cannot reacquire the camera')
open('character-creation')
assert(#scopes == 2 and scopes[2] ~= first)
failFrame = true
r.advance(50)
assert(not camera and not invincible and focus and radar and cleanups == 2, 'Frame failure releases all game requirements')
failFrame = false
r.callbacks['ui-screen-retry']({ sessionId = 'page-test', screenId = 'character-creation' }, function(result)
	assert(result.ok)
end)
r.advance(50)
assert(camera and focus)
r.emit('onClientResourceStop', 0, 'volia')
assert(not camera and not invincible and not frozen and not focus and not cursor and radar and cleanups == 3)
r.emit('onClientResourceStart', 0, 'volia')
failActivation = true
open('character-creation')
assert(
	not camera and not invincible and focus and radar and cleanups == 4,
	'Partial activation must unwind even when feature cleanup throws'
)
failActivation = false
open('game')
assert(UI.isGameplayInputAvailable(), 'Ігрове керування доступне лише на активному екрані гри')
local inputOwner, otherOwner = {}, {}
local releaseInput = UI.acquireGameplayInput(inputOwner)
assert(releaseInput and not UI.isGameplayInputAvailable() and UI.isGameplayInputAvailable(inputOwner))
assert(not UI.acquireGameplayInput(otherOwner) and not UI.toggleOverlay('game-menu'), 'Exclusive gameplay input blocks competing owners and overlays')
releaseInput();releaseInput()
assert(UI.isGameplayInputAvailable(), 'Releasing owned gameplay input restores availability exactly once')
local interaction = UI.Contracts.callbacks and r.callbacks['ui-interaction-state']
interaction({ sessionId = 'page-test', focus = true }, function(result)
	assert(result.ok)
end)
assert(focus and cursor and not UI.isGameplayInputAvailable(), 'Екран з інтерактивним накладенням має фокус і курсор')
interaction({ sessionId = 'page-test', focus = false }, function(result)
	assert(result.ok)
end)
assert(not focus and not cursor and UI.isGameplayInputAvailable(), 'Закрите накладення відновлює ігрове керування й ховає курсор')
interaction({ sessionId = 'page-test', focus = false, gameplayHudVisible = true }, function(result) assert(result.ok) end)
assert(UI.isGameplayHudVisible(), 'Спільний стан видимості HUD доступний локальним компонентам')
interaction({ sessionId = 'old-session', gameplayHudVisible = false }, function(result) assert(not result.ok) end)
assert(UI.isGameplayHudVisible(), 'Застаріла сесія не змінює видимість HUD')
interaction({ sessionId = 'page-test', gameplayHudVisible = false }, function(result) assert(result.ok) end)
assert(not UI.isGameplayHudVisible())
local setInvincible = e.SetPlayerInvincible
local firstNative = true
e.SetPlayerInvincible = function(player, value)
	setInvincible(player, value)
	if value and firstNative then
		firstNative = false
		error('native failed after applying invincibility')
	end
end
open('character-creation')
assert(not invincible and not camera, 'Cleanup must be registered before a native acquires a resource')
local pauseHeld, blocked = true, 0
local disabledGroups, enabledControls = {}, {}
e.DisableAllControlActions = function(group) disabledGroups[group]=true end
e.EnableControlAction = function(group, control) assert(group==0);enabledControls[control]=true end
UI.blockGameplayControlsWithCamera()
assert(disabledGroups[0] and disabledGroups[1] and disabledGroups[2], 'Gameplay control groups remain blocked')
for control=1,6 do assert(enabledControls[control], 'Camera controls remain available') end
assert(not enabledControls[24] and not enabledControls[51], 'Attack and interaction remain blocked')
e.DisableControlAction = function(_, control) if control==199 or control==200 or control==322 then blocked=blocked+1 end end
e.IsDisabledControlPressed = function(_, control) return control==200 and pauseHeld end
UI.consumeGameplayControl(51,500)
assert(UI.isGameplayControlConsumed(51),'A completed minigame consumes its activation control')
r.advance(499);assert(UI.isGameplayControlConsumed(51),'Follow-up input is suppressed briefly')
r.advance(2);assert(not UI.isGameplayControlConsumed(51),'Control is available after the grace period and release')
UI.consumePausePress()
assert(blocked==9, 'Pause controls are suppressed immediately on all input groups')
r.advance(3)
local whileHeld=blocked
r.advance(3)
assert(blocked>whileHeld, 'The cancelling press remains suppressed while held')
pauseHeld=false;r.advance(3)
local released=blocked;r.advance(3)
assert(blocked==released, 'Pause suppression stops after the cancelling press is released')
print(
	'PASS: real page lifecycle, repeated state, reopen, stale work, frame/activation failures, throwing cleanup and resource-stop release'
)
