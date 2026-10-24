local Zones = Volia.World.Zones
local State = Volia.Player.State
local states, stopped = {}, false
local function resolvePlayer(playerSource)
	local screen = Volia.UI.Screens.get(playerSource)
	local characterId = State.getSelectedCharacterId(playerSource)
	local connection = Volia.ServiceClient.Server.PlayerConnection.get(playerSource)
	if not screen or screen.id ~= 'game' or characterId == nil or not connection then return nil end
	local playing = false
	for _, character in ipairs(connection.characters or {}) do
		if tostring(character.id) == tostring(characterId) and tonumber(character.status) == 2 then playing = true; break end
	end
	if not playing then return nil end
	local ped = GetPlayerPed(playerSource)
	if ped == 0 or not DoesEntityExist(ped) then return nil end
	local bucket = GetPlayerRoutingBucket(playerSource)
	local zone = Zones.resolve(Zones.Provider.list(), GetEntityCoords(ped), bucket)
	return { id=zone and zone.id or '', type=zone and zone.type or 'normal', characterId=tostring(characterId), bucket=bucket }
end
function Zones.refresh(playerSource)
	playerSource = tonumber(playerSource)
	if stopped or playerSource == nil then return nil end
	local nextState = resolvePlayer(playerSource)
	local previous = states[playerSource]
	local changed = previous == nil and nextState ~= nil or previous ~= nil and nextState == nil
	if previous and nextState then
		changed = previous.id ~= nextState.id or previous.type ~= nextState.type
			or previous.characterId ~= nextState.characterId or previous.bucket ~= nextState.bucket
	end
	if nextState == nil and GlobalState[Zones.StatePrefix .. playerSource] ~= nil then changed = true end
	if changed then
		states[playerSource] = nextState
		-- GlobalState змінює лише сервер. Власник player state bag не може призначити собі Green.
		GlobalState[Zones.StatePrefix .. playerSource] = nextState
		TriggerEvent('volia:zones:changed', playerSource, nextState, previous)
	end
	return nextState
end
function Zones.get(playerSource) return Zones.refresh(playerSource) end
function Zones.canEquipWeapon(playerSource, weapon, context)
	-- TODO: серверний інвентар та екіпірування мають викликати цю політику перед видачею предмета в руки.
	local state = Zones.get(playerSource)
	return state ~= nil and Zones.policy(state).canEquipWeapon
end
Volia.UI.Screens.onChange(function(playerSource) Zones.refresh(playerSource) end)
local dimensionSubscription = State.onChange(Volia.Player.Dimension.StateKey, function(playerSource)
	SetTimeout(0, function() Zones.refresh(playerSource) end)
end)
AddEventHandler('volia:player:character:playing', function(playerSource) Zones.refresh(playerSource) end)
AddEventHandler('playerDropped', function()
	states[source] = nil
	GlobalState[Zones.StatePrefix .. source] = nil
end)
CreateThread(function()
	while not stopped do
		for _, playerSource in ipairs(GetPlayers()) do Zones.refresh(tonumber(playerSource)) end
		Wait(250)
	end
end)
RegisterCommand('volia_zones_debug', function(playerSource)
	if playerSource == 0 or GetConvarInt('volia_development', 0) ~= 1
		or not IsPlayerAceAllowed(playerSource, 'volia.zones.debug') then return end
	TriggerClientEvent('volia:zones:debug', playerSource, Zones.Provider.list())
end, true)
AddEventHandler('onResourceStop', function(resourceName)
	if resourceName ~= GetCurrentResourceName() then return end
	stopped = true
	if dimensionSubscription ~= nil then RemoveStateBagChangeHandler(dimensionSubscription) end
	for playerSource in pairs(states) do GlobalState[Zones.StatePrefix .. playerSource] = nil end
	states = {}
end)
