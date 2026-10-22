local State = Volia.Player.State
local contracts = Volia.UI.Contracts
local Screens = {}
Volia.UI.Screens = Screens
local uiScreens = {}
local stateKeys = { UI_SCREEN = 'player:ui:screen' }

function Screens.get(playerSource)
	return uiScreens[playerSource]
end

---@param playerSource number
---@param screenId string|nil
---@param data table|nil
---@return boolean
function Screens.set(playerSource, screenId, data)
	if screenId == nil then
		if not State.set(playerSource, stateKeys.UI_SCREEN, nil, true) then
			return false
		end
		uiScreens[playerSource] = nil
		TriggerClientEvent('volia:ui:screen:changed', playerSource, nil)
		return true
	end

	if contracts.screens[screenId] == nil or type(data) ~= 'table' then
		Volia.Logger.error(
			('Некоректний екран інтерфейсу гравця %s: %s.'):format(tostring(playerSource), tostring(screenId))
		)
		return false
	end

	local screen = {
		id = screenId,
		data = data,
	}
	-- У синхронізованому стані зберігаємо лише ідентифікатор екрана; повні дані отримує його власник.
	if not State.set(playerSource, stateKeys.UI_SCREEN, { id = screenId }, true) then
		return false
	end
	uiScreens[playerSource] = screen
	TriggerClientEvent('volia:ui:screen:changed', playerSource, screen)
	return true
end

RegisterNetEvent('volia:ui:screen:request', function()
	local playerSource = source
	TriggerClientEvent('volia:ui:screen:changed', playerSource, uiScreens[playerSource])
end)

AddEventHandler('playerDropped', function()
	uiScreens[source] = nil
end)
