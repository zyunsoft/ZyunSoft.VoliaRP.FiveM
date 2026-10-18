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
		lastAcknowledgedScreenId = nil
		screenDisplayed = false
		local hasFocus = currentScreenDefinition ~= nil and currentScreenDefinition.focus == true
		SetNuiFocus(hasFocus, hasFocus)
		DisplayRadar(currentScreenDefinition == nil or currentScreenDefinition.hideRadar ~= true)
	end

	sendCurrentScreen(screen)

	if currentScreenDefinition ~= nil then
		invokeScreenCallback(currentScreenDefinition.onState, screen, 'відкриття', nextId)
	end
	closeLoadscreenWhenReady()
end

---@class VoliaUiScreenDefinition
---@field focus boolean|nil
---@field hideRadar boolean|nil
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
		SetNuiFocus(definition.focus == true, definition.focus == true)
		DisplayRadar(definition.hideRadar ~= true)
		invokeScreenCallback(definition.onState, currentScreen, 'відкриття', screenId)
	end
	return true
end

RegisterNetEvent('volia:ui:screen:changed', function(value)
	applyScreen(value)
end)

RegisterNUICallback('ui-ready', function(_, callback)
	sendCurrentScreen(currentScreen)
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
end)

AddEventHandler('volia:player:character:failed', function()
	characterFailed = true
	closeLoadscreenWhenReady()
end)

AddEventHandler('volia:player:character:spawned', function()
	characterFailed = false
	characterSpawned = true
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
	SetNuiFocus(false, false)
	DisplayRadar(true)
end)

CreateThread(function()
	while true do
		local definition = currentScreenDefinition
		if definition ~= nil and (definition.disableControls == true or definition.onFrame ~= nil) then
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
			Wait(250)
		end
	end
end)
