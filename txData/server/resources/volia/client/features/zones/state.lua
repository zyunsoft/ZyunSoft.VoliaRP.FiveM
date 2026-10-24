local Zones = Volia.World.Zones
local active, loading = nil, true
local stopped = false
local function current()
	local value = GlobalState[Zones.StatePrefix .. GetPlayerServerId(PlayerId())]
	if type(value) ~= 'table' or Zones.Types[value.type] == nil then return nil end
	return value
end
function Zones.getLocal() return active end
function Zones.canLocalAttack()
	return not loading and Volia.UI.isScreenActive('game') and Zones.policy(active).canAttack
end
function Zones.isLocalGhost()
	return not loading and Volia.UI.isScreenActive('game') and Zones.policy(active).ghost
end
local function reconcile()
	if stopped then return end
	active = current()
	TriggerEvent('volia:zones:local-changed', active)
end
local subscription = AddStateBagChangeHandler(nil, 'global', function(_, key)
	if type(key) ~= 'string' or key:sub(1, #Zones.StatePrefix) ~= Zones.StatePrefix then return end
	CreateThread(function()
		Wait(0)
		if stopped then return end
		if key == Zones.StatePrefix .. GetPlayerServerId(PlayerId()) then reconcile()
		else TriggerEvent('volia:zones:scene-changed') end
	end)
end)
AddEventHandler('volia:player:character:loading', function()
	loading = true
	reconcile()
end)
AddEventHandler('volia:player:character:spawned', function()
	loading = false
	reconcile()
end)
AddEventHandler('volia:ui:screen:applied', function()
	if Volia.UI.isScreenActive('game') then loading = Volia.Player.Spawn and Volia.Player.Spawn.isSpawning() or false end
	reconcile()
end)
AddEventHandler('volia:ui:ready', reconcile)
AddEventHandler('onClientResourceStart', function(resourceName)
	if resourceName ~= GetCurrentResourceName() then return end
	loading = not Volia.UI.isScreenActive('game')
	reconcile()
end)

AddEventHandler('onClientResourceStop', function(resourceName)
	if resourceName ~= GetCurrentResourceName() then return end
	stopped = true
	active = nil
	if subscription ~= nil then RemoveStateBagChangeHandler(subscription) end
end)
