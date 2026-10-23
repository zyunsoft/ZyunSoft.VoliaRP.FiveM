local State = Volia.Player.State
local contracts = Volia.UI.Contracts
local Screens = {}
Volia.UI.Screens = Screens
local uiScreens = {}
local revisions = {}
local listeners = {}
local stateKeys = { UI_SCREEN = 'player:ui:screen' }

-- Серверні споживачі отримують уже зафіксований стан екрана.
function Screens.onChange(handler)
	listeners[#listeners + 1] = handler
end

local function notifyChanged(playerSource)
	for _, handler in ipairs(listeners) do
		local success, failure = pcall(handler, playerSource, uiScreens[playerSource])
		if not success then
			Volia.Logger.error(('Помилка обробника зміни екрана гравця %s: %s.'):format(tostring(playerSource), tostring(failure)))
		end
	end
end

function Screens.get(playerSource)
	return uiScreens[playerSource]
end

-- Features authorize the action; this manager alone applies page isolation.
-- prepare is used before a spawn whose page cannot be published yet.
function Screens.prepare(playerSource, screenId)
	local policy = contracts.screens[screenId]
	if not policy then
		return false
	end
	local dimension = Volia.Player.Dimension
	if policy.isolation == 'private' then
		return dimension.isPrivate(playerSource) or dimension.enterPrivate(playerSource) ~= nil
	elseif policy.isolation == 'shared' then
		return GetPlayerRoutingBucket(playerSource) == dimension.SharedBucket or dimension.enterShared(playerSource)
	end
	return policy.isolation == 'preserve'
end

---@param playerSource number
---@param screenId string|nil
---@param data table|nil
---@return boolean
function Screens.set(playerSource, screenId, data)
	if screenId == nil then
		local written, accepted = pcall(State.set, playerSource, stateKeys.UI_SCREEN, nil, true)
		if not written or not accepted then
			return false
		end
		uiScreens[playerSource] = nil
		revisions[playerSource] = (revisions[playerSource] or 0) + 1
		TriggerClientEvent('volia:ui:screen:changed', playerSource, nil, revisions[playerSource])
		notifyChanged(playerSource)
		return true
	end

	if contracts.screens[screenId] == nil or type(data) ~= 'table' then
		Volia.Logger.error(
			('Некоректний екран інтерфейсу гравця %s: %s.'):format(tostring(playerSource), tostring(screenId))
		)
		return false
	end

	local wasPrivate = Volia.Player.Dimension.isPrivate(playerSource)
	local previousBucket = GetPlayerRoutingBucket(playerSource)
	if not Screens.prepare(playerSource, screenId) then
		return false
	end
	local function rollback()
		if wasPrivate then
			Volia.Player.Dimension.enterPrivate(playerSource)
		else
			Volia.Player.Dimension.restore(playerSource, previousBucket)
		end
	end
	local screen = {
		id = screenId,
		data = data,
	}
	-- У синхронізованому стані зберігаємо лише ідентифікатор екрана; повні дані отримує його власник.
	local written, accepted = pcall(State.set, playerSource, stateKeys.UI_SCREEN, { id = screenId }, true)
	if not written or not accepted then
		rollback()
		return false
	end
	uiScreens[playerSource] = screen
	revisions[playerSource] = (revisions[playerSource] or 0) + 1
	TriggerClientEvent('volia:ui:screen:changed', playerSource, screen, revisions[playerSource])
	notifyChanged(playerSource)
	return true
end

RegisterNetEvent('volia:ui:screen:request', function()
	local playerSource = source
	TriggerClientEvent('volia:ui:screen:changed', playerSource, uiScreens[playerSource], revisions[playerSource] or 0)
end)

AddEventHandler('playerDropped', function()
	uiScreens[source] = nil
	revisions[source] = nil
end)
