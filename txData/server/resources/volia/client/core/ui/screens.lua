Volia = Volia or {}
Volia.UI = Volia.UI or {}

local State = Volia.Player.State
local screenStateKey = 'player:ui:screen'
local currentScreen
local currentScreenDefinition
local screenDefinitions = {}
local loadscreenClosed = false
local screenDisplayed = false
local characterSpawned = false

local function closeLoadscreenWhenReady()
	if loadscreenClosed or not screenDisplayed then return end

	local screenData = type(currentScreen) == 'table' and currentScreen.data or nil
	local characters = type(screenData) == 'table' and screenData.characters or nil
	local hasCharacters = type(characters) == 'table' and #characters > 0
	if hasCharacters and not characterSpawned then return end

	ShutdownLoadingScreen()
	ShutdownLoadingScreenNui()
	loadscreenClosed = true
end

local function sendCurrentScreen(screen)
	SendNUIMessage({
		type = 'ui:screen',
		payload = screen,
	})
end

local function applyScreen(screen)
	local previousScreen = currentScreen
	local previousDefinition = currentScreenDefinition
	local nextId = type(screen) == 'table' and screen.id or nil
	local previousId = type(previousScreen) == 'table' and previousScreen.id or nil
	local isTransition = nextId ~= previousId

	if isTransition and previousDefinition ~= nil and previousDefinition.onClose ~= nil then
		previousDefinition.onClose(previousScreen)
	end

	currentScreen = screen
	currentScreenDefinition = nextId ~= nil and screenDefinitions[nextId] or nil

	if isTransition then
		local hasFocus = currentScreenDefinition ~= nil and currentScreenDefinition.focus == true
		SetNuiFocus(hasFocus, hasFocus)
		DisplayRadar(currentScreenDefinition == nil or currentScreenDefinition.hideRadar ~= true)
	end

	if currentScreenDefinition ~= nil and currentScreenDefinition.onState ~= nil then
		currentScreenDefinition.onState(screen)
	end

	sendCurrentScreen(screen)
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
		if definition.onState ~= nil then definition.onState(currentScreen) end
	end
	return true
end

RegisterNetEvent('volia:ui:screen:changed', function(value)
	applyScreen(value)
end)

RegisterNUICallback('ui-ready', function(_, callback)
	applyScreen(State.getPlayer(GetPlayerServerId(PlayerId()), screenStateKey))
	callback({ ok = true })
end)

RegisterNUICallback('ui-screen-displayed', function(data, callback)
	if type(data) == 'table'
		and type(currentScreen) == 'table'
		and currentScreen.id == data.screenId then
		screenDisplayed = true
		closeLoadscreenWhenReady()
	end
	callback({ ok = true })
end)

AddEventHandler('volia:player:character:spawned', function()
	characterSpawned = true
	closeLoadscreenWhenReady()
end)

AddEventHandler('onClientResourceStart', function(resourceName)
	if resourceName ~= GetCurrentResourceName() then return end
	CreateThread(function()
		Wait(0)
		applyScreen(State.getPlayer(GetPlayerServerId(PlayerId()), screenStateKey))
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
