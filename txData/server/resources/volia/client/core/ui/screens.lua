Volia = Volia or {}
Volia.UI = Volia.UI or {}

local currentScreen
local currentScope
local currentScreenDefinition
local contracts = Volia.UI.Contracts
local screenDefinitions = {}
local registeredScreens = {}
for id, policy in pairs(contracts.screens) do
	screenDefinitions[id] = {}
	for field, value in pairs(policy) do
		screenDefinitions[id][field] = value
	end
end
local screenRevision = 0
local serverRevision = -1
local screenFailed = false
local loadscreenClosed = false
local screenDisplayed = false
local characterSpawned = false
local characterFailed = false
local lastAcknowledgedScreenId
local pauseMenuActive
local recoveryFocus = false
local uiHasFocus = false
local gameplayInputOwner
local gameplayInputLeaseCount=0
local consumedGameplayControls = {}
local gameplayControlOwners = {}
local leasedControlLoop=false
function Volia.UI.acquireGameplayControls(owner, controls)
	assert(type(owner)=='string' and owner~='' and type(controls)=='table' and #controls>0,'Invalid control lease')
	for _,control in ipairs(controls) do if gameplayControlOwners[control] then return nil end end
	for _,control in ipairs(controls) do gameplayControlOwners[control]=owner;for group=0,2 do DisableControlAction(group,control,true) end end
	if not leasedControlLoop then
		leasedControlLoop=true
		CreateThread(function()
			while next(gameplayControlOwners) do
				for control in pairs(gameplayControlOwners) do for group=0,2 do DisableControlAction(group,control,true) end end
				Wait(0)
			end
			leasedControlLoop=false
		end)
	end
	local released=false
	return function()
		if released then return end
		released=true
		for _,control in ipairs(controls) do if gameplayControlOwners[control]==owner then gameplayControlOwners[control]=nil end end
	end
end
function Volia.UI.isGameplayControlConsumed(control, owner)
	return consumedGameplayControls[control] ~= nil or (gameplayControlOwners[control]~=nil and gameplayControlOwners[control]~=owner)
end
-- A control group shares one release boundary (for example mouse aliases in different vehicles).
function Volia.UI.consumeGameplayControls(controls, minimumMs, untilRelease)
	local marker = {}
	for _, control in ipairs(controls) do consumedGameplayControls[control] = marker end
	CreateThread(function()
		local started = GetGameTimer()
		repeat
			local active = false
			for _, control in ipairs(controls) do
				if consumedGameplayControls[control] == marker then
					active = true
					for group = 0, 2 do DisableControlAction(group, control, true) end
				end
			end
			if not active then break end
			Wait(0)
			local pressed = false
			for _, control in ipairs(controls) do
				local value = IsDisabledControlPressed(0, control)
				if value == true or value == 1 then pressed = true end
			end
			local elapsed = Volia.Clock.elapsed(started)
			if elapsed >= (minimumMs or 0) and not pressed then break end
		until not untilRelease and Volia.Clock.elapsed(started) >= 2000
		for _, control in ipairs(controls) do
			if consumedGameplayControls[control] == marker then consumedGameplayControls[control] = nil end
		end
	end)
end
function Volia.UI.consumeGameplayControl(control, minimumMs, untilRelease)
	Volia.UI.consumeGameplayControls({control}, minimumMs, untilRelease)
end
-- Keep the view controls available during exclusive gameplay actions.
function Volia.UI.blockGameplayControlsWithCamera()
	for group=0,2 do DisableAllControlActions(group) end
	for control=1,6 do EnableControlAction(0,control,true) end
end
local suppressPause = false
-- Consume the same press until release so it cannot open GTA's pause menu
-- on the frame after an exclusive gameplay interaction ends.
function Volia.UI.consumePausePress()
	if suppressPause then return end
	suppressPause = true
	local function disablePause()
		for group = 0, 2 do
			for _, control in ipairs({199, 200, 322}) do DisableControlAction(group, control, true) end
		end
	end
	disablePause()
	CreateThread(function()
		local started = GetGameTimer()
		repeat
			disablePause()
			Wait(0)
			local alternate, cancel = IsDisabledControlPressed(0, 200), IsDisabledControlPressed(0, 322)
		until (alternate ~= true and alternate ~= 1 and cancel ~= true and cancel ~= 1)
			or Volia.Clock.elapsed(started) >= 2000
		disablePause()
		suppressPause = false
	end)
end
local uiHidesRadar = false
local activeOverlayId
local overlayGuards = {}
local closingOverlayId
function Volia.UI.registerOverlayGuard(id, guard)
	assert(type(id) == 'string' and type(guard) == 'function' and overlayGuards[id] == nil, 'Invalid overlay guard')
	overlayGuards[id] = guard
	return function() if overlayGuards[id] == guard then overlayGuards[id] = nil end end
end
local gameplayHudVisible = false
function Volia.UI.isGameplayHudVisible() return gameplayHudVisible end
local function setGameplayHudVisible(value)
	if gameplayHudVisible == value then return end
	gameplayHudVisible = value
	TriggerEvent('volia:ui:gameplay-hud-visible', value)
end
local uiSession

local function invokeScreenCallback(callback, screen, stage, screenId)
	if callback == nil then
		return true
	end
	local success, errorMessage = pcall(callback, screen, currentScope)
	if not success then
		Volia.Logger.error(('Помилка %s екрана NUI %s: %s.'):format(stage, tostring(screenId), tostring(errorMessage)))
	end
	return success and errorMessage ~= false
end

local function sendCurrentScreen(screen)
	Volia.UI.send({
		type = 'ui:screen',
		payload = screen,
		revision = screenRevision,
		visible = loadscreenClosed,
	})
end

local function isGameFrontendActive()
	local ok, active = pcall(IsPauseMenuActive)
	if ok and active == true then
		return true
	end

	ok, active = pcall(GetPauseMenuState)
	if ok and type(active) == 'number' and active ~= 0 then
		return true
	end

	ok, active = pcall(IsFrontendReadyForControl)
	return ok and active == true
end

local function syncPauseMenuState(force)
	local isPaused = false
	if currentScreenDefinition == nil or currentScreenDefinition.suppressNativeFrontend ~= true then
		-- Frontend readiness and transition states do not mean the pause menu is open.
		-- Match the native pause signal used by the radar's visibility policy.
		local active = IsPauseMenuActive()
		isPaused = active == true or active == 1
	end
	if force ~= true and isPaused == pauseMenuActive then
		return
	end

	pauseMenuActive = isPaused
	Volia.UI.send({ type = 'ui:pause-state', active = pauseMenuActive })
end

local function closeNativeFrontendForScreen(definition)
	if definition ~= nil and definition.suppressNativeFrontend == true then
		SetFrontendActive(false)
	end
end

local function syncNuiFocus()
	local screenHasFocus = currentScreenDefinition ~= nil and currentScreenDefinition.focus == true
	local hasFocus = uiHasFocus or screenHasFocus or recoveryFocus
	SetNuiFocus(hasFocus, hasFocus)
end

local function syncRadar()
	local screenHidesRadar = currentScreenDefinition ~= nil and currentScreenDefinition.hideRadar == true
	DisplayRadar(not screenHidesRadar and not uiHidesRadar)
	TriggerEvent('volia:map:request-radar-layout')
end

function Volia.UI.isScreenContextCurrent(context)
	return type(context) == 'table'
		and type(currentScreen) == 'table'
		and context.id == currentScreen.id
		and context.revision == screenRevision
end

function Volia.UI.isScreenActive(screenId)
	return type(currentScreen) == 'table' and currentScreen.id == screenId
end

function Volia.UI.isGameplayInputAvailable(owner, action)
	return (not Volia.Player.Actions or Volia.Player.Actions.allows(action or 'gameplay'))
		and Volia.UI.isScreenActive('game')
		and not uiHasFocus
		and not recoveryFocus
		and not pauseMenuActive
		and (gameplayInputOwner == nil or gameplayInputOwner == owner)
		and (currentScreenDefinition == nil or currentScreenDefinition.focus ~= true)
end

function Volia.UI.acquireGameplayInput(owner, action)
	assert(type(owner) == 'table', 'Input ownership requires a unique token')
	if (gameplayInputOwner ~= nil and gameplayInputOwner~=owner) or not Volia.UI.isGameplayInputAvailable(owner, action) then return nil end
	gameplayInputOwner = owner;gameplayInputLeaseCount=gameplayInputLeaseCount+1
	local released=false
	return function()
		if released then return end
		released=true
		if gameplayInputOwner~=owner then return end
		gameplayInputLeaseCount=gameplayInputLeaseCount-1
		if gameplayInputLeaseCount==0 then gameplayInputOwner=nil end
	end
end

function Volia.UI.toggleOverlay(overlayId)
	if type(overlayId) ~= 'string' or overlayId:match('%S') == nil then
		Volia.Logger.error(('Некоректний ідентифікатор оверлею NUI: %s.'):format(tostring(overlayId)))
		return false
	end
	if gameplayInputOwner ~= nil or (Volia.Player.Actions and not Volia.Player.Actions.allows('overlay:'..overlayId)) then return false end

	Volia.UI.send({ type = 'ui:overlay-toggle', payload = { id = overlayId } })
	return true
end

local function closeLoadscreenWhenReady(fallback)
	if loadscreenClosed then
		return
	end
	if fallback ~= true and (not screenDisplayed or type(currentScreen) ~= 'table') then
		return
	end

	local screenData = type(currentScreen) == 'table' and currentScreen.data or nil
	local characters = type(screenData) == 'table' and screenData.characters or nil
	local hasCharacters = type(characters) == 'table' and #characters > 0
	local previewFailed = type(screenData) == 'table' and screenData.previewError == true
	if fallback ~= true and hasCharacters and not characterSpawned and not characterFailed and not previewFailed and not screenFailed then
		return
	end

	ShutdownLoadingScreen()
	ShutdownLoadingScreenNui()
	loadscreenClosed = true
	sendCurrentScreen(currentScreen)
	Volia.Logger.debug(
		('Закрито лоадскрін: екран=%s, персонаж готовий=%s, помилка=%s.'):format(
			type(currentScreen) == 'table' and currentScreen.id or 'помилка запуску',
			tostring(characterSpawned),
			tostring(characterFailed or previewFailed)
		)
	)
end

local function closeCurrentScreen()
	local scope = currentScope
	currentScope = nil
	if scope then
		scope:destroy()
	end
	invokeScreenCallback(
		currentScreenDefinition and currentScreenDefinition.onClose,
		currentScreen,
		'закриття',
		currentScreen and currentScreen.id
	)
end

local function failCurrentScreen(failure)
	closeCurrentScreen()
	currentScreenDefinition = nil
	uiHasFocus, uiHidesRadar = false, false
	activeOverlayId, closingOverlayId = nil, nil
	TriggerEvent('volia:ui:interaction-state', {})
	setGameplayHudVisible(false)
	recoveryFocus = true
	syncNuiFocus()
	syncRadar()
	screenFailed = true
	Volia.UI.send({
		type = 'ui:notification',
		payload = {
			type = 'error',
			title = 'Інтерфейс',
			retryScreen = currentScreen and currentScreen.id,
			message = 'Не вдалося підготувати сторінку. Спробуйте відкрити її знову.',
		},
	})
	if failure then
		Volia.Logger.error(tostring(failure))
	end
end

local function activateCurrentScreen()
	if not currentScreenDefinition then
		return true
	end
	local scope = Volia.UI.createScreenScope(currentScreen.id, currentScreenDefinition, function(value)
		return currentScope == value
	end)
	currentScope = scope
	local ok, failure = xpcall(function()
		scope:activate()
	end, debug.traceback)
	if ok then
		ok = invokeScreenCallback(currentScreenDefinition.onState, currentScreen, 'відкриття', currentScreen.id)
	end
	if not ok then
		failCurrentScreen(failure)
		return false
	end
	return true
end

local function applyScreen(screen)
	if screen ~= nil and (type(screen) ~= 'table' or contracts.screens[screen.id] == nil or type(screen.data) ~= 'table') then
		Volia.Logger.error('Отримано екран поза контрактом UI.')
		return false
	end
	recoveryFocus = false
	screenRevision = screenRevision + 1
	screenFailed = false
	screenDisplayed = false
	if type(screen) == 'table' and screen.id == 'game' then
		characterSpawned = true
	end
	if screen == nil and characterSpawned then
		screen = { id = 'game', data = {} }
	end
	local previousScreen = currentScreen
	local previousDefinition = currentScreenDefinition
	local nextId = type(screen) == 'table' and screen.id or nil
	local previousId = type(previousScreen) == 'table' and previousScreen.id or nil
	local isTransition = nextId ~= previousId

	if isTransition then
		Volia.Logger.debug(
			('Зміна екрана NUI: %s → %s.'):format(tostring(previousId or 'немає'), tostring(nextId or 'немає'))
		)
	end

	if isTransition and previousDefinition ~= nil then
		closeCurrentScreen()
	end

	currentScreen = screen
	currentScreenDefinition = nextId ~= nil and screenDefinitions[nextId] or nil
	if isTransition then
		closeNativeFrontendForScreen(currentScreenDefinition)
		lastAcknowledgedScreenId = nil
		screenDisplayed = false
		syncNuiFocus()
		syncRadar()
	end

	syncNuiFocus()
	sendCurrentScreen(screen)

	if currentScreenDefinition ~= nil then
		if isTransition or currentScope == nil then
			activateCurrentScreen()
		elseif not invokeScreenCallback(currentScreenDefinition.onState, screen, 'оновлення', nextId) then
			failCurrentScreen()
		end
	end
	TriggerEvent('volia:ui:screen:applied', currentScreen)
	closeLoadscreenWhenReady()
end

---@class VoliaUiScreenHooks
---@field onState fun(screen: table)|nil
---@field onClose fun(screen: table)|nil
---@field onFrame fun(screen: table)|nil
---@param screenId string
---@param definition VoliaUiScreenHooks
function Volia.UI.registerScreen(screenId, definition)
	if type(screenId) ~= 'string' or screenId:match('%S') == nil or type(definition) ~= 'table' then
		Volia.Logger.error(('Некоректне визначення екрана інтерфейсу: %s.'):format(tostring(screenId)))
		return false
	end
	if registeredScreens[screenId] then
		Volia.Logger.error(('Екран інтерфейсу %s вже зареєстрований.'):format(screenId))
		return false
	end

	local policy = contracts.screens[screenId]
	if policy == nil then
		return false
	end
	local registered = {}
	for field, value in pairs(policy) do
		registered[field] = value
	end
	registered.onState, registered.onClose, registered.onFrame = definition.onState, definition.onClose, definition.onFrame
	registered.presentation, registered.environment = definition.presentation, definition.environment
	screenDefinitions[screenId] = registered
	registeredScreens[screenId] = true
	definition = registered
	if type(currentScreen) == 'table' and currentScreen.id == screenId then
		closeCurrentScreen()
		currentScreenDefinition = definition
		closeNativeFrontendForScreen(definition)
		syncNuiFocus()
		syncRadar()
		activateCurrentScreen()
	end
	return true
end

RegisterNetEvent('volia:ui:screen:changed', function(value, revision)
	if type(revision) ~= 'number' or revision ~= revision or revision % 1 ~= 0 or revision < 0 or revision < serverRevision then
		return
	end
	serverRevision = revision
	applyScreen(value)
end)

Volia.UI.callback('ui-screen-retry', function(data, callback)
	if type(data) ~= 'table' or data.sessionId ~= uiSession or not uiSession or not currentScreen or data.screenId ~= currentScreen.id then
		return callback({ ok = false, error = 'Сторінка вже змінилася.' })
	end
	local screen = currentScreen
	closeCurrentScreen()
	-- Remount only page content; root components and subscriptions remain intact.
	Volia.UI.send({ type = 'ui:screen', payload = nil, revision = screenRevision, visible = loadscreenClosed })
	currentScreenDefinition = nil
	applyScreen(screen)
	callback({ ok = not screenFailed, error = screenFailed and 'Не вдалося відновити сторінку.' or nil })
end, {lifecycle=true})

Volia.UI.callback('ui-ready', function(data, callback)
	if type(data) == 'table' and type(data.sessionId) == 'string' and #data.sessionId > 0 and #data.sessionId <= 96 then
		uiSession = data.sessionId
	end
	local advertised = {}
	if
		type(data) ~= 'table'
		or data.version ~= contracts.version
		or type(data.screenIds) ~= 'table'
		or type(data.sessionId) ~= 'string'
		or #data.sessionId == 0
		or #data.sessionId > 96
	then
		return callback({ ok = false, error = 'Несумісний контракт інтерфейсу.' })
	end
	for _, id in ipairs(data.screenIds) do
		if contracts.screens[id] == nil or advertised[id] then
			return callback({ ok = false, error = 'Некоректний перелік екранів.' })
		end
		advertised[id] = true
	end
	for id in pairs(contracts.screens) do
		if not advertised[id] then
			return callback({ ok = false, error = 'Не зареєстровано екран ' .. id })
		end
	end
	uiSession = data.sessionId
	uiHasFocus, uiHidesRadar = false, false
	activeOverlayId, closingOverlayId = nil, nil
	TriggerEvent('volia:ui:interaction-state', {})
	setGameplayHudVisible(false)
	syncNuiFocus()
	syncRadar()
	syncPauseMenuState(true)
	TriggerEvent('volia:ui:ready')
	sendCurrentScreen(currentScreen)
	callback({ ok = true })
end, {lifecycle=true})

Volia.UI.callback('ui-interaction-state', function(data, callback)
	if type(data) ~= 'table' or (uiSession == nil or data.sessionId ~= uiSession) then
		return callback({ ok = false, error = 'Застаріла сесія інтерфейсу.' })
	end
	uiHasFocus = type(data) == 'table' and data.focus == true
	uiHidesRadar = type(data) == 'table' and data.hideRadar == true
	setGameplayHudVisible(data.gameplayHudVisible == true)
	activeOverlayId = type(data.overlayId) == 'string' and data.overlayId or nil
	if activeOverlayId ~= closingOverlayId then closingOverlayId = nil end
	TriggerEvent('volia:ui:interaction-state', data)
	syncNuiFocus()
	syncRadar()
	callback({ ok = true })
end, {lifecycle=true})

Volia.UI.callback('ui-screen-displayed', function(data, callback)
	if
		type(data) == 'table'
		and type(currentScreen) == 'table'
		and currentScreen.id == data.screenId
		and screenRevision == data.revision
		and data.sessionId == uiSession
		and uiSession ~= nil
	then
		screenDisplayed = true
		if lastAcknowledgedScreenId ~= data.screenId then
			lastAcknowledgedScreenId = data.screenId
			Volia.Logger.debug(('NUI підтвердила відображення екрана %s.'):format(data.screenId))
		end
		closeLoadscreenWhenReady()
	elseif type(data) == 'table' then
		Volia.Logger.warn(
			('NUI підтвердила екран %s, але активним є %s.'):format(
				tostring(data.screenId),
				tostring(type(currentScreen) == 'table' and currentScreen.id or nil)
			)
		)
	end
	callback({ ok = true })
end, {lifecycle=true})

Volia.UI.callback('ui-screen-error', function(data, callback)
	if
		type(data) == 'table'
		and data.sessionId == uiSession
		and uiSession ~= nil
		and data.bootFailure == true
		and data.fallbackDisplayed == true
	then
		closeLoadscreenWhenReady(true)
		return callback({ ok = true })
	end
	if type(data) == 'table' and type(data.screenId) == 'string' then
		Volia.Logger.error(
			('NUI не змогла відобразити екран %s: %s.'):format(
				data.screenId,
				tostring(data.error or 'невідома помилка')
			)
		)
	end
	if
		type(data) == 'table'
		and data.fallbackDisplayed == true
		and type(currentScreen) == 'table'
		and data.screenId == currentScreen.id
		and data.revision == screenRevision
		and data.sessionId == uiSession
		and uiSession ~= nil
	then
		screenFailed = true
		screenDisplayed = true
		closeLoadscreenWhenReady()
	end
	callback({ ok = true })
end, {lifecycle=true})

AddEventHandler('volia:player:character:loading', function()
	characterFailed = false
	characterSpawned = false
	if type(currentScreen) == 'table' and currentScreen.id == 'game' then
		applyScreen(nil)
	end
end)

AddEventHandler('volia:player:character:failed', function()
	characterFailed = true
	closeLoadscreenWhenReady()
end)

AddEventHandler('volia:player:character:spawned', function()
	characterFailed = false
	characterSpawned = true
	if currentScreen == nil or currentScreen.id == 'game' then
		applyScreen(nil)
	end
	closeLoadscreenWhenReady()
end)

AddEventHandler('onClientResourceStart', function(resourceName)
	if resourceName ~= GetCurrentResourceName() then
		return
	end
	CreateThread(function()
		Wait(0)
		TriggerServerEvent('volia:ui:screen:request')
	end)
end)

AddEventHandler('onClientResourceStop', function(resourceName)
	if resourceName ~= GetCurrentResourceName() then
		return
	end
	closeCurrentScreen()
	uiHasFocus = false
	SetNuiFocus(false, false)
	DisplayRadar(true)
end)

CreateThread(function()
	while true do
		local definition = currentScreenDefinition
		if definition ~= nil and definition.suppressNativeFrontend == true then
			if isGameFrontendActive() then
				SetFrontendActive(false)
			end
			DisableFrontendThisFrame()
		end

		syncPauseMenuState()
		local guard = activeOverlayId and overlayGuards[activeOverlayId]
		if guard and closingOverlayId ~= activeOverlayId then
			local ok, allowed = pcall(guard)
			if not ok or not allowed or pauseMenuActive then
				closingOverlayId = activeOverlayId
				Volia.UI.send({ type = 'ui:overlay-close', payload = { id = activeOverlayId } })
			end
		end
		local blockControls = uiHasFocus or recoveryFocus or (definition and definition.disableControls == true)

		if
			not pauseMenuActive
			and definition ~= nil
			and (blockControls or definition.onFrame ~= nil or (currentScope ~= nil and currentScope:needsFrame()))
		then
			if blockControls then
				DisableAllControlActions(0)
				DisableAllControlActions(1)
				DisableAllControlActions(2)
			end
			local ok, failure = xpcall(function()
				if currentScope then
					currentScope:update()
				end
				if definition.onFrame then
					definition.onFrame(currentScreen, currentScope)
				end
			end, debug.traceback)
			if not ok then
				failCurrentScreen(failure)
			end
			Wait(0)
		else
			Wait(50)
		end
	end
end)
