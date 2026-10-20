Volia = Volia or {}
Volia.UI = Volia.UI or {}

local currentScreen
local currentScreenDefinition
local screenDefinitions = {}
local loadscreenClosed = false
local screenDisplayed = false
local characterSpawned = false
local characterFailed = false
local lastAcknowledgedScreenId
local pauseMenuActive
local overlayHasFocus = false
local overlayHidesRadar = false

local function invokeScreenCallback(callback, screen, stage, screenId)
	if callback == nil then return true end
	local success, errorMessage = pcall(callback, screen)
	if not success then
		Volia.Logger.error(('Помилка %s екрана NUI %s: %s.'):format(
			stage, tostring(screenId), tostring(errorMessage)))
	end
	return success
end

local function sendCurrentScreen(screen)
	SendNUIMessage({
		type = 'ui:screen',
		payload = screen,
		visible = loadscreenClosed,
	})
end

local function isGameFrontendActive()
	local ok, active = pcall(IsPauseMenuActive)
	if ok and active == true then return true end

	ok, active = pcall(GetPauseMenuState)
	if ok and type(active) == 'number' and active ~= 0 then return true end

	ok, active = pcall(IsFrontendReadyForControl)
	return ok and active == true
end

local function syncPauseMenuState(force)
	local isFrontendActive = false
	if currentScreenDefinition == nil or currentScreenDefinition.suppressNativeFrontend ~= true then
		isFrontendActive = isGameFrontendActive()
	end
	if force ~= true and isFrontendActive == pauseMenuActive then return end

	pauseMenuActive = isFrontendActive
	SendNUIMessage({ type = 'ui:pause-state', active = pauseMenuActive })
end

local function closeNativeFrontendForScreen(definition)
	if definition ~= nil and definition.suppressNativeFrontend == true then
		SetFrontendActive(false)
	end
end

local function syncNuiFocus()
	local screenHasFocus = currentScreenDefinition ~= nil and currentScreenDefinition.focus == true
	local hasFocus = overlayHasFocus or screenHasFocus
	SetNuiFocus(hasFocus, hasFocus)
end

local function syncRadar()
	local screenHidesRadar = currentScreenDefinition ~= nil and currentScreenDefinition.hideRadar == true
	DisplayRadar(not screenHidesRadar and not overlayHidesRadar)
end

function Volia.UI.isScreenActive(screenId)
	return type(currentScreen) == 'table' and currentScreen.id == screenId
end

function Volia.UI.toggleOverlay(overlayId)
	if type(overlayId) ~= 'string' or overlayId:match('%S') == nil then
		Volia.Logger.error(('Некоректний ідентифікатор оверлею NUI: %s.'):format(tostring(overlayId)))
		return false
	end

	SendNUIMessage({ type = 'ui:overlay-toggle', payload = { id = overlayId } })
	return true
end

local function closeLoadscreenWhenReady()
	if loadscreenClosed or not screenDisplayed or type(currentScreen) ~= 'table' then return end

	local screenData = type(currentScreen) == 'table' and currentScreen.data or nil
	local characters = type(screenData) == 'table' and screenData.characters or nil
	local hasCharacters = type(characters) == 'table' and #characters > 0
	local previewFailed = type(screenData) == 'table' and screenData.previewError == true
	if hasCharacters and not characterSpawned and not characterFailed and not previewFailed then return end

	ShutdownLoadingScreen()
	ShutdownLoadingScreenNui()
	loadscreenClosed = true
	sendCurrentScreen(currentScreen)
	Volia.Logger.info(('Закрито лоадскрін: екран=%s, персонаж готовий=%s, помилка=%s.'):format(
		currentScreen.id, tostring(characterSpawned), tostring(characterFailed or previewFailed)))
end

local function applyScreen(screen)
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
		Volia.Logger.info(('Зміна екрана NUI: %s → %s.'):format(
			tostring(previousId or 'немає'), tostring(nextId or 'немає')))
	end

	if isTransition and previousDefinition ~= nil then
		invokeScreenCallback(previousDefinition.onClose, previousScreen, 'закриття', previousId)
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

	sendCurrentScreen(screen)

	if currentScreenDefinition ~= nil then
		invokeScreenCallback(currentScreenDefinition.onState, screen, 'відкриття', nextId)
	end
	TriggerEvent('volia:ui:screen:applied', currentScreen)
	closeLoadscreenWhenReady()
end

---@class VoliaUiScreenDefinition
---@field focus boolean|nil
---@field hideRadar boolean|nil
---@field suppressNativeFrontend boolean|nil
---@field disableControls boolean|nil
---@field onState fun(screen: table)|nil
---@field onClose fun(screen: table)|nil
---@field onFrame fun(screen: table)|nil
---@param screenId string
---@param definition VoliaUiScreenDefinition
function Volia.UI.registerScreen(screenId, definition)
	if type(screenId) ~= 'string' or screenId:match('%S') == nil or type(definition) ~= 'table' then
		Volia.Logger.error(('Некоректне визначення екрана інтерфейсу: %s.'):format(tostring(screenId)))
		return false
	end
	if screenDefinitions[screenId] ~= nil then
		Volia.Logger.error(('Екран інтерфейсу %s вже зареєстрований.'):format(screenId))
		return false
	end

	screenDefinitions[screenId] = definition
	if type(currentScreen) == 'table' and currentScreen.id == screenId then
		currentScreenDefinition = definition
		closeNativeFrontendForScreen(definition)
		syncNuiFocus()
		syncRadar()
		invokeScreenCallback(definition.onState, currentScreen, 'відкриття', screenId)
	end
	return true
end

RegisterNetEvent('volia:ui:screen:changed', function(value)
	applyScreen(value)
end)

RegisterNUICallback('ui-ready', function(_, callback)
	syncPauseMenuState(true)
	TriggerEvent('volia:ui:ready')
	sendCurrentScreen(currentScreen)
	callback({ ok = true })
end)

RegisterNUICallback('ui-overlay-state', function(data, callback)
	overlayHasFocus = type(data) == 'table' and data.focus == true
	overlayHidesRadar = type(data) == 'table' and data.hideRadar == true
	syncNuiFocus()
	syncRadar()
	callback({ ok = true })
end)

RegisterNUICallback('ui-screen-displayed', function(data, callback)
	if type(data) == 'table'
		and type(currentScreen) == 'table'
		and currentScreen.id == data.screenId then
		screenDisplayed = true
		if lastAcknowledgedScreenId ~= data.screenId then
			lastAcknowledgedScreenId = data.screenId
			Volia.Logger.info(('NUI підтвердила відображення екрана %s.'):format(data.screenId))
		end
		closeLoadscreenWhenReady()
	elseif type(data) == 'table' then
		Volia.Logger.warn(('NUI підтвердила екран %s, але активним є %s.'):format(
			tostring(data.screenId), tostring(type(currentScreen) == 'table' and currentScreen.id or nil)))
	end
	callback({ ok = true })
end)

RegisterNUICallback('ui-screen-error', function(data, callback)
	if type(data) == 'table' and type(data.screenId) == 'string' then
		Volia.Logger.error(('NUI не змогла відобразити екран %s: %s.'):format(
			data.screenId, tostring(data.error or 'невідома помилка')))
	end
	callback({ ok = true })
end)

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
	if resourceName ~= GetCurrentResourceName() then return end
	CreateThread(function()
		Wait(0)
		TriggerServerEvent('volia:ui:screen:request')
	end)
end)

AddEventHandler('onClientResourceStop', function(resourceName)
	if resourceName ~= GetCurrentResourceName() then return end
	if currentScreenDefinition ~= nil and currentScreenDefinition.onClose ~= nil then
		currentScreenDefinition.onClose(currentScreen)
	end
	overlayHasFocus = false
	SetNuiFocus(false, false)
	DisplayRadar(true)
end)

CreateThread(function()
	while true do
		local definition = currentScreenDefinition
		if definition ~= nil and definition.suppressNativeFrontend == true then
			if isGameFrontendActive() then SetFrontendActive(false) end
			DisableFrontendThisFrame()
		end

		syncPauseMenuState()

		if not pauseMenuActive and definition ~= nil and (definition.disableControls == true or definition.onFrame ~= nil) then
			if definition.disableControls == true then
				DisableAllControlActions(0)
				DisableAllControlActions(1)
				DisableAllControlActions(2)
			end
			if definition.onFrame ~= nil then
				definition.onFrame(currentScreen)
			end
			Wait(0)
		else
			Wait(50)
		end
	end
end)
