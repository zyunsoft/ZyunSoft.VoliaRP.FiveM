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
e.json={object=function()return {}end}
r.load('shared/player/actions.lua')
r.load('client/core/ui/transport.lua')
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
local releasePolicy=e.Volia.Player.Actions.register('repair-test',function(action)return action=='vehicle:repair' end)
assert(not UI.acquireGameplayInput(inputOwner),'Generic gameplay remains blocked by the actor policy')
releaseInput=UI.acquireGameplayInput(inputOwner,'vehicle:repair')
assert(releaseInput and UI.isGameplayInputAvailable(inputOwner,'vehicle:repair') and not UI.isGameplayInputAvailable(inputOwner),'A domain input lease honors its own action without unlocking other gameplay')
assert(not UI.acquireGameplayInput(otherOwner,'vehicle:repair'),'A permitted action still cannot steal input')
releaseInput();releasePolicy()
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

-- Exercise repair through the real NUI transport, screen focus and timed-action service.
open('game')
r.load('shared/player/vehicle.lua');r.load('shared/vehicle/state.lua')
local menuOpen,beginReply,finished,closeResult,cancelled=true,nil,0,nil,0
local vector={};vector.__sub=function(a,b)return setmetatable({x=a.x-b.x},vector)end;vector.__len=function(a)return math.abs(a.x)end
e.GetEntityCoords=function(entity)return setmetatable({x=entity==10 and 0 or 1,y=0,z=0},vector)end
e.GetEntityModel=function()return 123 end
e.NetworkGetEntityFromNetworkId=function()return 20 end;e.NetworkGetNetworkIdFromEntity=function()return 44 end
e.IsEntityDead=function()return false end;e.IsPedInAnyVehicle=function()return false end;e.GetEntitySpeed=function()return 0 end
e.IsDisabledControlJustPressed=function()return false end
e.Volia.Cooldowns={tryAction=function()return true end}
e.Volia.ContextMenus={canAct=function()return menuOpen end,activeTarget=function()return menuOpen and 20 or nil end,close=function()
 menuOpen=false
 e.SetTimeout(50,function()interaction({sessionId='page-test',focus=false,gameplayHudVisible=true},function(result)closeResult=result end)end)
end}
UI.requestServer=function(name,_,done)
 if name=='vehicle-repair-begin'then beginReply=done
 elseif name=='vehicle-repair-finish'then finished=finished+1;done({ok=true})
 elseif name=='vehicle-repair-cancel'then cancelled=cancelled+1;done({ok=true})
 else done({ok=true})end
end
local animation={}
dofile('tests/lua/repair-animation-fixture.lua')(r,animation)
r.load('client/core/minigames/service.lua');r.load('client/core/minigames/timed-action.lua')
r.load('client/features/vehicle/repair.lua')
interaction({sessionId='page-test',focus=true,overlayId='context-menu',contextMenuId='target-vehicle'},function(result)assert(result.ok)end)
local repairReply
r.callbacks['vehicle-repair-start']({networkId=44},function(result)repairReply=result end)
assert(beginReply and focus and cursor)
beginReply({ok=true,sessionId='repair-focus'})
r.advance(60)
assert(repairReply.ok and closeResult and closeResult.ok and not focus and not cursor,'Closing the real menu must release NUI focus while repair blocks other actions')
assert(e.Volia.Minigames.isActive() and animation.playing and not UI.isGameplayInputAvailable(),'Repair progress and shared animation own input after the NUI focus handoff')
local stale
interaction({sessionId='old-session',focus=true},function(result)stale=result end)
assert(not stale.ok and not focus,'Lifecycle classification must preserve the UI session validation')
r.advance(4001)
assert(finished==1 and not e.Volia.Minigames.isActive() and not animation.playing and UI.isGameplayInputAvailable(),'The real timed repair completes and releases gameplay once')
print('PASS: repair through real NUI transport, delayed focus release, domain input ownership, stale session validation and timed completion')

menuOpen=true
interaction({sessionId='page-test',focus=true},function(result)assert(result.ok)end)
r.callbacks['vehicle-repair-start']({networkId=44},function(result)assert(result.ok)end)
beginReply({ok=true,sessionId='repair-escape'});r.advance(60)
assert(e.Volia.Minigames.isActive())
local escape=true
e.IsDisabledControlJustPressed=function(_,control)if escape and control==322 then escape=false;return true end;return false end
r.advance(2)
assert(cancelled==1 and not e.Volia.Minigames.isActive() and not animation.playing and not focus and not cursor and UI.isGameplayInputAvailable(),'Escape releases real repair progress, actor policy and input after the handoff')
r.advance(4001);assert(finished==1,'Cancelled real progress cannot submit a late finish')
print('PASS: Escape cancellation through real repair input and progress services')
